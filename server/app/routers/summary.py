"""GET /summary?month=2026-12: numbers for the Home screen."""

from fastapi import APIRouter, Depends, Query
from sqlalchemy.orm import Session

from app import messages
from app.auth import get_current_uid
from app.db import get_db
from app.errors import AppError
from app.schemas.summary import SummaryOut
from app.services import expense_service
from app.timeutil import parse_month, today

router = APIRouter(tags=["summary"])


@router.get("/summary", response_model=SummaryOut)
def get_summary(
    month: str | None = Query(None, pattern=r"^\d{4}-\d{2}$"),
    uid: str = Depends(get_current_uid),
    db: Session = Depends(get_db),
) -> SummaryOut:
    """Month totals, categories and the daily chart (default: this month)."""
    if month is None:
        month_start = today().replace(day=1)
    else:
        try:
            month_start = parse_month(month)
        except ValueError as exc:
            raise AppError(422, "validation_error", messages.MONTH, "month") from exc
    return expense_service.month_summary(db, uid, month_start)
