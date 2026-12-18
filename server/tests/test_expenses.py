"""Expenses API: CRUD, every validation rule, user isolation, paging, filters, duplicates."""

import json
from datetime import datetime, timedelta, timezone

import pytest

from app import messages
from app.timeutil import today
from tests.conftest import add_expense

USER_B = {"X-Test-User": "user-b"}


def valid_body(**overrides):
    body = {
        "amount": 450,
        "merchant": "Swiggy",
        "category": "Food",
        "payment_mode": "UPI",
        "spent_at": today().isoformat(),
        "note": "Dinner",
        "source": "text",
        "ai_confidence": 0.9,
    }
    body.update(overrides)
    return body


# --- Create ---------------------------------------------------------------


def test_create_returns_the_expense(client):
    response = client.post("/expenses", json=valid_body())
    assert response.status_code == 201
    data = response.json()
    assert data["amount"] == 450
    assert data["merchant"] == "Swiggy"
    assert data["source"] == "text"
    assert data["ai_confidence"] == 0.9
    assert data["created_at"].endswith("Z")
    assert set(data) == {
        "id", "amount", "merchant", "category", "payment_mode", "spent_at",
        "note", "source", "ai_confidence", "created_at", "updated_at",
    }


def test_create_defaults_source_to_manual_and_trims_merchant(client):
    body = valid_body(merchant="  DMart  ")
    del body["source"], body["ai_confidence"], body["note"]
    data = client.post("/expenses", json=body).json()
    assert data["source"] == "manual"
    assert data["merchant"] == "DMart"
    assert data["note"] is None
    assert data["ai_confidence"] is None


def test_amounts_are_rupees_sent_as_json_numbers(client):
    # Decimals come back as decimals, whole rupees as integers, never strings.
    data = client.post("/expenses", json=valid_body(amount=450.5)).json()
    assert data["amount"] == 450.5 and isinstance(data["amount"], float)
    data = client.post("/expenses", json=valid_body(amount=350, merchant="Uber")).json()
    assert data["amount"] == 350 and isinstance(data["amount"], int)


@pytest.mark.parametrize("amount", [1, 1.5, 999_999.99, 1_000_000])
def test_amounts_from_one_rupee_to_ten_lakh_are_allowed(client, amount):
    response = client.post("/expenses", json=valid_body(amount=amount))
    assert response.status_code == 201
    assert response.json()["amount"] == amount


@pytest.mark.parametrize(
    ("overrides", "field", "message"),
    [
        ({"amount": 0}, "amount", messages.AMOUNT),
        ({"amount": -100}, "amount", messages.AMOUNT),
        ({"amount": 0.99}, "amount", messages.AMOUNT),  # below ₹1
        ({"amount": 1_000_000.01}, "amount", messages.AMOUNT),  # above ₹10,00,000
        ({"amount": 450.555}, "amount", messages.AMOUNT),  # 3 decimal places
        ({"amount": 100.1 + 200.2}, "amount", messages.AMOUNT),  # float noise: 300.29999999999995
        ({"amount": True}, "amount", messages.AMOUNT),
        ({"amount": "450"}, "amount", messages.AMOUNT),
        ({"amount": None}, "amount", messages.AMOUNT),
        ({"merchant": ""}, "merchant", messages.MERCHANT),
        ({"merchant": "   "}, "merchant", messages.MERCHANT),
        ({"merchant": "x" * 61}, "merchant", messages.MERCHANT),
        ({"spent_at": "2999-01-01"}, "spent_at", messages.DATE),
        ({"spent_at": "not-a-date"}, "spent_at", messages.DATE),
        ({"category": "Travel"}, "category", messages.CATEGORY),
        ({"payment_mode": "Cheque"}, "payment_mode", messages.PAYMENT_MODE),
        ({"note": "x" * 201}, "note", messages.NOTE),
    ],
)
def test_create_rejects_invalid_fields(client, overrides, field, message):
    response = client.post("/expenses", json=valid_body(**overrides))
    assert response.status_code == 422
    assert response.json()["error"] == {
        "code": "validation_error",
        "message": message,
        "field": field,
    }


def test_nan_and_infinity_are_rejected(client):
    # Python's JSON parser accepts these non-standard words, so check them too.
    for word in ("NaN", "Infinity", "-Infinity"):
        raw = json.dumps(valid_body()).replace('"amount": 450', f'"amount": {word}')
        assert word in raw
        response = client.post(
            "/expenses", content=raw, headers={"Content-Type": "application/json"}
        )
        assert response.status_code == 422
        assert response.json()["error"]["field"] == "amount"


def test_missing_required_field_uses_field_message(client):
    body = valid_body()
    del body["merchant"]
    response = client.post("/expenses", json=body)
    assert response.status_code == 422
    assert response.json()["error"]["message"] == messages.MERCHANT

    del body["amount"]
    body["merchant"] = "Swiggy"
    assert client.post("/expenses", json=body).json()["error"] == {
        "code": "validation_error", "message": messages.AMOUNT, "field": "amount",
    }


def test_max_amount_and_200_char_note_are_allowed(client):
    response = client.post(
        "/expenses", json=valid_body(amount=1_000_000, note="x" * 200, merchant="y" * 60)
    )
    assert response.status_code == 201


# --- Duplicates -------------------------------------------------------------


def test_same_amount_and_merchant_within_two_minutes_is_409(client):
    assert client.post("/expenses", json=valid_body()).status_code == 201
    response = client.post("/expenses", json=valid_body(merchant="swiggy"))
    assert response.status_code == 409
    assert response.json()["error"]["code"] == "duplicate"
    assert response.json()["error"]["message"] == messages.DUPLICATE


def test_duplicate_check_compares_exact_decimal_amounts(client):
    assert client.post("/expenses", json=valid_body(amount=450.5)).status_code == 201
    assert client.post("/expenses", json=valid_body(amount=450.5)).status_code == 409
    assert client.post("/expenses", json=valid_body(amount=450.51)).status_code == 201


def test_allow_duplicate_saves_anyway(client):
    client.post("/expenses", json=valid_body())
    response = client.post("/expenses?allow_duplicate=true", json=valid_body())
    assert response.status_code == 201


def test_older_or_different_expense_is_not_a_duplicate(client, db):
    add_expense(db, created_at=datetime.now(timezone.utc) - timedelta(minutes=3))
    assert client.post("/expenses", json=valid_body()).status_code == 201
    assert client.post("/expenses", json=valid_body(amount=451)).status_code == 201


def test_other_users_expense_is_not_a_duplicate(client):
    client.post("/expenses", json=valid_body(), headers=USER_B)
    assert client.post("/expenses", json=valid_body()).status_code == 201


# --- List -----------------------------------------------------------------


def test_list_is_newest_first_and_paged(client, db):
    base = today()
    for i in range(5):
        add_expense(db, merchant=f"Shop {i}", spent_at=base - timedelta(days=i))

    first = client.get("/expenses?limit=2").json()
    assert [e["merchant"] for e in first["items"]] == ["Shop 0", "Shop 1"]
    assert first["has_more"] is True
    assert first["limit"] == 2 and first["offset"] == 0

    last = client.get("/expenses?limit=2&offset=4").json()
    assert [e["merchant"] for e in last["items"]] == ["Shop 4"]
    assert last["has_more"] is False


def test_same_day_ties_break_on_created_at(client, db):
    now = datetime.now(timezone.utc)
    add_expense(db, merchant="Earlier", created_at=now - timedelta(hours=2))
    add_expense(db, merchant="Later", created_at=now - timedelta(hours=1))
    items = client.get("/expenses").json()["items"]
    assert [e["merchant"] for e in items] == ["Later", "Earlier"]


def test_list_filters(client, db):
    base = today()
    add_expense(db, merchant="Swiggy", category="Food", spent_at=base)
    add_expense(db, merchant="Uber", category="Transport", note="office cab", spent_at=base)
    add_expense(db, merchant="DMart", category="Groceries", spent_at=base - timedelta(days=40))

    def merchants(query: str) -> list[str]:
        return sorted(e["merchant"] for e in client.get(f"/expenses?{query}").json()["items"])

    assert merchants("q=swig") == ["Swiggy"]
    assert merchants("q=OFFICE") == ["Uber"]  # matches the note, any case
    assert merchants("category=Transport") == ["Uber"]
    assert merchants(f"start={(base - timedelta(days=7)).isoformat()}") == ["Swiggy", "Uber"]
    assert merchants(f"end={(base - timedelta(days=30)).isoformat()}") == ["DMart"]
    assert merchants("q=%25") == []  # a literal % matches nothing, not everything


def test_list_rejects_unknown_category(client):
    response = client.get("/expenses?category=Travel")
    assert response.status_code == 422
    assert response.json()["error"]["message"] == messages.CATEGORY


# --- Update and delete ------------------------------------------------------


def test_patch_changes_only_sent_fields(client):
    created = client.post("/expenses", json=valid_body()).json()
    response = client.patch(f"/expenses/{created['id']}", json={"amount": 99.99, "note": None})
    assert response.status_code == 200
    data = response.json()
    assert data["amount"] == 99.99
    assert data["note"] is None
    assert data["merchant"] == "Swiggy"
    assert data["category"] == "Food"


def test_patch_validates_and_rejects_null_for_required_fields(client):
    created = client.post("/expenses", json=valid_body()).json()
    url = f"/expenses/{created['id']}"
    assert client.patch(url, json={"merchant": ""}).json()["error"]["message"] == messages.MERCHANT
    assert client.patch(url, json={"amount": None}).status_code == 422
    assert client.patch(url, json={"amount": 450.555}).json()["error"]["field"] == "amount"
    assert client.patch(url, json={"spent_at": None}).status_code == 422
    assert client.patch(url, json={"category": None}).status_code == 422


def test_delete_then_get_404(client):
    created = client.post("/expenses", json=valid_body()).json()
    assert client.delete(f"/expenses/{created['id']}").status_code == 204
    assert client.delete(f"/expenses/{created['id']}").status_code == 404
    assert client.get("/expenses").json()["items"] == []


def test_unknown_id_is_404(client):
    response = client.patch(
        "/expenses/00000000-0000-0000-0000-000000000000", json={"amount": 100}
    )
    assert response.status_code == 404
    assert response.json()["error"]["code"] == "not_found"


# --- Isolation --------------------------------------------------------------


def test_users_cannot_see_or_change_each_others_expenses(client):
    mine = client.post("/expenses", json=valid_body()).json()

    assert client.get("/expenses", headers=USER_B).json()["items"] == []
    assert client.patch(
        f"/expenses/{mine['id']}", json={"amount": 1}, headers=USER_B
    ).status_code == 404
    assert client.delete(f"/expenses/{mine['id']}", headers=USER_B).status_code == 404

    # Still there and unchanged for the owner.
    items = client.get("/expenses").json()["items"]
    assert len(items) == 1 and items[0]["amount"] == 450
