"""POST /extract with a fake LLM: masking, conversion, checks, retry, fallback."""

import json
from datetime import timedelta
from decimal import Decimal
from pathlib import Path

import pytest

from app.llm.client import LLMError, LLMInvalidOutput, LLMTimeout
from app.schemas.extract import LLMConfidence, LLMExtraction
from app.services.extraction import empty_result, mask_sensitive_numbers, to_response
from app.timeutil import today

SAMPLES = json.loads((Path(__file__).parent / "data" / "extract_samples.json").read_text("utf-8"))


def llm_answer(**overrides) -> LLMExtraction:
    data = {
        "amount_rupees": 250,
        "merchant": "Auto rickshaw",
        "spent_at": today().isoformat(),
        "category": "Transport",
        "payment_mode": "Cash",
        "note": None,
        "confidence": LLMConfidence(
            amount=0.95, merchant=0.8, spent_at=0.6, category=0.9, payment_mode=0.4
        ),
    }
    data.update(overrides)
    return LLMExtraction(**data)


def test_extract_returns_the_amount_in_rupees(client, fake_llm):
    fake_llm.parse_results = [llm_answer(amount_rupees=450.5)]
    response = client.post("/extract", json={"text": "450.50 swiggy", "source": "text"})
    assert response.status_code == 200
    data = response.json()
    assert data == {
        "extracted": True,
        "amount": 450.5,
        "merchant": "Auto rickshaw",
        "spent_at": today().isoformat(),
        "category": "Transport",
        "payment_mode": "Cash",
        "note": None,
        "confidence": {
            "amount": 0.95, "merchant": 0.8, "spent_at": 0.6, "category": 0.9, "payment_mode": 0.4,
        },
    }


def test_prompt_contains_today_and_masked_text(client, fake_llm):
    fake_llm.parse_results = [llm_answer()]
    client.post("/extract", json={"text": "Card 4111 1111 1111 1111 total 500", "source": "receipt"})
    call = fake_llm.parse_calls[0]
    assert today().isoformat() in call["system"]
    assert "4111" not in call["prompt"]
    assert "[number]" in call["prompt"]
    assert "receipt" in call["prompt"]
    assert call["timeout"] <= 10


def test_masking_keeps_amounts_and_hides_long_numbers():
    assert mask_sensitive_numbers("Paid 1000000 rent") == "Paid 1000000 rent"
    assert mask_sensitive_numbers("Total 561.00") == "Total 561.00"
    assert mask_sensitive_numbers("A/c 123456789012 debited") == "A/c [number] debited"
    assert mask_sensitive_numbers("Call 9876543210") == "Call [number]"
    assert mask_sensitive_numbers("VISA 4111-1111-1111-1111") == "VISA [number]"
    assert mask_sensitive_numbers("Card 4111 1111 1111 1111") == "Card [number]"


def test_masking_on_the_sample_receipts():
    for sample in SAMPLES:
        masked = mask_sensitive_numbers(sample["text"])
        assert "4111 1111 1111 1111" not in masked
        assert "9876543210" not in masked
        assert "634512987712" not in masked
    dmart = next(s for s in SAMPLES if s["id"] == "receipt-dmart-card")
    assert "729.00" in mask_sensitive_numbers(dmart["text"])


def test_out_of_range_and_future_values_become_null(client, fake_llm):
    fake_llm.parse_results = [
        llm_answer(
            amount_rupees=2_000_000,  # above ₹10,00,000
            spent_at=(today() + timedelta(days=3)).isoformat(),
            merchant="   ",
        )
    ]
    data = client.post("/extract", json={"text": "something"}).json()
    assert data["extracted"] is True
    assert data["amount"] is None
    assert data["spent_at"] is None
    assert data["merchant"] is None
    assert data["confidence"]["amount"] == 0
    assert data["confidence"]["spent_at"] == 0
    assert data["confidence"]["merchant"] == 0
    assert data["category"] == "Transport"


def test_bad_date_string_and_zero_amount_become_null(client, fake_llm):
    fake_llm.parse_results = [llm_answer(spent_at="15/12/2026", amount_rupees=0)]
    data = client.post("/extract", json={"text": "x"}).json()
    assert data["spent_at"] is None
    assert data["amount"] is None


# Round to 2 decimals first, then range-check: we judge the amount the user
# will see on the Confirm screen (99.999 shows as ₹100.00, so it is kept).
@pytest.mark.parametrize(
    ("llm_amount", "expected"),
    [
        (250, Decimal("250.00")),
        (99.999, Decimal("100.00")),
        (450.555, Decimal("450.56")),  # half up, from the digits the model wrote
        (0.995, Decimal("1.00")),  # rounds up to ₹1: allowed
        (0.994, None),  # rounds to ₹0.99: below ₹1
        (1_000_000.004, Decimal("1000000.00")),
        (1_000_000.005, None),  # rounds to ₹10,00,000.01: above the limit
        (2_000_000, None),
        (-50, None),
        (1e30, None),  # absurd, and must not crash the rounding
        (float("nan"), None),
        (None, None),
    ],
)
def test_amount_is_rounded_then_range_checked(llm_amount, expected):
    result = to_response(llm_answer(amount_rupees=llm_amount), today())
    assert result.amount == expected
    if expected is None:
        assert result.confidence.amount == 0


def test_confidence_is_clamped(client, fake_llm):
    fake_llm.parse_results = [
        llm_answer(confidence=LLMConfidence(
            amount=1.7, merchant=-0.2, spent_at=0.5, category=0.5, payment_mode=0.5
        ))
    ]
    data = client.post("/extract", json={"text": "x"}).json()
    assert data["confidence"]["amount"] == 1.0
    assert data["confidence"]["merchant"] == 0.0


def test_invalid_output_is_retried_once(client, fake_llm):
    fake_llm.parse_results = [LLMInvalidOutput("bad json"), llm_answer()]
    data = client.post("/extract", json={"text": "250 auto"}).json()
    assert data["extracted"] is True
    assert data["amount"] == 250
    assert len(fake_llm.parse_calls) == 2


def test_two_failures_return_empty_fields(client, fake_llm):
    fake_llm.parse_results = [LLMInvalidOutput("bad"), LLMError("down")]
    response = client.post("/extract", json={"text": "250 auto"})
    assert response.status_code == 200
    data = response.json()
    assert data["extracted"] is False
    fields = ("amount", "merchant", "spent_at", "category", "payment_mode", "note")
    assert all(data[f] is None for f in fields)
    assert set(data["confidence"].values()) == {0}


def test_timeout_does_not_retry(client, fake_llm):
    fake_llm.parse_results = [LLMTimeout("slow"), llm_answer()]
    data = client.post("/extract", json={"text": "250 auto"}).json()
    assert data["extracted"] is False
    assert len(fake_llm.parse_calls) == 1


# --- note: WHAT was bought -----------------------------------------------------


def test_note_is_returned_with_items_and_no_merchant(client, fake_llm):
    # "200 rupees on dal and tel": no shop named, so merchant stays null and
    # the app asks for it; the items become the note and decide the category.
    fake_llm.parse_results = [
        llm_answer(amount_rupees=200, merchant=None, category="Groceries", note="Dal and oil")
    ]
    data = client.post("/extract", json={"text": "200 rupees on dal and tel"}).json()
    assert data["note"] == "Dal and oil"
    assert data["merchant"] is None
    assert data["confidence"]["merchant"] == 0
    assert data["category"] == "Groceries"


@pytest.mark.parametrize(
    ("llm_note", "expected"),
    [
        ("  Biscuits  ", "Biscuits"),  # trimmed
        ("Atta,\n  rice\tand milk", "Atta, rice and milk"),  # receipt newlines -> one line
        ("दाल और तेल", "दाल और तेल"),  # Hindi passes through untouched
        ("", None),
        ("   ", None),
        (None, None),
    ],
)
def test_note_is_trimmed_or_null(llm_note, expected):
    assert to_response(llm_answer(note=llm_note), today()).note == expected


def test_note_is_cut_to_200_characters():
    # "Biscuit " is 8 characters, so the 200th character is a space: the cut
    # keeps 25 words and the trailing space is trimmed away.
    note = to_response(llm_answer(note="Biscuit " * 50), today()).note
    assert note == ("Biscuit " * 25).strip()
    assert len(note) == 199


def test_note_masks_sensitive_numbers():
    note = to_response(llm_answer(note="Recharge for 9876543210"), today()).note
    assert note == "Recharge for [number]"


def test_failed_result_has_no_note():
    assert empty_result().note is None
    assert empty_result().model_dump(mode="json")["note"] is None


@pytest.mark.parametrize("placeholder", ["Local shop", "local SHOP", "Unknown", "Store", " N/A "])
def test_placeholder_merchant_becomes_null(placeholder):
    result = to_response(llm_answer(merchant=placeholder), today())
    assert result.merchant is None
    assert result.confidence.merchant == 0


def test_real_merchants_are_kept():
    for merchant in ("Swiggy", "Auto", "Kirana", "Sharma General Store"):
        assert to_response(llm_answer(merchant=merchant), today()).merchant == merchant


def test_prompt_teaches_hindi_numbers_and_the_note_rules(client, fake_llm):
    fake_llm.parse_results = [llm_answer()]
    client.post("/extract", json={"text": "डेढ़ सौ की चाय"})
    call = fake_llm.parse_calls[0]
    assert "डेढ़ सौ की चाय" in call["prompt"]  # Devanagari reaches the LLM intact
    system = call["system"]
    assert '"ढाई सौ" = 250' in system
    assert '"डेढ़ हज़ार" = 1500' in system
    assert "English letters" in system  # merchant transliterated
    assert "Never invent one" in system
    assert "WHAT was bought" in system


def test_extract_validates_input(client):
    assert client.post("/extract", json={"text": "   "}).status_code == 422
    assert client.post("/extract", json={"text": "x" * 4001}).status_code == 422
    assert client.post("/extract", json={"text": "250", "source": "photo"}).status_code == 422
