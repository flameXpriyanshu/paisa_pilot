"""The real token check (the other tests replace it with the X-Test-User header).

Guards a bug seen on a developer laptop: firebase-admin looked for a Google
Cloud login (Application Default Credentials) and every signed-in request
failed with a 500. Checking an ID token must work without any such login.
"""

from types import SimpleNamespace

import firebase_admin
import google.auth
import pytest
from google.auth.exceptions import DefaultCredentialsError

from app import auth
from app.errors import AppError


@pytest.fixture
def firebase_without_google_login(monkeypatch):
    """A fresh Firebase app for a test project, on a machine with no Google login."""

    def no_login(*args, **kwargs):
        raise DefaultCredentialsError("no Application Default Credentials here")

    monkeypatch.setattr(google.auth, "default", no_login)
    monkeypatch.setattr(
        auth, "get_settings", lambda: SimpleNamespace(firebase_project_id="demo-paisapilot")
    )
    for app in list(firebase_admin._apps.values()):
        firebase_admin.delete_app(app)
    yield
    for app in list(firebase_admin._apps.values()):
        firebase_admin.delete_app(app)


def test_bad_token_is_401_without_a_google_login(firebase_without_google_login):
    with pytest.raises(AppError) as error:
        auth.get_current_uid(authorization="Bearer not-a-real-token")
    assert error.value.status_code == 401
    assert error.value.message == "Please sign in again."


def test_missing_header_is_401():
    with pytest.raises(AppError) as error:
        auth.get_current_uid(authorization=None)
    assert error.value.status_code == 401
