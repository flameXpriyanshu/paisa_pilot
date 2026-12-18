# PaisaPilot API contract

The Flutter app and the FastAPI server both follow this file. If you change an
endpoint, change it here first.

Base URL: `http://127.0.0.1:8000` in development (phone or emulator, with
`adb reverse tcp:8000 tcp:8000`), the Cloud Run URL in production.

## Conventions

- **Auth:** every endpoint except `GET /health` needs
  `Authorization: Bearer <Firebase ID token>`. The server reads the user id
  (`uid`) from the verified token, never from the request body.
- **Money:** rupees, as a JSON number with at most 2 decimal places
  (`"amount": 450.5` is ₹450.50, `"amount": 350` is ₹350). The database stores
  it as an exact decimal (`NUMERIC(10,2)`) and the server does all money maths
  with Python `Decimal`, so totals never pick up floating-point errors. The app
  only displays amounts. Its one sum, the day total in the transaction list's
  headers, is rounded to 2 decimal places.
- **Dates:** `YYYY-MM-DD` strings. Timestamps are ISO 8601 with a timezone.
- **"Today"** is computed in India time (`Asia/Kolkata`), not UTC.
- **Language:** the app sends `X-App-Language: en` or `X-App-Language: hi`
  (the user's choice in Settings; `en` when missing or unknown). The AI
  writes `/extract` notes and `/agent/chat` answers in that language
  (Hindi in Devanagari). Merchant names always stay in English letters.
  Everything else the server writes for the user follows it too: every
  `error.message` (validation, duplicate, not found, daily limit, sign in
  again, server error), the Ask `status` lines ("आपके खर्चे देखे जा रहे
  हैं…", "नवंबर और दिसंबर की तुलना हो रही है…") and Ask `error` events.
  The Hindi texts live next to the English ones in `server/app/messages.py`
  (`HINDI`, `localize`) and match the app's `strings.dart`. `error.code`
  and `field` never change with the language.
- **Assistant voice:** the app sends `X-Voice-Gender: female` or
  `X-Voice-Gender: male` (Settings; `female` when missing or unknown). Hindi
  verbs change with the speaker's gender, so when the AI speaks as itself in
  Hindi it uses the matching forms ("मैं बता सकती हूँ" for female, "मैं बता
  सकता हूँ" for male), matching the voice that reads the answer aloud.
- **Categories (8):** `Food`, `Groceries`, `Transport`, `Shopping`, `Bills`,
  `Entertainment`, `Health`, `Other`.
- **Payment modes (4):** `UPI`, `Card`, `Cash`, `Other`.
- **Sources (3):** `text`, `receipt`, `manual`.

### Errors

Every non-2xx response (except the SSE stream, see below) has this body:

```json
{ "error": { "code": "validation_error", "message": "Enter an amount between ₹1 and ₹10,00,000", "field": "amount" } }
```

| HTTP | `code` | When |
|---|---|---|
| 401 | `unauthorized` | Missing, invalid or expired Firebase token |
| 404 | `not_found` | Expense does not exist or belongs to another user |
| 409 | `duplicate` | Same amount and merchant created in the last 2 minutes |
| 422 | `validation_error` | A field breaks a rule below; `message` is the user-facing text, `field` names it |
| 429 | `daily_limit` | 31st agent question today |
| 500 | `server_error` | Anything unexpected |

### Validation rules (checked in the app and again on the server)

| Field | Rule | Message |
|---|---|---|
| `amount` | number, ₹1 to ₹10,00,000, at most 2 decimal places | Enter an amount between ₹1 and ₹10,00,000 |
| `merchant` | 1-60 characters after trimming | Add where you spent this |
| `spent_at` | required date, not after today (India time) | Pick a date that isn't in the future |
| `category` | one of the 8 categories | Pick a category |
| `payment_mode` | one of the 4 modes | Pick how you paid |
| `note` | optional, at most 200 characters | Keep the note under 200 characters |
| chat `message` | 1-500 characters after trimming | Keep your question under 500 characters |

## Expense object

```json
{
  "id": "7d3c2a7e-0b8e-4f3a-9a52-2f1d8f0c9b11",
  "amount": 450,
  "merchant": "Swiggy",
  "category": "Food",
  "payment_mode": "UPI",
  "spent_at": "2026-12-15",
  "note": null,
  "source": "text",
  "ai_confidence": 0.92,
  "created_at": "2026-12-15T13:05:11.120Z",
  "updated_at": "2026-12-15T13:05:11.120Z"
}
```

`ai_confidence` is the lowest per-field confidence the AI gave when it filled the
form, or `null` for manual entries.

## Endpoints

### `GET /health`

No auth. `200 {"status": "ok"}`.

### `GET /expenses`

Query parameters, all optional:

| Name | Default | Meaning |
|---|---|---|
| `limit` | 30 | 1-100 |
| `offset` | 0 | rows to skip |
| `q` | | case-insensitive match on merchant or note |
| `category` | | one of the 8 categories |
| `start`, `end` | | inclusive `spent_at` range |

Sorted by `spent_at` descending, then `created_at` descending.

`200`:

```json
{ "items": [Expense, ...], "limit": 30, "offset": 0, "has_more": true }
```

### `POST /expenses`

Query: `allow_duplicate=false` (default). Body:

```json
{
  "amount": 450,
  "merchant": "Swiggy",
  "category": "Food",
  "payment_mode": "UPI",
  "spent_at": "2026-12-15",
  "note": null,
  "source": "text",
  "ai_confidence": 0.92
}
```

`note`, `source` (default `manual`) and `ai_confidence` (0-1 or null) are optional.

- `201` with the created Expense.
- `409 duplicate` when the same user created an expense with the same
  `amount` and the same merchant (case-insensitive) in the last 2 minutes
  and `allow_duplicate` is false. The app then asks "Looks like you already
  added this. Add again?" and resends with `allow_duplicate=true`.

### `PATCH /expenses/{id}`

Body: any subset of `amount`, `merchant`, `category`, `payment_mode`,
`spent_at`, `note`. `200` with the updated Expense, `404` if not yours.

### `DELETE /expenses/{id}`

`204`, `404` if not yours.

### `GET /summary?month=2026-12`

`month` defaults to the current month in India time.

```json
{
  "month": "2026-12",
  "total": 12400,
  "last_month_total": 14700,
  "expense_count": 23,
  "top_categories": [
    { "category": "Food", "total": 4750 },
    { "category": "Transport", "total": 2600.5 },
    { "category": "Shopping", "total": 1900 }
  ]
}
```

`top_categories` has at most 3 rows, largest first.

The same response also carries the details the Home charts need (added
2026-12-18; older apps simply ignore these fields):

```json
{
  "categories": [
    { "category": "Food", "total": 4750 },
    { "category": "Transport", "total": 2600.5 }
  ],
  "daily": [
    { "date": "2026-12-01", "total": 0 },
    { "date": "2026-12-02", "total": 450.5 }
  ],
  "daily_average": 413.35,
  "highest_day": { "date": "2026-12-15", "total": 2600.5 }
}
```

- `categories`: every category with spending this month, largest first (the
  donut chart). `top_categories` is its first 3 rows.
- `daily`: one row per day from the 1st up to today (India time) for the
  current month, or every day of the month for a past month; days without
  expenses have `total: 0`. Empty for a future month.
- `daily_average`: `total` divided by the number of rows in `daily`, rounded
  to 2 decimals; `0` when `daily` is empty.
- `highest_day`: the day with the largest total, or `null` when nothing was
  spent.

### `POST /extract`

Body: `{"text": "250 auto rickshaw", "source": "text"}`. `source` is `text`
(typed sentence) or `receipt` (text ML Kit read from a photo). `text` is 1-4000
characters.

The server masks card and account numbers before the text goes to the LLM: runs
of 9 or more digits, and card numbers written in groups of 4 (`4111 1111 1111
1111`). Shorter runs are kept because a receipt total like `150000.00` must
survive (the largest valid amount, ₹10,00,000, has 7 digits). It then asks for the fields with structured output, retries once
if the output is invalid, and gives up after 10 seconds in total.

`200`:

```json
{
  "extracted": true,
  "amount": 250,
  "merchant": "Auto rickshaw",
  "spent_at": "2026-12-17",
  "category": "Transport",
  "payment_mode": "Cash",
  "note": null,
  "confidence": { "amount": 0.95, "merchant": 0.8, "spent_at": 0.6, "category": 0.95, "payment_mode": 0.4 }
}
```

`note` (added 2026-12-18) is a short description of WHAT was bought, at most
200 characters, in the `X-App-Language` language: "200 rupees on dal and
tel" gives `"note": "Dal and oil"` (or `"दाल और तेल"` in Hindi) with
`category: "Groceries"`. The category is worked out from the items when no
merchant says it. `merchant` is `null` when the text names no shop (the app
then asks for it); the AI never invents one. `note` is `null` when the text
only names the merchant (e.g. "250 auto rickshaw").

Any field can be `null` when the AI found nothing usable. When the LLM fails
twice or times out, the server still answers `200` with `"extracted": false`,
every field `null` and every confidence `0`, so the app opens Confirm with
empty fields.

### `POST /command`

Added 2026-12-18 for the voice button on Home. The AI works out what a
spoken or typed command wants the app to do. It only classifies: it never
writes data or text the user sees. The app does the action and speaks its own
confirmation from `Strings`.

Body: `{"text": "खाने के लेन-देन दिखाओ"}`. `text` is 1-300 characters, in
English, Hindi (Devanagari) or Hinglish. Speech-to-text in Hindi often writes
English words in Devanagari (`ट्रांजैक्शन`, `सेटिंग्स`, `डार्क मोड`), so
those count too. Long digit runs are masked as in `/extract`.

`200`:

```json
{
  "action": "show_transactions",
  "category": "Food",
  "search": null,
  "theme": null,
  "language": null,
  "budget": null
}
```

| `action` | When | Fields used |
|---|---|---|
| `add_expense` | The text describes a spend with an amount ("200 rupees on dal and tel", "kal swiggy pe 450") | none (the app sends the same text to `/extract`) |
| `open_add` | Wants to add an expense but gives no amount ("add a new payment", "नया खर्च जोड़ना है") | none |
| `show_transactions` | Wants to see the list or history, optionally filtered ("show my food expenses", "swiggy wale transaction dikhao") | `category` (one of the 8, or null), `search` (a merchant or word, or null) |
| `ask` | A question about their spending ("how much did I spend this month?", "सबसे बड़ा खर्च कौन सा था?") | none (the app sends the same text to `/agent/chat`) |
| `open_home` | "Go home", "होम पर जाओ" | none |
| `open_settings` | "Open settings", "सेटिंग्स खोलो", "profile" | none |
| `set_theme` | "Dark mode", "लाइट मोड करो" | `theme`: `light` or `dark` |
| `set_language` | "Switch to Hindi", "अंग्रेज़ी में करो" | `language`: `en` or `hi` |
| `set_budget` | "Set my budget to 20000", "बजट 15 हज़ार रखो" | `budget`: rupees (1 to 1,00,00,000), or null to open the budget dialog |
| `unknown` | Anything else, or empty or unclear speech | none |

Fields that don't apply to the action are `null`. When the AI is off, fails
or times out (10 seconds), the server still answers `200` with
`"action": "unknown"`, and the app falls back to its own simple keyword
rules. Errors: `401` (no or bad token) and `422 validation_error` (empty or
too-long text).

### `POST /agent/chat`

Body:

```json
{
  "message": "How much did I spend on food this month?",
  "history": [
    { "role": "user", "content": "Biggest expense last week" },
    { "role": "assistant", "content": "Your biggest expense last week ..." }
  ]
}
```

`history` holds earlier turns, oldest first; the server keeps only the last 6.

Before streaming, the server can answer `422 validation_error` (bad message) or
`429 daily_limit` (30 questions per user per day, counted in India time).

Otherwise `200` with `Content-Type: text/event-stream`. Each event is
`event: <name>\ndata: <json>\n\n`:

| Event | `data` | Meaning |
|---|---|---|
| `status` | `{"text": "Checking your expenses…"}` | What the agent is doing now (show with a spinner) |
| `token` | `{"text": "You spent "}` | Next piece of the answer; append it |
| `expenses` | `{"items": [Expense, ...]}` | Up to 5 matching expenses to show under the answer |
| `done` | `{}` | Answer finished |
| `error` | `{"code": "server_error", "message": "I couldn't answer that right now."}` | Stream failed; stop |

Status texts: `Checking your expenses…` (sent first, before the LLM is called,
and again for a spending summary), `Searching your expenses…` (search),
`Comparing {monthA} and {monthB}…` (compare, e.g. `Comparing November and
December…`). If the model writes text in two separate turns, the server sends a
`"\n\n"` token between them.

The agent only reads data. It can call three tools, each a fixed query filtered
by the signed-in user's id: `get_spending_summary(start, end, group_by)`,
`search_expenses(query, category, start, end, limit)` and
`compare_periods(a_start, a_end, b_start, b_end)`. It runs at most 4 tool steps
before it must answer.
