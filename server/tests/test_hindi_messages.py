"""When the app is in Hindi (X-App-Language: hi), everything the server
writes for the user is Hindi too: errors, Ask status lines and Ask errors."""

import re

from app import messages
from app.services.agent_tools import status_for
from app.timeutil import today
from tests.conftest import answer_turn, parse_sse, tool_turn

HI = {"X-App-Language": "hi"}
MASCULINE_FIRST_PERSON = re.compile(r"(सकता|रहा|पाया) हूँ")


def is_hindi(text: str) -> bool:
    return any("ऀ" <= ch <= "ॿ" for ch in text)


def expense(**overrides):
    body = {"amount": 120, "merchant": "Chai Point", "category": "Food",
            "payment_mode": "UPI", "spent_at": str(today()), "source": "manual"}
    body.update(overrides)
    return body


def test_every_message_has_a_gender_neutral_hindi_version():
    english = [messages.AMOUNT, messages.MERCHANT, messages.DATE, messages.CATEGORY,
               messages.PAYMENT_MODE, messages.NOTE, messages.CHAT_MESSAGE, messages.MONTH,
               messages.DUPLICATE, messages.NOT_FOUND, messages.DAILY_LIMIT,
               messages.SESSION_EXPIRED, messages.SERVER_ERROR, messages.AGENT_ERROR,
               messages.OFF_TOPIC, messages.SUMMARY_STATUS, messages.SEARCH_STATUS]
    for text in english:
        hindi = messages.localize(text, "hi")
        assert is_hindi(hindi), text
        assert not MASCULINE_FIRST_PERSON.search(hindi), hindi
        assert messages.localize(text, "en") == text


def test_validation_error_is_hindi(client):
    r = client.post("/expenses", json=expense(amount=0.5), headers=HI)
    assert r.status_code == 422
    assert r.json()["error"] == {"code": "validation_error", "field": "amount",
                                 "message": messages.HINDI[messages.AMOUNT]}


def test_missing_field_error_is_hindi(client):
    body = expense()
    del body["merchant"]
    r = client.post("/expenses", json=body, headers=HI)
    assert r.json()["error"]["message"] == messages.HINDI[messages.MERCHANT]


def test_not_found_is_hindi_and_english_stays_english(client):
    url = "/expenses/00000000-0000-0000-0000-000000000000"
    assert client.delete(url, headers=HI).json()["error"]["message"] == "यह खर्च मौजूद नहीं है।"
    assert client.delete(url).json()["error"]["message"] == messages.NOT_FOUND


def test_duplicate_question_is_hindi(client):
    client.post("/expenses", json=expense(), headers=HI)
    r = client.post("/expenses", json=expense(), headers=HI)
    assert r.status_code == 409
    assert r.json()["error"]["message"] == messages.HINDI[messages.DUPLICATE]


def test_ask_status_lines_are_hindi(client, fake_llm):
    fake_llm.turns = [
        tool_turn("compare_periods", {"a_start": "2026-11-01", "a_end": "2026-11-30",
                                      "b_start": "2026-12-01", "b_end": "2026-12-31"}),
        answer_turn("पिछले महीने से कम।"),
    ]
    r = client.post("/agent/chat", json={"message": "पिछले महीने से तुलना करो", "history": []},
                    headers=HI)
    statuses = [data["text"] for event, data in parse_sse(r.text) if event == "status"]
    assert statuses[0] == "आपके खर्चे देखे जा रहे हैं…"
    assert "नवंबर और दिसंबर की तुलना हो रही है…" in statuses


def test_status_for_in_both_languages():
    assert status_for("search_expenses", {}, "hi") == "आपके खर्चों में खोजा जा रहा है…"
    assert status_for("search_expenses", {}) == "Searching your expenses…"
    assert status_for("compare_periods", {"a_start": "oops"}, "hi") == "आपके खर्चे देखे जा रहे हैं…"
