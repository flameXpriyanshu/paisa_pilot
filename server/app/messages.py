"""Every user-facing message the server sends, in one place.

These match the app's lib/core/strings.dart and the UX doc's microcopy table,
so the app can show `error.message` without rewording it.
"""

AMOUNT = "Enter an amount between ₹1 and ₹10,00,000"
MERCHANT = "Add where you spent this"
DATE = "Pick a date that isn't in the future"
CATEGORY = "Pick a category"
PAYMENT_MODE = "Pick how you paid"
NOTE = "Keep the note under 200 characters"
CHAT_MESSAGE = "Keep your question under 500 characters"
MONTH = "Use a month like 2026-12"

DUPLICATE = "Looks like you already added this. Add again?"
NOT_FOUND = "That expense doesn't exist."
DAILY_LIMIT = "You've used today's 30 questions. Try again tomorrow."
SESSION_EXPIRED = "Please sign in again."
SERVER_ERROR = "Something went wrong on our side. Please try again."
AGENT_ERROR = "I couldn't answer that right now."
OFF_TOPIC = "I can only help with your expenses."
# The same reply when the app is set to Hindi (X-App-Language: hi). Worded
# without a first-person verb ("सकता/सकती हूँ" changes with the speaker's
# gender), so it fits both the female and the male voice.
OFF_TOPIC_HI = "इसमें मदद नहीं हो पाएगी। मुझसे सिर्फ़ अपने खर्चों के बारे में पूछिए।"

# Status lines the Ask screen shows while the agent works.
SUMMARY_STATUS = "Checking your expenses…"
SEARCH_STATUS = "Searching your expenses…"

# Hindi for every message above, used when the app is set to Hindi
# (X-App-Language: hi). Same wording as the app's strings.dart. None of them
# has a first-person verb, so they fit both the female and the male voice.
HINDI = {
    AMOUNT: "₹1 से ₹10,00,000 के बीच रकम डालें",
    MERCHANT: "बताएँ कि यह खर्च कहाँ किया",
    DATE: "आज या उससे पहले की तारीख चुनें",
    CATEGORY: "एक श्रेणी चुनें",
    PAYMENT_MODE: "चुनें कि भुगतान कैसे किया",
    NOTE: "नोट 200 अक्षरों से छोटा रखें",
    CHAT_MESSAGE: "सवाल 500 अक्षरों से छोटा रखें",
    MONTH: "महीना 2026-12 जैसा लिखें",
    DUPLICATE: "लगता है यह पहले ही जोड़ा जा चुका है। फिर से जोड़ें?",
    NOT_FOUND: "यह खर्च मौजूद नहीं है।",
    DAILY_LIMIT: "आज के 30 सवाल पूरे हो गए। कल फिर पूछें।",
    SESSION_EXPIRED: "कृपया फिर से साइन इन करें।",
    SERVER_ERROR: "हमारी तरफ़ से कुछ गड़बड़ हुई। कृपया फिर कोशिश करें।",
    AGENT_ERROR: "अभी इसका जवाब नहीं मिल पाया। कृपया फिर कोशिश करें।",
    OFF_TOPIC: OFF_TOPIC_HI,
    SUMMARY_STATUS: "आपके खर्चे देखे जा रहे हैं…",
    SEARCH_STATUS: "आपके खर्चों में खोजा जा रहा है…",
    "Please check your input.": "कृपया जो भरा है उसे जाँच लें।",
    "Request failed.": "कुछ गड़बड़ हुई। कृपया फिर कोशिश करें।",
}

HINDI_MONTHS = [
    "जनवरी", "फ़रवरी", "मार्च", "अप्रैल", "मई", "जून",
    "जुलाई", "अगस्त", "सितंबर", "अक्टूबर", "नवंबर", "दिसंबर",
]


def localize(text: str, language: str) -> str:
    """`text` in the app's language. Unknown text stays as it is."""
    if language == "hi":
        return HINDI.get(text, text)
    return text


def compare_status(month_a: int, month_b: int, language: str) -> str:
    """"Comparing November and December…" for months numbered 1-12."""
    if language == "hi":
        return f"{HINDI_MONTHS[month_a - 1]} और {HINDI_MONTHS[month_b - 1]} की तुलना हो रही है…"
    names = ["January", "February", "March", "April", "May", "June", "July",
             "August", "September", "October", "November", "December"]
    return f"Comparing {names[month_a - 1]} and {names[month_b - 1]}…"


# When Pydantic itself rejects a field (missing, wrong type), show the
# field's own message instead of Pydantic's technical wording.
FIELD_MESSAGES = {
    "amount": AMOUNT,
    "merchant": MERCHANT,
    "spent_at": DATE,
    "category": CATEGORY,
    "payment_mode": PAYMENT_MODE,
    "note": NOTE,
    "message": CHAT_MESSAGE,
    "month": MONTH,
}
