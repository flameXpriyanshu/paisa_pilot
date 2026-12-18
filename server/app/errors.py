"""One error format for the whole API.

Every failure becomes {"error": {"code", "message", "field"}} so the app can
show `message` directly and branch on `code` (see docs/API.md).
"""

import logging

from fastapi import FastAPI, Request
from fastapi.exceptions import RequestValidationError
from fastapi.responses import JSONResponse
from starlette.exceptions import HTTPException as StarletteHTTPException

from app import messages
from app.language import parse_language

logger = logging.getLogger(__name__)

SERVER_ERROR_MESSAGE = messages.SERVER_ERROR


class AppError(Exception):
    """An expected failure with a status code and a user-facing message."""

    def __init__(self, status_code: int, code: str, message: str, field: str | None = None):
        super().__init__(message)
        self.status_code = status_code
        self.code = code
        self.message = message
        self.field = field


def error_body(code: str, message: str, field: str | None = None) -> dict:
    return {"error": {"code": code, "message": message, "field": field}}


def _status_code_name(status_code: int) -> str:
    return {
        400: "bad_request",
        401: "unauthorized",
        403: "forbidden",
        404: "not_found",
        405: "method_not_allowed",
        409: "duplicate",
        422: "validation_error",
        429: "daily_limit",
    }.get(status_code, "server_error" if status_code >= 500 else "bad_request")


def _validation_message(exc: RequestValidationError) -> tuple[str, str | None]:
    """Use the first Pydantic error.

    Our own validators already carry the doc's exact text. For errors Pydantic
    raises itself (missing field, wrong type) we swap in the field's message
    from app/messages.py so users never see "Input should be a valid integer".
    """
    errors = exc.errors()
    if not errors:
        return "Please check your input.", None
    first = errors[0]
    # loc looks like ("body", "amount", ...) or ("query", "category").
    # The top-level field name is what the app highlights.
    loc = first.get("loc") or ()
    if len(loc) > 1 and loc[0] in ("body", "query", "path", "header"):
        field = str(loc[1])
    else:
        field = str(loc[-1]) if loc else None
    message = str(first.get("msg", "Please check your input."))
    if message.startswith("Value error, "):
        message = message[len("Value error, "):]
    elif field in messages.FIELD_MESSAGES:
        message = messages.FIELD_MESSAGES[field]
    return message, field


def _localized(request: Request, message: str) -> str:
    """The message in the app's language (X-App-Language), so a Hindi app
    never shows an English error."""
    return messages.localize(message, parse_language(request.headers.get("X-App-Language")))


def register_error_handlers(app: FastAPI) -> None:
    """Attach the handlers that turn exceptions into the standard error body."""

    @app.exception_handler(AppError)
    async def handle_app_error(request: Request, exc: AppError) -> JSONResponse:
        return JSONResponse(
            status_code=exc.status_code,
            content=error_body(exc.code, _localized(request, exc.message), exc.field),
        )

    @app.exception_handler(RequestValidationError)
    async def handle_validation_error(request: Request, exc: RequestValidationError) -> JSONResponse:
        message, field = _validation_message(exc)
        return JSONResponse(
            status_code=422,
            content=error_body("validation_error", _localized(request, message), field),
        )

    @app.exception_handler(StarletteHTTPException)
    async def handle_http_error(request: Request, exc: StarletteHTTPException) -> JSONResponse:
        message = exc.detail if isinstance(exc.detail, str) else "Request failed."
        return JSONResponse(
            status_code=exc.status_code,
            content=error_body(_status_code_name(exc.status_code), _localized(request, message)),
            headers=getattr(exc, "headers", None),
        )

    @app.exception_handler(Exception)
    async def handle_unexpected(request: Request, exc: Exception) -> JSONResponse:
        logger.exception("Unhandled error", exc_info=exc)
        return JSONResponse(
            status_code=500,
            content=error_body("server_error", _localized(request, SERVER_ERROR_MESSAGE)),
        )
