"""Live accuracy check against the real LLM (costs well under a rupee).

Skipped unless LLM_API_KEY is set. Run it with:

    pytest -m live -s

It runs the samples in tests/data/extract_samples.json (English, Hindi and
Hinglish; typed text and receipts) through the real extraction pipeline and
prints field accuracy. That percentage is the [X]% for the resume line, so
quote the number this test prints.

A sample's "expected" lists only fields we are sure of. "note_has" holds
words the note must contain (case-insensitive), because the exact wording
of free text varies ("Dal and oil" vs "Dal and cooking oil"). A sample's
optional "language" is the app language sent as X-App-Language (default en).
"""

import json
from datetime import timedelta
from decimal import Decimal
from pathlib import Path

import pytest

from app.config import get_settings
from app.llm.client import LLMClient
from app.services.extraction import extract_expense
from app.timeutil import today

# parse_float=Decimal: an expected 125.28 is read as exact Decimal("125.28"),
# so it compares equal to the Decimal amount the extraction returns.
SAMPLES = json.loads(
    (Path(__file__).parent / "data" / "extract_samples.json").read_text("utf-8"),
    parse_float=Decimal,
)

pytestmark = [
    pytest.mark.live,
    pytest.mark.skipif(not get_settings().llm_api_key, reason="LLM_API_KEY is not set"),
]


def test_extraction_accuracy_on_samples():
    settings = get_settings()
    llm = LLMClient(api_key=settings.llm_api_key, model=settings.llm_model)

    checked = correct = 0
    for sample in SAMPLES:
        result = extract_expense(
            llm, sample["text"], sample["source"], sample.get("language", "en")
        )
        expected = sample["expected"]
        note = (result.note or "").casefold()
        got = {
            "amount": result.amount,
            "merchant": result.merchant,
            "category": result.category,
            "payment_mode": result.payment_mode,
            "days_ago": (today() - result.spent_at).days if result.spent_at else None,
            "note": result.note,
            # The expected words that really are in the note: equal to the
            # expected list only when every word is there.
            "note_has": [w for w in expected.get("note_has", []) if w.casefold() in note],
        }
        misses = []
        for field, want in expected.items():
            checked += 1
            if got[field] == want:
                correct += 1
            else:
                misses.append(f"{field}: wanted {want!r}, got {got[field]!r}")
        print(f"{sample['id']:<32} {'ok' if not misses else '; '.join(misses)}")

    accuracy = correct / checked
    print(f"\nField accuracy: {correct}/{checked} = {accuracy:.0%}")
    assert accuracy >= 0.8


def test_yesterday_resolves_against_today():
    settings = get_settings()
    llm = LLMClient(api_key=settings.llm_api_key, model=settings.llm_model)
    result = extract_expense(llm, "chai 30 yesterday", "text")
    assert result.spent_at == today() - timedelta(days=1)
