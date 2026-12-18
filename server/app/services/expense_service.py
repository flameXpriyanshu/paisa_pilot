"""Expense queries: list, create, update, delete and the monthly summary.

Rule for every function here: the first filter is always
`Expense.user_id == uid`, where uid comes from the verified Firebase token.
That single line is what keeps one user's money out of another user's app.
"""

import uuid
from datetime import date, datetime, timedelta, timezone
from decimal import Decimal
from typing import Any

from sqlalchemy import func, or_, select
from sqlalchemy.orm import Session

from app import messages
from app.errors import AppError
from app.models import Expense
from app.money import to_rupees
from app.schemas.expense import ExpenseCreate, ExpenseList, ExpenseOut
from app.schemas.summary import CategoryTotal, DayTotal, SummaryOut
from app.timeutil import elapsed_days, month_range, previous_month_range, today

DUPLICATE_WINDOW = timedelta(minutes=2)


def escape_like(text: str) -> str:
    """Make % and _ in the user's search text match literally."""
    return text.replace("\\", "\\\\").replace("%", "\\%").replace("_", "\\_")


def list_expenses(
    db: Session,
    uid: str,
    *,
    limit: int = 30,
    offset: int = 0,
    q: str | None = None,
    category: str | None = None,
    start: date | None = None,
    end: date | None = None,
) -> ExpenseList:
    """One page of the user's expenses, newest first, with optional filters.

    Pagination uses limit/offset. We fetch one extra row: if it exists there
    is another page (has_more), and we drop it from the response.
    """
    query = select(Expense).where(Expense.user_id == uid)
    if q:
        pattern = f"%{escape_like(q.strip())}%"
        query = query.where(
            or_(
                Expense.merchant.ilike(pattern, escape="\\"),
                Expense.note.ilike(pattern, escape="\\"),
            )
        )
    if category:
        query = query.where(Expense.category == category)
    if start:
        query = query.where(Expense.spent_at >= start)
    if end:
        query = query.where(Expense.spent_at <= end)

    query = (
        query.order_by(Expense.spent_at.desc(), Expense.created_at.desc())
        .limit(limit + 1)
        .offset(offset)
    )
    rows = list(db.scalars(query))
    has_more = len(rows) > limit
    return ExpenseList(
        items=[ExpenseOut.model_validate(row) for row in rows[:limit]],
        limit=limit,
        offset=offset,
        has_more=has_more,
    )


def _find_recent_duplicate(db: Session, uid: str, data: ExpenseCreate) -> Expense | None:
    """Same amount and merchant (ignoring case) added in the last 2 minutes."""
    since = datetime.now(timezone.utc) - DUPLICATE_WINDOW
    query = select(Expense).where(
        Expense.user_id == uid,
        Expense.amount == data.amount,
        func.lower(Expense.merchant) == data.merchant.lower(),
        Expense.created_at >= since,
    )
    return db.scalars(query.limit(1)).first()


def create_expense(
    db: Session, uid: str, data: ExpenseCreate, *, allow_duplicate: bool = False
) -> Expense:
    """Save a new expense, unless it looks like an accidental double tap."""
    if not allow_duplicate and _find_recent_duplicate(db, uid, data):
        raise AppError(409, "duplicate", messages.DUPLICATE)
    expense = Expense(user_id=uid, **data.model_dump())
    db.add(expense)
    db.commit()
    db.refresh(expense)
    return expense


def get_owned_expense(db: Session, uid: str, expense_id: uuid.UUID) -> Expense:
    """Load one expense that belongs to this user, or 404.

    Someone else's expense also returns 404 (not 403), so a caller can't even
    learn that the id exists.
    """
    expense = db.scalars(
        select(Expense).where(Expense.id == expense_id, Expense.user_id == uid)
    ).first()
    if expense is None:
        raise AppError(404, "not_found", messages.NOT_FOUND)
    return expense


def update_expense(
    db: Session, uid: str, expense_id: uuid.UUID, changes: dict[str, Any]
) -> Expense:
    """Apply only the fields the app sent (PATCH semantics)."""
    expense = get_owned_expense(db, uid, expense_id)
    for name, value in changes.items():
        setattr(expense, name, value)
    if changes:
        expense.updated_at = datetime.now(timezone.utc)
    db.commit()
    db.refresh(expense)
    return expense


def delete_expense(db: Session, uid: str, expense_id: uuid.UUID) -> None:
    """Delete one of the user's expenses (404 if it isn't theirs)."""
    expense = get_owned_expense(db, uid, expense_id)
    db.delete(expense)
    db.commit()


def _total_between(db: Session, uid: str, start: date, end: date) -> tuple[Decimal, int]:
    """Sum and count of the user's expenses between two dates (inclusive).

    The database adds the NUMERIC amounts exactly and hands back a Decimal;
    to_rupees only evens out the shape (Postgres sends an empty sum as 0).
    """
    total, count = db.execute(
        select(func.coalesce(func.sum(Expense.amount), 0), func.count(Expense.id)).where(
            Expense.user_id == uid,
            Expense.spent_at >= start,
            Expense.spent_at <= end,
        )
    ).one()
    return to_rupees(total), int(count)


def _category_totals(db: Session, uid: str, start: date, end: date) -> list[CategoryTotal]:
    """Every category the user spent on in the range, largest first.

    Ties are broken by name so the donut chart never reshuffles on refresh.
    """
    category_sum = func.sum(Expense.amount)
    rows = db.execute(
        select(Expense.category, category_sum)
        .where(Expense.user_id == uid, Expense.spent_at >= start, Expense.spent_at <= end)
        .group_by(Expense.category)
        .order_by(category_sum.desc(), Expense.category)
    ).all()
    return [CategoryTotal(category=category, total=to_rupees(amount)) for category, amount in rows]


def _daily_totals(
    db: Session, uid: str, start: date, end: date, days: list[date]
) -> list[DayTotal]:
    """One row per day in `days`, with 0 for days without expenses.

    The database groups the month by day in ONE query (at most 31 rows back)
    and Python fills the gaps. One query per day would be 31 round trips.
    """
    rows = db.execute(
        select(Expense.spent_at, func.sum(Expense.amount))
        .where(Expense.user_id == uid, Expense.spent_at >= start, Expense.spent_at <= end)
        .group_by(Expense.spent_at)
    ).all()
    spent = {day: to_rupees(amount) for day, amount in rows}
    return [DayTotal(date=day, total=spent.get(day, to_rupees(0))) for day in days]


def _highest_day(daily: list[DayTotal]) -> DayTotal | None:
    """The day with the most spending; the earliest wins a tie.

    A plain loop with a strict `>` keeps the first maximum, which is the
    earliest day because `daily` is in date order. None if nothing was spent.
    """
    best: DayTotal | None = None
    for day in daily:
        if day.total > 0 and (best is None or day.total > best.total):
            best = day
    return best


def month_summary(db: Session, uid: str, month_start: date) -> SummaryOut:
    """Home screen numbers for one month: totals, categories and the daily chart."""
    start, end = month_range(month_start)
    last_start, last_end = previous_month_range(month_start)

    total, count = _total_between(db, uid, start, end)
    last_total, _ = _total_between(db, uid, last_start, last_end)
    categories = _category_totals(db, uid, start, end)
    daily = _daily_totals(db, uid, start, end, elapsed_days(start, today()))

    # Decimal division, then half-up rounding to paise like every other amount.
    daily_average = to_rupees(total / len(daily)) if daily else to_rupees(0)

    return SummaryOut(
        month=start.strftime("%Y-%m"),
        total=total,
        last_month_total=last_total,
        expense_count=count,
        top_categories=categories[:3],
        categories=categories,
        daily=daily,
        daily_average=daily_average,
        highest_day=_highest_day(daily),
    )
