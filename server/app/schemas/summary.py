"""Response of GET /summary: the Home screen's month at a glance."""

# `import datetime as dt`: a field called `date` typed as `date` would
# shadow the type inside the class body, a classic Pydantic trap.
import datetime as dt

from pydantic import BaseModel

from app.schemas.expense import Money


class CategoryTotal(BaseModel):
    category: str
    total: Money


class DayTotal(BaseModel):
    date: dt.date  # sent as "YYYY-MM-DD"
    total: Money


class SummaryOut(BaseModel):
    month: str  # "2026-12"
    total: Money
    last_month_total: Money
    expense_count: int
    top_categories: list[CategoryTotal]  # the first 3 rows of `categories`
    # Added 2026-12-18 for the Home charts; older apps ignore unknown fields.
    categories: list[CategoryTotal]  # every category spent on, largest first
    daily: list[DayTotal]  # one row per elapsed day, zero-filled
    daily_average: Money  # total / len(daily), 2 decimals; 0 when daily is empty
    highest_day: DayTotal | None  # biggest day (earliest on ties); None if nothing spent
