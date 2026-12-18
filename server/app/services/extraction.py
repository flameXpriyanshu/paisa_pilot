"""AI expense extraction: "250 auto rickshaw" or receipt text -> form fields.

The text can be English, Hindi (Devanagari) or Hinglish, typed or spoken:
"डेढ़ सौ की चाय" gives ₹150, Food, note "Tea" (or "चाय" in a Hindi app).

Steps:
1. Mask long digit runs (card, account, phone, UPI reference numbers) so they
   never leave our server.
2. Ask the LLM for the fields as structured output (a fixed JSON schema).
3. Check every value ourselves: amount (rounded to 2 decimals, then range
   checked), real date not in the future, known category and payment mode,
   no placeholder merchant, note masked and at most 200 characters.
   Anything wrong becomes null with confidence 0, so the Confirm screen
   shows it empty and amber.
4. Invalid output gets one retry. The whole thing stops after 10 seconds;
   then the app gets empty fields and the user simply types.
"""

import logging
import math
import re
import time
from datetime import date
from decimal import Decimal

from app.language import Language
from app.llm.client import LLMClient, LLMError, LLMNotConfigured, LLMTimeout
from app.money import to_rupees
from app.schemas.expense import CATEGORY_VALUES, MAX_AMOUNT, MIN_AMOUNT, PAYMENT_MODE_VALUES
from app.schemas.extract import ExtractResponse, FieldConfidence, LLMExtraction
from app.timeutil import today

logger = logging.getLogger(__name__)

TOTAL_DEADLINE_SECONDS = 10.0
MIN_RETRY_SECONDS = 1.5  # not worth a second attempt with less time left

# 9+ digits in a row: account numbers (9-18), phone numbers (10), UPI refs (12).
# A real amount here is at most 7 digits (₹10,00,000), so it is never masked.
LONG_DIGIT_RUN = re.compile(r"\d{9,}")
# Card numbers printed in groups: 4111 1111 1111 1111 or 4111-1111-1111-1111.
CARD_GROUPS = re.compile(r"\b\d{4}(?:[ -]\d{4}){2,3}\b")
MASK = "[number]"

NOTE_MAX_CHARS = 200  # the same limit as an expense's note (docs/API.md)

# Placeholders a model may write instead of admitting the text names no shop.
# The contract says merchant is null then, so the app asks the user instead
# of saving a made-up "Local shop".
PLACEHOLDER_MERCHANTS = {
    "local shop", "local store", "shop", "store", "kirana store", "grocery store",
    "unknown", "merchant", "vendor", "n/a", "na", "none",
}

# The app's language (X-App-Language) only decides the language of the note.
# Merchant names stay in English letters so search and duplicates still work.
NOTE_LANGUAGE = {
    "en": ("English", '"Dal and oil"'),
    "hi": ("Hindi in Devanagari script", '"दाल और तेल"'),
}

# Users type or SAY (voice input) English, Hindi or Hinglish, so the prompt
# spells out Hindi number words: "ढाई सौ" (two and a half hundred) is 250,
# which a model can get wrong when it has no examples.
SYSTEM_PROMPT = """You read one expense from text that an Indian user typed or \
spoke (voice input), or that OCR read from a receipt, and fill in a form. \
Today is {today} ({weekday}).

The text can be English, Hindi in Devanagari, or Hinglish (Hindi in English \
letters), for example "आज ऑटो में 250 रुपये दिए", "kal swiggy pe 450 ka khana \
UPI se" or "डेढ़ सौ की चाय". Read Hindi numbers: सौ/sau = 100, \
हज़ार/hazaar = 1000, लाख/lakh = 100000; डेढ़/dedh = 1.5 times, ढाई/dhai = 2.5 \
times, सवा/sava = 1.25 times, साढ़े/saadhe = plus a half, पौने/paune = minus a \
quarter. So "ढाई सौ" = 250, "डेढ़ हज़ार" = 1500, "साढ़े तीन सौ" = 350, \
"पौने दो सौ" = 175, "दो हज़ार पाँच सौ" = 2500. Devanagari digits are numbers \
too (२५० = 250). रुपये, rupaye, rupees, rs and ₹ all mean rupees.

Fields:
- amount_rupees: the amount actually paid, in rupees (a number, no symbols). \
On a receipt with several amounts (item prices, subtotal, taxes, discount, \
total), use the FINAL total paid (Grand Total, Net Amount, Amount Paid). \
"1.2k" means 1200. Ignore anything shown as [number]; those are masked \
card or account numbers.
- merchant: the shop, brand, app or service that was paid, as a person would \
say it, for example "Swiggy", "Auto rickshaw", "DMart", "BESCOM". Always in \
English letters, even when the text is Hindi: transliterate ("ऑटो" -> "Auto", \
"स्विगी" -> "Swiggy"). At most 60 characters. Use null when the text names no \
shop, app or service (for example "200 rupees on dal and tel" or "biscuit liya \
30 ka"); the app will ask the user. Never invent one such as "Local shop".
- spent_at: the date as YYYY-MM-DD. Resolve words like "yesterday" or "last \
Friday" against today. In Hindi: आज/aaj = today, कल/kal = yesterday (kal can \
also mean tomorrow, but money already spent is in the past), परसों/parson = \
2 days ago. If no date is given, use today. Never a future date.
- category: one of Food (restaurants, cafes, food delivery, meals, snacks, \
tea), Groceries (supermarkets, kirana, vegetables, fruit, milk, dal, atta, \
rice, oil, biscuits, household supplies), Transport (auto, cab, metro, bus, \
train, fuel, parking, tolls), Shopping (clothes, electronics, online \
shopping), Bills (electricity, water, phone, internet, rent, gas, DTH, \
insurance), Entertainment (movies, streaming, events, games), Health \
(medicines, pharmacy, doctor, lab tests, gym), Other. When no merchant tells \
you the category, work it out from the items: "dal and tel" -> Groceries, \
"dawai" (medicine) -> Health, "petrol" -> Transport.
- payment_mode: one of UPI (GPay, PhonePe, Paytm, BHIM, any UPI), Card \
(credit or debit card, Visa, Mastercard, RuPay), Cash, Other. If it isn't \
stated, give your best guess with low confidence.
- note: a short description of WHAT was bought, written in {note_language}. \
Use the items the text names, translated if needed: "200 rupees on dal and \
tel" -> {note_example}. On a receipt, name the main items in a few words. At \
most 200 characters. Use null when the text names only the merchant or \
service and no items (for example "250 auto rickshaw" or "Swiggy 450 upi").
- confidence: for each field except the note, how sure you are from 0 to 1. \
Use below 0.7 when the user should double-check it (a guess, a blurry \
receipt, several possible totals).

Apart from the merchant and note rules above, use null only when there is \
nothing at all to go on for that field."""

USER_PROMPT = """Source: {source}

<text>
{text}
</text>"""


def mask_sensitive_numbers(text: str) -> str:
    """Replace card numbers and long digit runs with [number]."""
    text = CARD_GROUPS.sub(MASK, text)
    return LONG_DIGIT_RUN.sub(MASK, text)


def empty_result() -> ExtractResponse:
    """What the app gets when the AI couldn't help: every field empty."""
    return ExtractResponse(extracted=False)


def _clamp(value: float) -> float:
    return max(0.0, min(1.0, float(value)))


def _amount(value: float | None) -> Decimal | None:
    """The LLM's rupee number as exact 2-decimal rupees, or None if unusable.

    We round to 2 decimals first and range-check after, so we judge the
    amount the user will actually see and save: 99.999 becomes ₹100.00
    (kept), 0.994 becomes ₹0.99 (dropped, below ₹1). Unlike POST /expenses,
    which rejects 450.555, rounding is fine here: the user reviews the
    amount on the Confirm screen before anything is saved.
    """
    if value is None or not math.isfinite(value):
        return None
    amount = Decimal(str(value))  # str(): the digits the model wrote, not float noise
    if abs(amount) > MAX_AMOUNT + 1:
        return None  # can't round into range; also keeps 1e30 away from quantize()
    amount = to_rupees(amount)
    return amount if MIN_AMOUNT <= amount <= MAX_AMOUNT else None


def _merchant(value: str | None) -> str | None:
    """Trimmed merchant (max 60 chars), or None if empty or a placeholder."""
    merchant = (value or "").strip()[:60]
    if merchant.casefold() in PLACEHOLDER_MERCHANTS:
        return None
    return merchant or None


def _note(value: str | None) -> str | None:
    """The note on one line, masked, and cut to the 200-character limit.

    The model only ever saw masked text, but the note is built from the
    user's own words and gets saved, so it is masked again in case a long
    number slipped through (defence in depth). Cutting to 200 characters
    keeps it saveable: POST /expenses rejects longer notes.
    """
    note = " ".join((value or "").split())  # receipts can bring newlines
    note = mask_sensitive_numbers(note)[:NOTE_MAX_CHARS].strip()
    return note or None


def to_response(raw: LLMExtraction, today_date: date) -> ExtractResponse:
    """Turn the LLM's answer into the API response, checking every field."""
    conf = raw.confidence

    amount = _amount(raw.amount_rupees)
    merchant = _merchant(raw.merchant)

    spent_at = None
    if raw.spent_at:
        try:
            parsed = date.fromisoformat(raw.spent_at.strip())
        except ValueError:
            parsed = None
        if parsed is not None and parsed <= today_date:
            spent_at = parsed

    category = raw.category.value if raw.category else None
    if category not in CATEGORY_VALUES:
        category = None
    payment_mode = raw.payment_mode.value if raw.payment_mode else None
    if payment_mode not in PAYMENT_MODE_VALUES:
        payment_mode = None

    return ExtractResponse(
        extracted=True,
        amount=amount,
        merchant=merchant,
        spent_at=spent_at,
        category=category,
        payment_mode=payment_mode,
        note=_note(raw.note),
        confidence=FieldConfidence(
            amount=_clamp(conf.amount) if amount is not None else 0.0,
            merchant=_clamp(conf.merchant) if merchant is not None else 0.0,
            spent_at=_clamp(conf.spent_at) if spent_at is not None else 0.0,
            category=_clamp(conf.category) if category is not None else 0.0,
            payment_mode=_clamp(conf.payment_mode) if payment_mode is not None else 0.0,
        ),
    )


def build_system_prompt(today_date: date, language: Language) -> str:
    """The system prompt for one request: today's date and the note language."""
    note_language, note_example = NOTE_LANGUAGE[language]
    return SYSTEM_PROMPT.format(
        today=today_date.isoformat(),
        weekday=today_date.strftime("%A"),
        note_language=note_language,
        note_example=note_example,
    )


def extract_expense(
    llm: LLMClient, text: str, source: str, language: Language = "en"
) -> ExtractResponse:
    """Run the whole extraction with one retry and a 10-second overall limit.

    `language` is the app's language: it only changes the note's language.
    """
    today_date = today()
    system = build_system_prompt(today_date, language)
    prompt = USER_PROMPT.format(
        source="a sentence the user typed" if source == "text" else "receipt text read by OCR",
        text=mask_sensitive_numbers(text),
    )

    deadline = time.monotonic() + TOTAL_DEADLINE_SECONDS
    for attempt in (1, 2):
        remaining = deadline - time.monotonic()
        if attempt == 2 and remaining < MIN_RETRY_SECONDS:
            break
        try:
            raw = llm.parse(system=system, prompt=prompt, output_model=LLMExtraction, timeout=remaining)
            return to_response(raw, today_date)
        except LLMTimeout:
            logger.warning("Extraction timed out on attempt %d", attempt)
            break  # the 10 seconds are used up
        except LLMNotConfigured as exc:
            logger.warning("Extraction skipped: %s", exc)
            break  # a retry can't conjure up a key
        except LLMError as exc:
            logger.warning("Extraction attempt %d failed: %s", attempt, exc)
        except Exception:
            # Anything unexpected: still answer with empty fields so the
            # user can type them, instead of failing the request.
            logger.exception("Extraction attempt %d crashed", attempt)
    return empty_result()
