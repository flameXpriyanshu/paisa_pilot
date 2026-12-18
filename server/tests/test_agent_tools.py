"""The agent's 3 tools against seeded data, plus the date helpers they rely on."""

import json
from datetime import date
from decimal import Decimal

import pytest

from app.money import format_inr
from app.services.agent_tools import (
    CompareArgs,
    SearchArgs,
    SummaryArgs,
    compare_periods,
    get_spending_summary,
    run_tool,
    search_expenses,
    status_for,
)
from app.timeutil import last_week_range, month_range, previous_month_range
from tests.conftest import add_expense

NOV = (date(2026, 11, 1), date(2026, 11, 30))
DEC = (date(2026, 12, 1), date(2026, 12, 31))


@pytest.fixture
def seeded(db):
    add_expense(db, amount=890, merchant="Dominos", category="Food", spent_at=date(2026, 12, 3))
    add_expense(db, amount=450, merchant="Swiggy", category="Food", spent_at=date(2026, 12, 5),
                note="team dinner")
    add_expense(db, amount=380, merchant="Zomato", category="Food", spent_at=date(2026, 12, 5))
    add_expense(db, amount=230, merchant="Uber", category="Transport", spent_at=date(2026, 12, 6))
    add_expense(db, amount=4000, merchant="Swiggy", category="Food", spent_at=date(2026, 11, 10))
    add_expense(db, amount=1000, merchant="BESCOM", category="Bills", spent_at=date(2026, 11, 12))
    # Another user's big expense must never show up for user-a.
    add_expense(db, user_id="user-b", amount=99_999, merchant="Swiggy", category="Food",
                spent_at=date(2026, 12, 4))
    return db


# --- Date helpers -----------------------------------------------------------


@pytest.mark.parametrize(
    ("today_", "expected"),
    [
        (date(2026, 12, 17), (date(2026, 12, 7), date(2026, 12, 13))),  # Thursday
        (date(2026, 12, 14), (date(2026, 12, 7), date(2026, 12, 13))),  # Monday
        (date(2026, 12, 20), (date(2026, 12, 7), date(2026, 12, 13))),  # Sunday
        (date(2027, 1, 2), (date(2026, 12, 21), date(2026, 12, 27))),   # across the year
    ],
)
def test_last_week_is_previous_monday_to_sunday(today_, expected):
    start, end = last_week_range(today_)
    assert (start, end) == expected
    assert start.weekday() == 0 and end.weekday() == 6


def test_month_ranges():
    assert month_range(date(2026, 2, 10)) == (date(2026, 2, 1), date(2026, 2, 28))
    assert previous_month_range(date(2026, 1, 15)) == (date(2025, 12, 1), date(2025, 12, 31))


@pytest.mark.parametrize(
    ("amount", "text"),
    [
        (Decimal("120000"), "₹1,20,000"),
        (Decimal("4750.00"), "₹4,750"),  # decimals only when they aren't zero
        (Decimal("450.5"), "₹450.50"),
        (Decimal("0.5"), "₹0.50"),
        (Decimal("1000000"), "₹10,00,000"),
        (Decimal("12345678.9"), "₹1,23,45,678.90"),  # crore grouping
        (Decimal("99.999"), "₹100"),  # rounds half up to 2 places first
        (Decimal("-2300"), "-₹2,300"),
        (0, "₹0"),
    ],
)
def test_format_inr_uses_indian_grouping(amount, text):
    assert format_inr(amount) == text


# --- get_spending_summary -----------------------------------------------------


def test_summary_by_category(seeded):
    result = get_spending_summary(seeded, "user-a", SummaryArgs(start=DEC[0], end=DEC[1]))
    assert result["total"] == {"rupees": 1950.0, "display": "₹1,950"}
    assert result["expense_count"] == 4
    assert [(g["key"], g["total"]["rupees"], g["count"]) for g in result["groups"]] == [
        ("Food", 1720.0, 3),
        ("Transport", 230.0, 1),
    ]


def test_summary_by_day_is_in_date_order(seeded):
    result = get_spending_summary(
        seeded, "user-a", SummaryArgs(start=DEC[0], end=DEC[1], group_by="day")
    )
    assert [g["key"] for g in result["groups"]] == ["2026-12-03", "2026-12-05", "2026-12-06"]


def test_summary_with_no_data_says_zero(seeded):
    result = get_spending_summary(
        seeded, "user-a", SummaryArgs(start=date(2026, 6, 1), end=date(2026, 6, 30))
    )
    assert result["total"]["rupees"] == 0
    assert result["expense_count"] == 0
    assert result["groups"] == []


# --- search_expenses ----------------------------------------------------------


def test_search_is_largest_first_and_only_mine(seeded):
    result, rows = search_expenses(seeded, "user-a", SearchArgs(category="Food", start=DEC[0], end=DEC[1]))
    assert [e["merchant"] for e in result["expenses"]] == ["Dominos", "Swiggy", "Zomato"]
    assert result["expenses"][0]["amount"]["display"] == "₹890"
    assert all(row.user_id == "user-a" for row in rows)


def test_search_text_matches_merchant_or_note_and_respects_limit(seeded):
    result, _ = search_expenses(seeded, "user-a", SearchArgs(query="dinner"))
    assert [e["merchant"] for e in result["expenses"]] == ["Swiggy"]
    result, _ = search_expenses(seeded, "user-a", SearchArgs(query="swiggy", limit=1))
    assert result["count"] == 1
    assert result["expenses"][0]["amount"]["rupees"] == 4000.0  # Nov, the bigger one


def test_search_args_are_validated():
    with pytest.raises(ValueError):
        SearchArgs(limit=50)
    with pytest.raises(ValueError):
        SearchArgs(category="Travel")
    with pytest.raises(ValueError):
        SearchArgs(start=date(2026, 12, 10), end=date(2026, 12, 1))


# --- compare_periods ------------------------------------------------------------


def test_compare_november_and_december(seeded):
    result = compare_periods(
        seeded, "user-a", CompareArgs(a_start=NOV[0], a_end=NOV[1], b_start=DEC[0], b_end=DEC[1])
    )
    assert result["period_a"]["total"]["rupees"] == 5000.0
    assert result["period_b"]["total"]["rupees"] == 1950.0
    assert result["change"]["rupees"] == -3050.0
    assert result["change_percent"] == -61.0
    assert result["period_b"]["by_category"]["Food"]["rupees"] == 1720.0


def test_compare_with_empty_first_period_has_no_percent(seeded):
    result = compare_periods(
        seeded, "user-a",
        CompareArgs(a_start=date(2026, 6, 1), a_end=date(2026, 6, 30), b_start=DEC[0], b_end=DEC[1]),
    )
    assert result["change_percent"] is None


# --- run_tool and status lines --------------------------------------------------


def test_run_tool_returns_json_and_rows(seeded):
    outcome = run_tool(seeded, "user-a", "search_expenses", {"category": "Food", "limit": 2})
    assert outcome.is_error is False
    assert json.loads(outcome.content)["count"] == 2
    assert len(outcome.rows) == 2


def test_tool_json_has_exact_decimal_amounts(db):
    # json.dumps can't write a Decimal; the tools must still answer, exactly.
    add_expense(db, amount=Decimal("100.10"), merchant="Chai Point", spent_at=date(2026, 10, 2))
    add_expense(db, amount=Decimal("200.20"), merchant="Chai Point", spent_at=date(2026, 10, 3))
    outcome = run_tool(db, "user-a", "get_spending_summary", {"start": "2026-10-01", "end": "2026-10-31"})
    assert outcome.is_error is False
    assert json.loads(outcome.content)["total"] == {"rupees": 300.3, "display": "₹300.30"}

    outcome = run_tool(db, "user-a", "search_expenses", {"query": "chai"})
    amounts = [e["amount"] for e in json.loads(outcome.content)["expenses"]]
    assert amounts == [{"rupees": 200.2, "display": "₹200.20"}, {"rupees": 100.1, "display": "₹100.10"}]

    outcome = run_tool(db, "user-a", "compare_periods", {
        "a_start": "2026-09-01", "a_end": "2026-09-30", "b_start": "2026-10-01", "b_end": "2026-10-31",
    })
    assert json.loads(outcome.content)["change"] == {"rupees": 300.3, "display": "₹300.30"}


def test_run_tool_reports_bad_input_and_unknown_tools(seeded):
    bad = run_tool(seeded, "user-a", "get_spending_summary", {"start": "yesterday"})
    assert bad.is_error is True
    assert "Invalid arguments" in bad.content

    unknown = run_tool(seeded, "user-a", "delete_everything", {})
    assert unknown.is_error is True


def test_other_users_data_never_leaks_through_tools(seeded):
    outcome = run_tool(seeded, "user-a", "search_expenses", {"query": "swiggy", "limit": 20})
    amounts = [e["amount"]["rupees"] for e in json.loads(outcome.content)["expenses"]]
    assert 99_999.0 not in amounts

    outcome = run_tool(seeded, "user-b", "get_spending_summary",
                       {"start": "2026-12-01", "end": "2026-12-31"})
    assert json.loads(outcome.content)["total"]["rupees"] == 99_999.0


def test_status_lines():
    assert status_for("get_spending_summary", {}) == "Checking your expenses…"
    assert status_for("search_expenses", {}) == "Searching your expenses…"
    assert status_for(
        "compare_periods", {"a_start": "2026-11-01", "b_start": "2026-12-01"}
    ) == "Comparing November and December…"
    assert status_for("compare_periods", {"a_start": "oops"}) == "Checking your expenses…"
