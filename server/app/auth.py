"""Who is calling? Verify the Firebase ID token and return the user's uid.

The app signs in with Firebase and sends `Authorization: Bearer <ID token>`.
We check the token's signature against Google's public keys, so the uid we
get back cannot be faked. That is why the uid always comes from the token and
never from the request body: a body field is just text anyone can type.
"""

import logging
import threading

import firebase_admin
from fastapi import Header
from firebase_admin import auth as firebase_auth
from firebase_admin import credentials
from google.auth.credentials import AnonymousCredentials

from app.config import get_settings
from app.errors import AppError

logger = logging.getLogger(__name__)

_init_lock = threading.Lock()


class _NoGoogleLogin(credentials.Base):
    """Verifying an ID token needs only the project id and Google's public
    certificates, never a Google Cloud login. Without this, firebase-admin
    looks for Application Default Credentials as soon as the auth client is
    created, and every request fails on a laptop that has none."""

    def get_credential(self):
        return AnonymousCredentials()


def _firebase_app() -> firebase_admin.App:
    """Create the Firebase Admin app once, with only the project id."""
    with _init_lock:
        try:
            return firebase_admin.get_app()
        except ValueError:
            project_id = get_settings().firebase_project_id
            return firebase_admin.initialize_app(
                credential=_NoGoogleLogin(), options={"projectId": project_id}
            )


def _unauthorized() -> AppError:
    return AppError(401, "unauthorized", "Please sign in again.")


def get_current_uid(authorization: str | None = Header(default=None)) -> str:
    """FastAPI dependency: return the signed-in user's uid or raise 401."""
    if not authorization or not authorization.lower().startswith("bearer "):
        raise _unauthorized()
    token = authorization[len("bearer "):].strip()
    if not token:
        raise _unauthorized()
    try:
        decoded = firebase_auth.verify_id_token(
            token, app=_firebase_app(), clock_skew_seconds=10
        )
    except firebase_auth.CertificateFetchError as exc:
        # Google's key server was unreachable: our problem, not a bad token.
        # A 401 here would make the app sign the user out for nothing.
        logger.warning("Could not fetch Firebase certificates: %s", exc)
        raise AppError(
            503, "server_error", "Something went wrong on our side. Please try again."
        ) from exc
    except (ValueError, firebase_auth.InvalidIdTokenError) as exc:
        # InvalidIdTokenError also covers expired and revoked tokens.
        logger.info("Rejected ID token: %s", type(exc).__name__)
        raise _unauthorized() from exc
    uid = decoded.get("uid")
    if not uid:
        raise _unauthorized()
    return uid
