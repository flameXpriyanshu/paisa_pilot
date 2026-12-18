"""X-App-Language: parsing the header, and the language reaching the prompts."""

import pytest

from app import messages
from app.language import parse_language, parse_voice_gender
from app.llm.client import TurnDone
from app.services.agent import ANSWER_LANGUAGE, HINDI_VOICE, OFF_TOPIC
from tests.conftest import answer_turn, parse_sse
from tests.test_extract import llm_answer


@pytest.mark.parametrize(
    ("header", "expected"),
    [
        (None, "en"),  # old apps send no header
        ("", "en"),
        ("en", "en"),
        ("hi", "hi"),
        ("HI", "hi"),
        (" hi ", "hi"),
        ("fr", "en"),  # unknown -> English
        ("hi-IN", "en"),  # only the exact codes from docs/API.md
    ],
)
def test_parse_language(header, expected):
    assert parse_language(header) == expected


def extract_system_prompt(client, fake_llm, headers=None) -> str:
    fake_llm.parse_results = [llm_answer()]
    client.post("/extract", json={"text": "200 rupees on dal and tel"}, headers=headers or {})
    return fake_llm.parse_calls[-1]["system"]


def test_extract_note_is_english_by_default(client, fake_llm):
    for headers in (None, {"X-App-Language": "en"}, {"X-App-Language": "fr"}):
        system = extract_system_prompt(client, fake_llm, headers)
        assert "written in English" in system
        assert '"Dal and oil"' in system
        assert "दाल और तेल" not in system


def test_extract_note_is_hindi_when_the_app_is_hindi(client, fake_llm):
    system = extract_system_prompt(client, fake_llm, {"X-App-Language": "hi"})
    assert "written in Hindi in Devanagari script" in system
    assert '"दाल और तेल"' in system
    # Merchants stay in English letters whatever the app language.
    assert "Always in English letters" in system


def ask_agent(client, fake_llm, headers=None, turns=None):
    fake_llm.turns = turns or [answer_turn("ok")]
    response = client.post("/agent/chat", json={"message": "खाने पर कितना खर्च हुआ?"},
                           headers=headers or {})
    return fake_llm.stream_calls[-1]["system"], parse_sse(response.text)


def test_agent_answers_in_english_by_default(client, fake_llm):
    for headers in (None, {"X-App-Language": "en"}, {"X-App-Language": "xx"}):
        system, _ = ask_agent(client, fake_llm, headers)
        # A Hindi question with the app in English still gets English.
        assert ANSWER_LANGUAGE["en"] in system
        assert ANSWER_LANGUAGE["hi"] not in system
        assert messages.OFF_TOPIC in system


def test_agent_answers_in_hindi_when_the_app_is_hindi(client, fake_llm):
    system, _ = ask_agent(client, fake_llm, {"X-App-Language": "hi"})
    assert ANSWER_LANGUAGE["hi"] in system
    assert "Devanagari" in system
    assert messages.OFF_TOPIC_HI in system  # the exact off-topic reply is Hindi too
    assert "₹1,20,000" in system  # ₹ and Indian grouping in every language


def test_refusal_reply_follows_the_app_language(client, fake_llm):
    _, events = ask_agent(
        client, fake_llm, {"X-App-Language": "hi"}, turns=[[TurnDone(stop_reason="refusal")]]
    )
    assert ("token", {"text": messages.OFF_TOPIC_HI}) in events


# --- X-Voice-Gender: Hindi verbs match the voice that reads the answer -----------


@pytest.mark.parametrize(
    ("header", "expected"),
    [
        (None, "female"),  # the app's default voice; old apps send no header
        ("", "female"),
        ("female", "female"),
        ("male", "male"),
        ("MALE", "male"),
        (" male ", "male"),
        ("robot", "female"),
    ],
)
def test_parse_voice_gender(header, expected):
    assert parse_voice_gender(header) == expected


# Masculine and feminine first-person verb endings ("I can", "I am ...ing").
MASCULINE_SELF = ("सकता हूँ", "रहा हूँ", "रहा था", "गया हूँ")
FEMININE_SELF = ("सकती हूँ", "रही हूँ", "रही थी", "गई हूँ")


def hindi_rule(system: str) -> str:
    """The Hindi language rule line of the agent's system prompt."""
    return next(line for line in system.splitlines() if ANSWER_LANGUAGE["hi"] in line)


def test_hindi_agent_uses_feminine_forms_by_default(client, fake_llm):
    for headers in ({"X-App-Language": "hi"}, {"X-App-Language": "hi", "X-Voice-Gender": "female"},
                    {"X-App-Language": "hi", "X-Voice-Gender": "other"}):
        system, _ = ask_agent(client, fake_llm, headers)
        assert HINDI_VOICE["female"] in system
        assert HINDI_VOICE["male"] not in system
        assert "बता सकती हूँ" in system
        assert "आप" in hindi_rule(system)  # the user is addressed respectfully


def test_hindi_agent_uses_masculine_forms_for_a_male_voice(client, fake_llm):
    system, _ = ask_agent(client, fake_llm, {"X-App-Language": "hi", "X-Voice-Gender": "male"})
    assert HINDI_VOICE["male"] in system
    assert HINDI_VOICE["female"] not in system
    assert "बता सकता हूँ" in system


def test_english_answers_ignore_the_voice_gender(client, fake_llm):
    female, _ = ask_agent(client, fake_llm, {"X-Voice-Gender": "female"})
    male, _ = ask_agent(client, fake_llm, {"X-Voice-Gender": "male"})
    assert female == male
    assert all(rule not in female for rule in HINDI_VOICE.values())


def test_fixed_hindi_texts_fit_a_female_voice():
    # Spoken by the assistant as itself, so no masculine first-person form
    # (neutral wording fits both voices).
    for text in (messages.OFF_TOPIC_HI, OFF_TOPIC["hi"]):
        assert not any(form in text for form in MASCULINE_SELF)
        assert not any(form in text for form in FEMININE_SELF)


def test_female_prompt_has_no_masculine_example():
    # The female rule may NAME the forms to avoid, but every example it
    # gives the model ("मैं ...") must be feminine.
    examples = [part for part in HINDI_VOICE["female"].split('"') if part.startswith("मैं")]
    assert examples
    assert not any(form in example for example in examples for form in MASCULINE_SELF)
