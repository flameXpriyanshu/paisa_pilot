"""Date helpers that all work in India time.

Cloud Run runs in UTC, but between midnight and 05:30 IST the UTC date is
still "yesterday". Every rule that says "today" (no future dates, this month,
30 questions a day) uses these helpers so it matches the user's calendar.
"""

from datetime import date, datetime, timedelta
from zoneinfo import ZoneInfo

from app.config import get_settings


def today() -> date:
    """Today's date in the app timezone (Asia/Kolkata by default)."""
    return datetime.now(ZoneInfo(get_settings().app_timezone)).date()


def month_range(day: date) -> tuple[date, date]:
    """First and last day of the month that contains `day`."""
    first = day.replace(day=1)
    next_first = (first + timedelta(days=32)).replace(day=1)
    return first, next_first - timedelta(days=1)


def previous_month_range(day: date) -> tuple[date, date]:
    """First and last day of the month before the one containing `day`."""
    first_of_this_month = day.replace(day=1)
    return month_range(first_of_this_month - timedelta(days=1))


def last_week_range(day: date) -> tuple[date, date]:
    """The previous Monday-to-Sunday week, as the UX doc defines "last week"."""
    this_monday = day - timedelta(days=day.weekday())
    last_monday = this_monday - timedelta(days=7)
    return last_monday, last_monday + timedelta(days=6)


def elapsed_days(month_start: date, today_date: date) -> list[date]:
    """The days of a month that have already begun, oldest first.

    This month: the 1st up to today. A past month: every day. A future
    month: none. The Home chart draws one bar per day, and a bar for a day
    that hasn't happened yet would only drag the daily average down.
    `today_date` is passed in (not read here) so tests can pick any day.
    """
    first, last = month_range(month_start)
    last = min(last, today_date)
    # For a future month `last` is before `first`, so the range is empty.
    return [first + timedelta(days=i) for i in range((last - first).days + 1)]


def parse_month(value: str) -> date:
    """Turn "2026-12" into date(2026, 12, 1); raises ValueError if malformed."""
    return datetime.strptime(value, "%Y-%m").date()
