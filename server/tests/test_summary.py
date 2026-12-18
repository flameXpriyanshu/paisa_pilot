"""GET /summary: month totals, categories, and the daily chart fields."""

from datetime import date
from decimal import Decimal

from app.services.expense_service import month_summary
from app.timeutil import elapsed_days, today
from tests.conftest import add_expense

ORIGINAL_FIELDS = ("month", "total", "last_month_total", "expense_count", "top_categories")


def test_summary_for_a_month(client, db):
    add_expense(db, amount=4750, category="Food", spent_at=date(2026, 11, 3))
    add_expense(db, amount=1000, category="Food", spent_at=date(2026, 11, 20))
    add_expense(db, amount=2600, category="Transport", spent_at=date(2026, 11, 30))
    add_expense(db, amount=1900, category="Shopping", spent_at=date(2026, 11, 1))
    add_expense(db, amount=50, category="Health", spent_at=date(2026, 11, 15))
    add_expense(db, amount=9999, category="Bills", spent_at=date(2026, 10, 31))
    add_expense(db, amount=Decimal("123.45"), category="Food", spent_at=date(2026, 12, 1))
    add_expense(db, user_id="user-b", amount=7777, spent_at=date(2026, 11, 5))

    data = client.get("/summary?month=2026-11").json()
    # The fields older apps rely on keep exactly their old values.
    assert {field: data[field] for field in ORIGINAL_FIELDS} == {
        "month": "2026-11",
        "total": 4750 + 1000 + 2600 + 1900 + 50,
        "last_month_total": 9999,
        "expense_count": 5,
        "top_categories": [
            {"category": "Food", "total": 5750},
            {"category": "Transport", "total": 2600},
            {"category": "Shopping", "total": 1900},
        ],
    }


def test_totals_are_exact_with_decimals(client, db):
    # In floats 100.10 + 200.20 is 300.29999999999995; the total must be 300.30.
    add_expense(db, amount=Decimal("100.10"), category="Food", spent_at=date(2026, 11, 2))
    add_expense(db, amount=Decimal("200.20"), category="Food", spent_at=date(2026, 11, 2))
    for _ in range(10):
        add_expense(db, amount=Decimal("1.10"), category="Transport", spent_at=date(2026, 11, 4))

    data = client.get("/summary?month=2026-11").json()
    assert data["total"] == 311.3
    assert data["top_categories"] == [
        {"category": "Food", "total": 300.3},
        {"category": "Transport", "total": 11},
    ]
    assert data["daily"][1] == {"date": "2026-11-02", "total": 300.3}
    assert data["daily"][3] == {"date": "2026-11-04", "total": 11}
    # Inside the server the same numbers are exact Decimals.
    summary = month_summary(db, "user-a", date(2026, 11, 1))
    assert summary.total == Decimal("311.30")
    assert summary.top_categories[0].total == Decimal("300.30")
    assert summary.daily[1].total == Decimal("300.30")
    assert summary.highest_day.total == Decimal("300.30")


def test_summary_defaults_to_current_month_and_handles_no_data(client):
    data = client.get("/summary").json()
    assert data["month"] == today().strftime("%Y-%m")
    assert data["total"] == 0
    assert data["last_month_total"] == 0
    assert data["expense_count"] == 0
    assert data["top_categories"] == []
    assert data["categories"] == []
    assert data["highest_day"] is None
    assert data["daily_average"] == 0
    # Still one zero bar per day so far, so the chart has its x-axis.
    assert len(data["daily"]) == today().day
    assert {row["total"] for row in data["daily"]} == {0}


def test_current_month_runs_from_the_first_to_today(client, db):
    add_expense(db, amount=300, spent_at=today())
    data = client.get("/summary").json()
    days = [row["date"] for row in data["daily"]]
    assert days[0] == today().replace(day=1).isoformat()
    assert days[-1] == today().isoformat()
    assert data["daily"][-1]["total"] == 300
    assert data["highest_day"] == {"date": today().isoformat(), "total": 300}


def test_days_without_expenses_are_zero_filled(client, db):
    add_expense(db, amount=200, spent_at=date(2026, 11, 2))
    add_expense(db, amount=Decimal("49.50"), spent_at=date(2026, 11, 4))
    add_expense(db, amount=Decimal("0.50"), spent_at=date(2026, 11, 4))

    daily = client.get("/summary?month=2026-11").json()["daily"]
    assert daily[:5] == [
        {"date": "2026-11-01", "total": 0},
        {"date": "2026-11-02", "total": 200},
        {"date": "2026-11-03", "total": 0},
        {"date": "2026-11-04", "total": 50},  # two expenses on one day are summed
        {"date": "2026-11-05", "total": 0},
    ]


def test_a_past_month_has_every_day(client):
    assert len(client.get("/summary?month=2026-11").json()["daily"]) == 30
    february = client.get("/summary?month=2026-02").json()["daily"]
    assert len(february) == 28
    assert (february[0]["date"], february[-1]["date"]) == ("2026-02-01", "2026-02-28")
    assert len(client.get("/summary?month=2024-02").json()["daily"]) == 29  # leap year


def test_a_future_month_has_no_days(client):
    data = client.get("/summary?month=2099-01").json()
    assert data["daily"] == []
    assert data["daily_average"] == 0
    assert data["highest_day"] is None


def test_elapsed_days_helper():
    december = date(2026, 12, 1)
    assert elapsed_days(december, date(2026, 12, 18))[-1] == date(2026, 12, 18)
    assert len(elapsed_days(december, date(2026, 12, 18))) == 18
    assert len(elapsed_days(december, date(2027, 3, 5))) == 31  # past month
    assert elapsed_days(december, date(2026, 11, 30)) == []  # future month
    assert elapsed_days(december, date(2026, 12, 1)) == [date(2026, 12, 1)]  # the 1st


def test_daily_average_is_rounded_half_up(client, db):
    # ₹100 over November's 30 days = 3.333... -> 3.33
    add_expense(db, amount=100, spent_at=date(2026, 11, 10))
    assert client.get("/summary?month=2026-11").json()["daily_average"] == 3.33

    # ₹14.70 over February's 28 days = exactly 0.525. Half up gives 0.53;
    # banker's rounding (Python's default) would give 0.52.
    add_expense(db, amount=Decimal("14.70"), spent_at=date(2026, 2, 3))
    assert client.get("/summary?month=2026-02").json()["daily_average"] == 0.53
    assert month_summary(db, "user-a", date(2026, 2, 1)).daily_average == Decimal("0.53")


def test_highest_day_takes_the_earliest_on_a_tie(client, db):
    add_expense(db, amount=300, spent_at=date(2026, 11, 2))
    add_expense(db, amount=500, spent_at=date(2026, 11, 10))
    add_expense(db, amount=200, spent_at=date(2026, 11, 5))
    add_expense(db, amount=300, spent_at=date(2026, 11, 5))  # Nov 5 also totals 500
    add_expense(db, amount=500, spent_at=date(2026, 11, 20))

    data = client.get("/summary?month=2026-11").json()
    assert data["highest_day"] == {"date": "2026-11-05", "total": 500}


def test_categories_lists_every_category_largest_first(client, db):
    amounts = {"Food": 900, "Bills": 1200, "Health": 75, "Transport": 400, "Shopping": 650}
    for category, amount in amounts.items():
        add_expense(db, amount=amount, category=category, spent_at=date(2026, 11, 8))
    add_expense(db, amount=100, category="Food", spent_at=date(2026, 11, 9))  # Food: 1000

    data = client.get("/summary?month=2026-11").json()
    assert data["categories"] == [
        {"category": "Bills", "total": 1200},
        {"category": "Food", "total": 1000},
        {"category": "Shopping", "total": 650},
        {"category": "Transport", "total": 400},
        {"category": "Health", "total": 75},
    ]
    assert data["top_categories"] == data["categories"][:3]


def test_other_users_and_other_months_are_left_out(client, db):
    add_expense(db, amount=250, category="Food", spent_at=date(2026, 11, 3))
    add_expense(db, user_id="user-b", amount=9000, category="Bills", spent_at=date(2026, 11, 3))
    add_expense(db, user_id="user-b", amount=8000, category="Shopping", spent_at=date(2026, 11, 4))
    add_expense(db, amount=7000, category="Bills", spent_at=date(2026, 10, 31))
    add_expense(db, amount=6000, category="Bills", spent_at=date(2026, 12, 1))

    data = client.get("/summary?month=2026-11").json()
    assert data["categories"] == [{"category": "Food", "total": 250}]
    assert data["highest_day"] == {"date": "2026-11-03", "total": 250}
    assert sum(row["total"] for row in data["daily"]) == 250

    # user-b sees only their own month.
    other = client.get("/summary?month=2026-11", headers={"X-Test-User": "user-b"}).json()
    assert other["total"] == 17000
    assert other["highest_day"] == {"date": "2026-11-03", "total": 9000}


def test_january_compares_with_previous_december(client, db):
    add_expense(db, amount=10, spent_at=date(2025, 12, 31))
    add_expense(db, amount=20, spent_at=date(2026, 1, 1))
    data = client.get("/summary?month=2026-01").json()
    assert data["total"] == 20
    assert data["last_month_total"] == 10


def test_bad_month_is_422(client):
    for value in ("2026-13", "December", "2026-1"):
        response = client.get(f"/summary?month={value}")
        assert response.status_code == 422
        assert response.json()["error"]["field"] == "month"
