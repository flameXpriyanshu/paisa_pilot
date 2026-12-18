# How PaisaPilot works

This is the one document that explains the whole project: what every part
is, where it lives, how each flow works from tap to database and back, and
how it was built. Read it top to bottom once, then use the table of contents
to jump back to a section when you need it.

Other docs this page links to instead of repeating:

- [`docs/API.md`](API.md): the exact app ↔ server contract (every field).
- [`docs/guide/00-START-HERE.md`](guide/00-START-HERE.md): the click-by-click
  setup guide (steps 1–12).
- [`docs/SETUP.md`](SETUP.md): the short setup checklist.
- [`docs/BRANDING.md`](BRANDING.md): app name, icon, splash, licences.
- [`docs/LEARNINGS.md`](LEARNINGS.md): your own interview notes, day by day.
- [`server/README.md`](../server/README.md) and
  [`server/deploy.md`](../server/deploy.md): the server, and Cloud Run.

## Contents

1. [What PaisaPilot is](#1-what-paisapilot-is)
2. [The big picture](#2-the-big-picture)
3. [Where to find things](#3-where-to-find-things)
4. [The flows, step by step](#4-the-flows-step-by-step)
   - [4.1 App start and sign-in](#41-app-start-and-sign-in)
   - [4.2 Adding an expense](#42-adding-an-expense)
   - [4.3 Editing and deleting](#43-editing-and-deleting)
   - [4.4 Home](#44-home)
   - [4.5 Transactions](#45-transactions)
   - [4.6 Ask PaisaPilot (the AI agent)](#46-ask-paisapilot-the-ai-agent)
   - [4.7 Voice: speaking, reading aloud, and voice commands](#47-voice-speaking-reading-aloud-and-voice-commands)
   - [4.8 Language and voice gender](#48-language-and-voice-gender)
   - [4.9 Settings](#49-settings)
   - [4.10 Without internet, or when the server fails](#410-without-internet-or-when-the-server-fails)
5. [The server in detail](#5-the-server-in-detail)
6. [The database](#6-the-database)
7. [Security and privacy](#7-security-and-privacy)
8. [How it was built (the process)](#8-how-it-was-built-the-process)
9. [Run, test, deploy cheat-sheet](#9-run-test-deploy-cheat-sheet)
10. [Testing](#10-testing)
11. [Costs and limits](#11-costs-and-limits)
12. [Glossary](#12-glossary)
13. [How to explain it in an interview](#13-how-to-explain-it-in-an-interview)

---

## 1. What PaisaPilot is

PaisaPilot is an Android app that tracks your spending with the help of AI.
You tell it about an expense the way you'd tell a friend ("200 rupees on dal
and tel", typed or spoken, in English, Hindi or Hinglish) or you snap a
photo of the receipt. The AI fills in the form, you check it and save. Then
you can ask questions about your money ("How much did I spend on food this
month?") and get an answer, word by word, from your own data. It is a
portfolio project built to show real-world skills: a Flutter app, its own
Python backend, a PostgreSQL database, structured AI output and an AI agent
that uses tools.

What it can do:

- **Add an expense by typing a sentence.** The AI reads "250 auto rickshaw"
  and fills amount, shop, date, category and payment mode.
- **Add by speaking.** Tap the mic, say the sentence (Hindi by default), and
  it goes to the AI the same way.
- **Add from a receipt photo.** The phone reads the text on the photo
  itself (Google ML Kit). Only the text goes to the server.
- **Add manually** with an empty form.
- **One Confirm screen for all of them.** Fields the AI filled say "Filled by
  AI"; fields it was unsure about say "Check this" in amber. If no shop was
  named, it asks "Where did you buy it?". The app and the server both check
  every field.
- **Edit and delete.** Tap any expense to edit it; delete it from the edit
  screen (with a confirm dialog) or swipe it away in Transactions (with
  Undo).
- **Home insights.** This month's total compared with last month, a budget
  ring, a daily bar chart, a category donut chart, insight tiles (daily
  average, biggest day, number of expenses) and recent expenses.
- **Transactions.** Every expense grouped by day, with search, a category
  filter and paging (30 at a time).
- **Ask PaisaPilot.** An AI agent answers questions about your spending,
  streaming the answer as it is written, with matching expenses shown
  underneath. It can only read, never change, your data. 30 questions a day.
- **English or Hindi app.** Every word on screen switches instantly, and the
  AI writes its notes and answers in the same language.
- **Hindi voice.** Speech-to-text and read-aloud, Hindi by default, with
  Hindi grammar that matches the assistant's voice (female or male).
- **Voice commands from Home.** "खाने के लेन-देन दिखाओ" opens Transactions
  filtered to Food; "dark mode" switches the theme; "बजट 15 हज़ार रखो" sets
  the budget.
- **Light or dark theme.**
- **Settings:** language, theme, monthly budget, voice options, privacy
  notes, app version and licences, sign out.

---

## 2. The big picture

```mermaid
flowchart LR
    subgraph Phone["Android phone"]
        App["Flutter app<br/>Cubits, go_router, Dio"]
        OCR["ML Kit text recognition<br/>runs on the phone"]
        Voice["Speech-to-text and<br/>text-to-speech on the phone"]
    end
    Firebase["Firebase Auth<br/>sign-in, ID token"]
    subgraph GCP["Google Cloud, Mumbai"]
        API["FastAPI server<br/>on Cloud Run"]
        SM["Secret Manager<br/>database URL, Claude key"]
    end
    DB[("Supabase Postgres<br/>Mumbai")]
    LLM["Claude API<br/>claude-haiku-5-5"]

    App -- "1. sign in" --> Firebase
    Firebase -- "ID token" --> App
    App -- "2. HTTPS request + Bearer ID token" --> API
    API -- "SQL, only this user's rows" --> DB
    API -- "masked text, prompts" --> LLM
    SM -. "secrets at start-up" .-> API
    OCR --- App
    Voice --- App
```

How a request travels: the app signs in with Firebase and gets an **ID
token** (a signed, short-lived proof of who you are). Every request to the
server carries that token. The server checks the token's signature, takes
your user id from it, and only then reads or writes the database or calls
the AI.

Why each piece exists:

| Piece | What it does | Why this one |
|---|---|---|
| **Flutter app** (Android phone) | Every screen, voice, OCR, local settings | One codebase, fast UI, good Android support |
| **Firebase Auth** | Email and Google sign-in; gives the app an ID token | Free, secure sign-in without writing password handling yourself |
| **FastAPI server** on **Google Cloud Run** | The API: checks tokens, validates input, runs SQL, calls the AI | Keeps every secret off the phone; Cloud Run runs a container and scales to zero when idle, so it costs almost nothing |
| **Supabase Postgres** (Mumbai) | Stores expenses and the daily question counter | Real PostgreSQL, free tier, close to users in India |
| **Claude API** (`claude-haiku-5-5`) | Reads sentences and receipts into fields; classifies voice commands; powers the Ask agent | Fast and cheap model, supports structured output, tool use and streaming |
| **Google Secret Manager** | Holds the database URL and the Claude API key | Secrets never live in the code, the image or the app |
| **ML Kit** (on the phone) | Reads the text on a receipt photo | Free, works offline, and the photo never leaves the phone |
| **Phone speech engines** | Speech-to-text (Google voice typing) and text-to-speech | Free, already on the phone, support Hindi |

The app **never** talks to Claude or the database directly. Everything goes
through your server, so the keys stay on the server.

While developing, the server runs on your laptop and the phone reaches it
through the USB cable (`adb reverse`). For real use it runs on Cloud Run.

---

## 3. Where to find things

### Top-level folders

| Path | What's in it |
|---|---|
| [`lib/`](../lib/) | The Flutter app's Dart code |
| [`test/`](../test/) | Flutter tests (unit, cubit/bloc, widget) |
| [`server/`](../server/) | The FastAPI backend, its tests, migrations, Dockerfile |
| [`docs/`](./) | All documentation (this file, API contract, guide) |
| [`assets/branding/`](../assets/branding/) | Icon and splash PNGs (generated) |
| [`tool/make_brand_assets.py`](../tool/make_brand_assets.py) | Draws the icon and splash images |
| [`flutter_launcher_icons.yaml`](../flutter_launcher_icons.yaml) | Settings for generating app icons |
| [`flutter_native_splash.yaml`](../flutter_native_splash.yaml) | Settings for the launch screen |
| [`pubspec.yaml`](../pubspec.yaml) | Flutter dependencies (packages) |
| [`analysis_options.yaml`](../analysis_options.yaml) | Lint rules for `flutter analyze` |
| `.github/workflows/ci.yml` | CI: runs analyze, Flutter tests and pytest on every push |
| `android/` | The Android project (manifest, `google-services.json` from Firebase) |
| `ios/`, `web/`, `windows/`, `macos/`, `linux/` | Generated by Flutter; not used for this Android-first app |
| [`lib/firebase_options.dart`](../lib/firebase_options.dart), `firebase.json` | Written by `flutterfire configure` |
| `build/` | Build output (the APK lands here). Never edit |

### Inside `lib/`: core vs features

The app is split in two:

- **`core/`** holds things every screen shares: networking, routing, theme,
  texts, voice, shared widgets.
- **`features/`** holds one folder per feature. Inside a feature:
  - `data/`: the **repository** (the only class that calls the server for
    this feature) and the data models (`fromJson`/`toJson`).
  - `domain/`: pure logic with no Flutter or network (only `assistant` has
    one: the keyword rules).
  - `presentation/`: the **cubit** or **bloc** plus its **state**, then
    `screens/` (full pages) and `widgets/` (small pieces of a page).

| Path | What it is |
|---|---|
| [`lib/main.dart`](../lib/main.dart) | Starts Firebase, registers dependencies, wakes the server, runs the app |
| [`lib/core/config.dart`](../lib/core/config.dart) | Build-time settings: `API_BASE_URL`, Google web client ID |
| [`lib/core/di/injection.dart`](../lib/core/di/injection.dart) | **get_it** setup: which object gets created and how |
| [`lib/core/router/`](../lib/core/router/) | **go_router**: routes, redirects, the tab shell, one-shot route requests |
| [`lib/core/network/`](../lib/core/network/) | Dio client, auth + language interceptors, SSE parser, error mapping, server warm-up |
| [`lib/core/theme/`](../lib/core/theme/) | Colours, fonts, spacing, the Material 3 theme |
| [`lib/core/responsive/responsive.dart`](../lib/core/responsive/responsive.dart) | Phone/tablet size classes and a width-capping wrapper |
| [`lib/core/strings.dart`](../lib/core/strings.dart) | **Every** text on screen, in English and Hindi |
| [`lib/core/voice/`](../lib/core/voice/) | `VoiceService` (interface), the phone implementation, text clean-up for speech |
| [`lib/core/widgets/`](../lib/core/widgets/) | Shared widgets: expense tile, mic button, speak button, cards, skeletons, snackbar |
| [`lib/core/utils/money.dart`](../lib/core/utils/money.dart), [`dates.dart`](../lib/core/utils/dates.dart) | Formatting rupees (Indian grouping) and dates |
| [`lib/core/models/`](../lib/core/models/) | The 8 categories and 4 payment modes |
| [`lib/features/auth/`](../lib/features/auth/) | Sign-in screen, splash, `AuthRepository`, `AuthCubit` |
| [`lib/features/expenses/data/`](../lib/features/expenses/data/) | `Expense` model, `ExpenseRepository`, the ML Kit receipt reader |
| [`lib/features/expenses/presentation/home/`](../lib/features/expenses/presentation/home/) | Home tab: `HomeCubit`, charts, budget, insights |
| [`lib/features/expenses/presentation/transactions/`](../lib/features/expenses/presentation/transactions/) | Transactions tab: `TransactionsCubit`, day groups, search, filters |
| [`lib/features/expenses/presentation/add/`](../lib/features/expenses/presentation/add/) | Add sheet, Confirm screen, `AddExpenseCubit`, form validator |
| [`lib/features/chat/`](../lib/features/chat/) | Ask tab: `ChatRepository` (SSE), `ChatBloc`, chat bubbles |
| [`lib/features/settings/`](../lib/features/settings/) | Settings screen, `SettingsRepository`, `ThemeCubit`, `LanguageCubit` |
| [`lib/features/assistant/`](../lib/features/assistant/) | Voice commands: `CommandRepository`, keyword rules, `VoiceCommandCubit`, the voice sheet |

### Inside `server/`

| Path | What it is |
|---|---|
| [`server/app/main.py`](../server/app/main.py) | Builds the FastAPI app, registers routers and error handlers |
| [`server/app/config.py`](../server/app/config.py) | Settings from environment variables (or `server/.env` locally) |
| [`server/app/auth.py`](../server/app/auth.py) | Verifies the Firebase ID token, returns the `uid` |
| [`server/app/db.py`](../server/app/db.py) | SQLAlchemy engine and sessions |
| [`server/app/models.py`](../server/app/models.py) | Tables as Python classes: `Expense`, `AgentUsage` |
| [`server/app/schemas/`](../server/app/schemas/) | Request/response shapes and validation rules (Pydantic) |
| [`server/app/routers/`](../server/app/routers/) | Thin HTTP endpoints, one file per feature |
| [`server/app/services/`](../server/app/services/) | The real logic: expense queries, extraction, command, agent, tools, daily limit |
| [`server/app/llm/client.py`](../server/app/llm/client.py) | The **only** file that talks to Claude |
| [`server/app/errors.py`](../server/app/errors.py) | One error format for every failure |
| [`server/app/messages.py`](../server/app/messages.py) | Every user-facing server message |
| [`server/app/money.py`](../server/app/money.py) | Exact rupee maths with `Decimal`, Indian number formatting |
| [`server/app/timeutil.py`](../server/app/timeutil.py) | "Today", months, last week, in India time |
| [`server/app/language.py`](../server/app/language.py) | Reads `X-App-Language` and `X-Voice-Gender` |
| [`server/migrations/`](../server/migrations/) | SQL to run in Supabase, in number order |
| [`server/tests/`](../server/tests/) | pytest suite (offline) plus one live AI accuracy test |
| [`server/Dockerfile`](../server/Dockerfile) | How Cloud Run builds the server image |
| `server/.gcloudignore` | Files never uploaded to Google Cloud (keeps `.env` out) |
| `server/.env.example` | The list of settings to copy into your own `server/.env` |

### Inside `docs/`

| File | Use it for |
|---|---|
| [`API.md`](API.md) | The contract. Change it **first** when an endpoint changes |
| [`HOW_IT_WORKS.md`](HOW_IT_WORKS.md) | This overview |
| [`SETUP.md`](SETUP.md) | The short checklist of things only you can do |
| [`guide/00-START-HERE.md`](guide/00-START-HERE.md) … [`12-troubleshooting.md`](guide/12-troubleshooting.md) | The beginner guide, click by click |
| [`BRANDING.md`](BRANDING.md) | Icon, splash, fonts, licences |
| [`LEARNINGS.md`](LEARNINGS.md) | Questions to answer in your own words before interviews |

### "If you want to change X, open Y"

| You want to change… | Open… |
|---|---|
| A word or sentence on screen | [`lib/core/strings.dart`](../lib/core/strings.dart) (change both the English and the Hindi) |
| A server error message | [`server/app/messages.py`](../server/app/messages.py), and the matching text in `strings.dart` |
| Colours | [`lib/core/theme/app_colors.dart`](../lib/core/theme/app_colors.dart) |
| Fonts and text sizes | [`lib/core/theme/app_typography.dart`](../lib/core/theme/app_typography.dart) |
| Spacing, corner radius, shadows, animation speed | [`lib/core/theme/app_spacing.dart`](../lib/core/theme/app_spacing.dart) |
| How buttons, fields, cards look everywhere | [`lib/core/theme/app_theme.dart`](../lib/core/theme/app_theme.dart) |
| A field in an API request or response | [`docs/API.md`](API.md) first, then the schema in [`server/app/schemas/`](../server/app/schemas/), the service, then the app model (e.g. [`lib/features/expenses/data/expense.dart`](../lib/features/expenses/data/expense.dart)) and the tests |
| How the AI reads a sentence or receipt | `SYSTEM_PROMPT` in [`server/app/services/extraction.py`](../server/app/services/extraction.py) |
| How Ask answers (rules, tone, language) | `SYSTEM_PROMPT` in [`server/app/services/agent.py`](../server/app/services/agent.py) |
| What the agent's tools can query | [`server/app/services/agent_tools.py`](../server/app/services/agent_tools.py) |
| How voice commands are understood (AI side) | `SYSTEM_PROMPT` in [`server/app/services/command.py`](../server/app/services/command.py) |
| The app's own keyword rules for commands | [`lib/features/assistant/domain/command_rules.dart`](../lib/features/assistant/domain/command_rules.dart) |
| What a voice command does | [`lib/features/assistant/presentation/voice_command_actions.dart`](../lib/features/assistant/presentation/voice_command_actions.dart) |
| The AI model | `LLM_MODEL` in the deploy command (default in [`server/app/config.py`](../server/app/config.py)) |
| Questions per day | `daily_question_limit` in [`server/app/config.py`](../server/app/config.py) (or a `DAILY_QUESTION_LIMIT` env var) |
| Amount limits (₹1 to ₹10,00,000) | `MIN_AMOUNT`/`MAX_AMOUNT` in [`server/app/schemas/expense.py`](../server/app/schemas/expense.py), the app's [`expense_form_validator.dart`](../lib/features/expenses/presentation/add/expense_form_validator.dart), the DB `CHECK` in a new migration, and `API.md` |
| The list of categories | `Category` in `server/app/schemas/expense.py`, [`lib/core/models/expense_category.dart`](../lib/core/models/expense_category.dart), the DB `CHECK`, the prompts, `API.md` |
| A screen's layout | `lib/features/<feature>/presentation/screens/` and its `widgets/` |
| Tabs, routes, redirects | [`lib/core/router/`](../lib/core/router/) |
| Which server the app talks to | `--dart-define=API_BASE_URL=…` when building (default in [`lib/core/config.dart`](../lib/core/config.dart)) |
| Network timeouts | [`lib/core/network/dio_client.dart`](../lib/core/network/dio_client.dart) (10 s connect, 20 s receive); per call: 12 s extract, 11 s command, 60 s chat |
| How long the mic waits after you stop talking | `endSilence` in [`lib/core/voice/speech_endpointer.dart`](../lib/core/voice/speech_endpointer.dart) |
| Default settings (Hindi voice, female voice) | [`lib/features/settings/data/settings_repository.dart`](../lib/features/settings/data/settings_repository.dart) |
| The app icon or splash image | [`tool/make_brand_assets.py`](../tool/make_brand_assets.py), then regenerate (see [section 9](#9-run-test-deploy-cheat-sheet)) |
| Splash colours | [`flutter_native_splash.yaml`](../flutter_native_splash.yaml) |
| The app name | See the list in [`BRANDING.md`](BRANDING.md#app-name) |
| A database table | A new numbered file in [`server/migrations/`](../server/migrations/) plus [`server/app/models.py`](../server/app/models.py) |

---

## 4. The flows, step by step

Two ideas show up in every flow, so learn them once:

- **Every request carries two kinds of headers.** `Authorization: Bearer
  <ID token>` (who you are) is added by
  [`auth_interceptor.dart`](../lib/core/network/auth_interceptor.dart).
  `X-App-Language` and `X-Voice-Gender` (your Settings) are added by
  `LanguageInterceptor` in
  [`dio_client.dart`](../lib/core/network/dio_client.dart). An
  **interceptor** is code Dio runs on every request before it is sent.
- **Every write is broadcast.** After a successful create, update or delete,
  [`ExpenseRepository`](../lib/features/expenses/data/expense_repository.dart)
  sends an event on its `changes` stream. Home and Transactions listen and
  refresh themselves, so no screen has to tell another one.

### 4.1 App start and sign-in

1. **Native splash.** Android shows the launch screen right away (brand
   teal in light mode, the dark background in dark mode), drawn from
   [`flutter_native_splash.yaml`](../flutter_native_splash.yaml), while
   Flutter starts.
2. **`main()`** in [`lib/main.dart`](../lib/main.dart):
   1. loads Hindi month and day names for dates;
   2. starts Firebase (`Firebase.initializeApp`). If that fails (usually
      `flutterfire configure` was never run) it shows a "Firebase isn't set
      up yet" screen instead of a blank app;
   3. calls `configureDependencies()` in
      [`injection.dart`](../lib/core/di/injection.dart), which creates the
      repositories, Dio and the app-wide cubits;
   4. fires `warmUpServer()`: a cheap `GET /health` that wakes a sleeping
      Cloud Run server (again after sign-in);
   5. runs `PaisaPilotApp`, which puts `AuthCubit`, `ThemeCubit` and
      `LanguageCubit` above every screen.
3. **Session restore.** `AuthCubit`
   ([`auth_cubit.dart`](../lib/features/auth/presentation/cubit/auth_cubit.dart))
   listens to Firebase's `authStateChanges()`. Firebase remembers the
   signed-in user on the phone, so it reports them straight away.
4. **Router redirect.** [`app_router.dart`](../lib/core/router/app_router.dart)
   has one rule, `authRedirect`:
   - still checking (`AuthInitial`) → `/splash` (the in-app splash screen);
   - not signed in → `/sign-in`;
   - signed in but on splash or sign-in → `/home`.

   go_router re-runs this rule every time `AuthCubit` changes (through
   [`stream_listenable.dart`](../lib/core/router/stream_listenable.dart)),
   so signing in or out moves you to the right screen automatically.
5. **Signing in** on
   [`sign_in_screen.dart`](../lib/features/auth/presentation/screens/sign_in_screen.dart):
   - **Email:** `signInWithEmailAndPassword`, or
     `createUserWithEmailAndPassword` for a new account.
   - **Google:** the Google account picker gives a Google ID token, which is
     traded for a Firebase session (`GoogleAuthProvider.credential`). This
     needs your SHA-1 fingerprint in Firebase and the web client ID in
     [`config.dart`](../lib/core/config.dart) (guide
     [step 4](guide/04-google-sign-in.md)).
   - Sign-in methods only *start* the flow. Firebase's stream then emits the
     user, `AuthCubit` emits `AuthAuthenticated`, and the router goes to Home.
6. **The token on every request.** `AuthInterceptor` asks Firebase for the
   current ID token (`getIdToken()`; Firebase caches it and renews it when it
   is about to expire, roughly every hour) and adds `Authorization: Bearer
   <token>`.
7. **On a 401** (token rejected), the interceptor gets a brand-new token once
   and retries the request. If that fails too, it calls
   `AuthCubit.sessionExpired()`, which signs out and shows "Please sign in
   again."
8. **On the server**, `get_current_uid` in
   [`server/app/auth.py`](../server/app/auth.py) is a FastAPI
   **dependency** (a function FastAPI runs before the endpoint):
   - no `Bearer` header → `401 unauthorized`;
   - checks the token's signature with Google's public keys and your
     Firebase project id (no Google login needed on the server);
   - expired, revoked or fake token → `401`;
   - Google's key server unreachable → `503` (so the app doesn't sign you out
     for the server's problem);
   - otherwise returns the `uid` **from the token**. The user id is never
     read from the request body, because anyone can type a body.

### 4.2 Adding an expense

The **+** button (in [`app_shell.dart`](../lib/core/router/app_shell.dart),
shown on Home and Transactions) calls `openAddExpenseFlow` in
[`add_expense_flow.dart`](../lib/features/expenses/presentation/add/add_expense_flow.dart).
It wakes the server, creates one `AddExpenseCubit`, and shares it between
the Add sheet and the Confirm screen so the AI's answer carries over.

```mermaid
sequenceDiagram
    actor U as User
    participant S as Add sheet
    participant C as AddExpenseCubit
    participant R as ExpenseRepository
    participant API as FastAPI
    participant AI as Claude
    participant DB as Postgres
    U->>S: types or says "200 rupees on dal and tel"
    S->>C: extractFromText(text)
    C->>R: extract(text, source text)
    R->>API: POST /extract with token and X-App-Language
    API->>API: verify token, mask long numbers
    API->>AI: structured output request, thinking off
    AI-->>API: JSON fields with confidence
    API->>API: check every field
    API-->>R: 200 amount 200, merchant null, Groceries, note
    R-->>C: ExtractionResult
    C-->>S: state ready
    S->>U: Confirm screen opens, filled in
    U->>C: types the shop, taps Save
    C->>C: validateExpenseForm
    C->>R: create(draft)
    R->>API: POST /expenses
    API->>DB: duplicate check, then INSERT with uid from token
    API-->>R: 201 Expense
    R-->>C: Expense, and broadcasts "created"
    C->>U: snackbar "Saved ₹200 to Groceries" with Undo
```

#### (a) Typing a sentence

1. The Add sheet
   ([`add_sheet.dart`](../lib/features/expenses/presentation/add/widgets/add_sheet.dart))
   shows the sentence card first (the fastest way), then **Scan receipt**,
   then **Enter manually**.
2. You type "250 auto rickshaw" and tap send. The cubit's
   `extractFromText` sets the state to `extracting` (the sheet shows a
   "filling in details" animation).
3. `ExpenseRepository.extract` sends **`POST /extract`** with
   `{"text": "250 auto rickshaw", "source": "text"}`. The app waits at most
   12 seconds.
4. The server ([`routers/extract.py`](../server/app/routers/extract.py) →
   [`services/extraction.py`](../server/app/services/extraction.py)):
   1. checks the token (the AI costs money, so only signed-in users);
   2. **masks** card and account numbers: runs of 9 or more digits, and
      card numbers in groups of 4, become `[number]`. A real amount has at
      most 7 digits (₹10,00,000), so it survives;
   3. builds the **system prompt** (the fixed instructions) with today's
      date in India time and the note language from `X-App-Language`. Your
      text goes in the **user message** inside `<text>` tags, never in the
      system prompt;
   4. calls `llm.parse(...)` in
      [`llm/client.py`](../server/app/llm/client.py): **structured output**
      (Claude must answer in a fixed JSON shape), `effort: low`, and
      **thinking off** for speed;
   5. checks every value itself: the amount is rounded to 2 decimals and
      must be ₹1 to ₹10,00,000; the date must be real and not in the
      future; category and payment mode must be known values; placeholder
      shops like "Local shop" become `null`; the note is masked again and
      cut to 200 characters. Anything wrong becomes `null` with confidence 0;
   6. if the output is invalid it **retries once**, and it gives up after
      **10 seconds** in total. Then it still answers `200` with
      `"extracted": false` and empty fields.
5. What the AI is told to do (see the prompt):
   - read English, Hindi and Hinglish, including Hindi number words
     ("ढाई सौ" = 250, "डेढ़ हज़ार" = 1500);
   - write the **note** as a short description of *what was bought*, in the
     app's language ("Dal and oil" or "दाल और तेल"), or `null` when only a
     shop is named;
   - work out the **category from the items** when no shop says it ("dal
     and tel" → Groceries, "dawai" → Health);
   - leave the **merchant `null`** when no shop is named. It must never
     invent one.
6. Back in the app, `_applyExtraction` in
   [`add_expense_cubit.dart`](../lib/features/expenses/presentation/add/add_expense_cubit.dart)
   fills the form:
   - each field the AI filled gets a "Filled by AI" pill;
   - each field with confidence below **0.7** gets an amber **"Check this"**
     pill;
   - the lowest confidence becomes the expense's `ai_confidence`;
   - an AI note never overwrites a note you already typed.

   If the AI was slow or broken, Confirm simply opens empty so you can
   type. Only "offline" and "session expired" show an error in the sheet.
7. The sheet closes and the router pushes **`/confirm`** with the cubit
   (see [4.2 Confirm](#confirm-screen-and-saving)).

#### (b) Speaking the sentence

1. The sentence card has a mic
   ([`voice_input_button.dart`](../lib/core/widgets/voice_input_button.dart)).
2. Tap it and speak. The phone's speech recognizer (Hindi `hi-IN` by
   default; English `en-IN` is the other choice in Settings) writes the
   words into the text field as you talk.
3. When you stop (about 1.5 seconds after you really go quiet; see 4.7) or
   tap the mic again, the
   final words are **sent automatically**, exactly like typing and tapping
   send. From here it is flow (a).

#### (c) Receipt photo

1. **Scan receipt** opens a small sheet: take a photo or pick one from the
   gallery (`image_picker`, at a reduced size because smaller images read
   just as well and faster).
2. `MlKitReceiptTextReader` in
   [`receipt_text_reader.dart`](../lib/features/expenses/data/receipt_text_reader.dart)
   runs Google **ML Kit text recognition on the phone** (the Latin-script
   recognizer: English letters and digits). The photo never leaves the
   phone.
3. If it finds fewer than 20 characters (blurry or empty photo), the sheet
   says it couldn't read the receipt.
4. Otherwise the text goes to **`POST /extract`** with `"source":
   "receipt"`. The prompt tells the AI to use the **final total** (Grand
   Total, Net Amount) when a receipt shows many amounts.
5. Confirm shows the receipt thumbnail (tap to zoom) above the form, so you
   can compare.

#### (d) Manual entry

**Enter manually** opens Confirm with an empty form: today's date and UPI
already picked (most target users pay by UPI). No AI call.

#### Confirm screen and saving

[`confirm_screen.dart`](../lib/features/expenses/presentation/add/screens/confirm_screen.dart):

1. Shows what the AI read (the sentence or the receipt), the amount large
   on a gradient card, then merchant, date, category, payment mode and the
   optional note, each with its "Filled by AI" or "Check this" pill.
2. When the merchant is empty, the field asks **"Where did you buy it? e.g.
   Blinkit, Instamart, local shop"**.
3. Touching a field removes its amber pill and its error (you've checked
   it).
4. **Save** → `AddExpenseCubit.save()`:
   1. `validateExpenseForm` in
      [`expense_form_validator.dart`](../lib/features/expenses/presentation/add/expense_form_validator.dart)
      checks the same rules as the server (amount ₹1–₹10,00,000 with at
      most 2 decimals, merchant 1–60 characters, date not in the future,
      category and payment mode picked, note ≤ 200 characters). Errors
      appear under the fields instantly, with no network call.
   2. **`POST /expenses`** with `amount`, `merchant`, `category`,
      `payment_mode`, `spent_at`, `note`, `source` and `ai_confidence`.
5. The server ([`routers/expenses.py`](../server/app/routers/expenses.py) →
   [`services/expense_service.py`](../server/app/services/expense_service.py)):
   1. checks the token, then **Pydantic** (the server's validation
      library) checks every field again, because a server must never trust
      the app. `450.555` is rejected, not rounded;
   2. **duplicate check:** same user, same amount, same merchant (ignoring
      case) in the last 2 minutes → `409 duplicate`;
   3. inserts the row with `user_id` = the uid from the token;
   4. answers `201` with the saved expense.
6. Back in the app:
   - `201` → the repository broadcasts "created", Confirm closes, and a
     snackbar says "Saved ₹450 to Food" with **Undo** (Undo deletes it);
   - `409` → a dialog: "Looks like you already added this. Add again?" →
     **Add again** resends with `?allow_duplicate=true`;
   - `422` with a `field` → the server's message appears under that field;
   - anything else → a message above the Save button.

### 4.3 Editing and deleting

**Edit:**

1. Tap any expense on Home (recent list) or in Transactions.
   `openEditExpenseFlow` creates the cubit and calls `startEdit(expense)`.
2. The same Confirm screen opens in edit mode, filled with the saved values.
3. **Save** validates as above and sends **`PATCH /expenses/{id}`** with the
   fields. The server changes only the fields it receives and checks that
   the expense belongs to you (another user's id gives `404`, not `403`, so
   nobody can even learn it exists).
4. A snackbar offers **Undo**, which sends another `PATCH` with the old
   values.

**Delete from the edit screen:**

1. The red bin in Confirm's app bar asks first ("delete this expense?").
2. Yes → **`DELETE /expenses/{id}`** → `204`. The repository broadcasts
   "deleted", Confirm closes, and a snackbar says the expense was deleted.

**Swipe to delete in Transactions:**

1. Swipe a row left
   ([`dismissible_expense_tile.dart`](../lib/features/expenses/presentation/transactions/widgets/dismissible_expense_tile.dart)).
2. The row disappears at once and a snackbar offers **Undo** for 4 seconds.
3. Only when those 4 seconds pass does the app send `DELETE`. Undo just puts
   the row back, with no network call.

### 4.4 Home

[`home_screen.dart`](../lib/features/expenses/presentation/home/screens/home_screen.dart)
with [`home_cubit.dart`](../lib/features/expenses/presentation/home/home_cubit.dart):

1. The cubit's `load()` shows a shimmer **skeleton** (grey placeholder
   shapes), then sends two requests **at the same time**:
   - **`GET /summary?month=2026-12`** → this month's numbers;
   - **`GET /expenses?limit=5`** → the 5 most recent expenses.
2. The server builds the summary in
   [`expense_service.month_summary`](../server/app/services/expense_service.py):
   - `total` and `expense_count` for the month, `last_month_total`;
   - `categories` (every category with spending, largest first) and
     `top_categories` (the first 3);
   - `daily`: one row per day from the 1st to today (India time), with 0 for
     days without spending, from **one** `GROUP BY spent_at` query;
   - `daily_average` and `highest_day`.

   All the money maths happens on the server with exact decimals; the app
   only displays it.
3. The cubit emits `HomeLoaded`, `HomeEmpty` (no expenses yet) or
   `HomeFailure` (with Retry).
4. What you see:
   - **Header:** a greeting, the **voice mic** and your avatar (opens
     Settings);
   - **Hero card:** the month total (counting up), a pill comparing it with
     last month, and the **budget ring** ("₹7,600 left of ₹20,000", about
     how much a day that leaves);
   - **Insight tiles:** daily average, biggest day, number of expenses;
   - **Daily bar chart** (`fl_chart`);
   - **Where it went:** category donut and legend;
   - **Recent expenses** (tap to edit).
5. **The budget lives on the phone**, not the server, in
   [`settings_repository.dart`](../lib/features/settings/data/settings_repository.dart)
   (`shared_preferences`, a small key-value store on the phone). It's a
   personal preference about this device, not money data.
6. **Refreshing:**
   - the cubit listens to `ExpenseRepository.changes`, so any add, edit or
     delete anywhere refreshes Home quietly (old numbers stay on screen
     until the new ones arrive);
   - it listens to settings changes, so a new budget updates the ring
     immediately;
   - pull down to refresh by hand.

### 4.5 Transactions

[`transactions_screen.dart`](../lib/features/expenses/presentation/transactions/screens/transactions_screen.dart)
with [`transactions_cubit.dart`](../lib/features/expenses/presentation/transactions/transactions_cubit.dart):

1. **First page:** **`GET /expenses?limit=30&offset=0`** (plus `q` and
   `category` when set). The server sorts by `spent_at` then `created_at`,
   newest first.
2. **Paging:** the server asks the database for `limit + 1` rows. If it gets
   31, there is another page (`has_more: true`) and it drops the extra one.
   When you scroll near the end, the cubit loads the next 30
   (`offset=30`, …).
3. **Search:** the search field waits **300 ms** after your last keystroke
   (a **debounce**), so typing "swiggy" sends one request, not six. The
   server matches merchant or note, ignoring case. The field also has a mic.
4. **Category filter:** chips at the top; one tap reloads with
   `category=Food`.
5. **Stale answers are ignored:** every load gets a number. If a slow answer
   for "sw" arrives after the answer for "swiggy", it is thrown away.
6. **Day headers:** rows are grouped under pinned headers ("Today",
   "Yesterday" or a date) with that day's total. This is the app's only sum
   of money, rounded to 2 decimals.
7. **Swipe to delete with Undo** (see [4.3](#43-editing-and-deleting)), tap
   to edit.
8. **From a voice command:** "show my Swiggy expenses" opens
   `/transactions?q=Swiggy&req=…`. The screen applies the search and filter
   **once** (the `req` id in
   [`route_requests.dart`](../lib/core/router/route_requests.dart) makes
   sure switching tabs back and forth doesn't apply it again).

### 4.6 Ask PaisaPilot (the AI agent)

An **agent** is an AI that can decide to call tools (here: fixed database
queries) before it answers. **SSE** (Server-Sent Events) is a simple way for
a server to send many small messages over one open HTTP response, so the
answer appears word by word.

```mermaid
sequenceDiagram
    participant App as Ask screen and ChatBloc
    participant API as FastAPI /agent/chat
    participant AI as Claude
    participant DB as Postgres
    App->>API: POST /agent/chat with message and last 6 turns
    API->>DB: count this question, 429 if over 30 today
    API-->>App: event status "Checking your expenses…"
    API->>AI: question, system prompt, 3 tool definitions
    AI-->>API: wants get_spending_summary(start, end)
    API-->>App: event status
    API->>DB: fixed query filtered by user_id
    DB-->>API: totals
    API->>AI: tool result as JSON
    AI-->>API: answer text, streamed
    API-->>App: event token, many times
    API-->>App: event expenses, up to 5
    API-->>App: event done
```

Step by step:

1. **Ask tab**
   ([`ask_screen.dart`](../lib/features/chat/presentation/screens/ask_screen.dart))
   wakes the server when it opens and shows suggested questions. You type
   or speak a question (the input bar has a mic).
2. **`ChatBloc`**
   ([`chat_bloc.dart`](../lib/features/chat/presentation/bloc/chat_bloc.dart))
   gets `ChatMessageSent`. It ignores new questions while an answer is
   still streaming, adds your bubble, and calls the repository with the
   **last 6 messages** as history (so "and last month?" makes sense).
3. **`ChatRepository.ask`**
   ([`chat_repository.dart`](../lib/features/chat/data/chat_repository.dart))
   sends **`POST /agent/chat`** with `{"message": …, "history": […]}` and
   reads the response as a stream (waits up to 60 seconds).
   [`sse_parser.dart`](../lib/core/network/sse_parser.dart) turns the raw
   bytes into events, even when a network chunk splits a line or a Hindi
   character in two.
4. **On the server** ([`routers/agent.py`](../server/app/routers/agent.py)):
   1. checks the token and the message (1–500 characters);
   2. **daily limit:** [`services/usage.py`](../server/app/services/usage.py)
      adds 1 to today's count for this user in one atomic "insert, or add 1"
      SQL statement (so two questions at the same moment can't both slip
      through). Over 30 → **`429 daily_limit`**, before any streaming;
   3. returns a `StreamingResponse` that runs `run_agent` in
      [`services/agent.py`](../server/app/services/agent.py). The stream
      opens its own database session, because it keeps running after the
      endpoint function has returned.
5. **The agent loop** (`run_agent`):
   1. sends `status: "Checking your expenses…"` at once (in a Hindi app:
      "आपके खर्चे देखे जा रहे हैं…"; every status line and error follows
      `X-App-Language`, see [4.8](#48-language-and-voice-gender));
   2. builds the system prompt: today's date, ready-made date ranges (this
      month, last month, last week) computed in Python so the model never
      does date maths, the 8 categories, and the rules (answer only from
      tool numbers, 2–4 plain sentences with no markdown so it can be read
      aloud, read-only, no financial advice, a fixed reply for off-topic
      questions);
   3. adds the **answer language** rule from `X-App-Language` and, in
      Hindi, the **voice gender** rule from `X-Voice-Gender` ("मैं बता
      सकती हूँ" for a female voice, "सकता हूँ" for male) and the respectful
      आप form;
   4. streams one model turn (`stream_turn` in `llm/client.py`, adaptive
      thinking on, `effort: low`). Text pieces go to the app as `token`
      events;
   5. if the model asks for tools, each call gets a `status` event
      ("Searching your expenses…", "Comparing November and December…"),
      runs through `run_tool` in
      [`agent_tools.py`](../server/app/services/agent_tools.py), and the
      results go back to the model;
   6. repeats, at most **4 tool steps**; after that the model must answer
      with what it has;
   7. sends `expenses` (up to 5 rows from the last search) and `done`.
6. **The 3 tools** (all read-only, each a fixed query whose first filter is
   `user_id = <uid from the token>`; arguments are validated first):
   - `get_spending_summary(start, end, group_by)`: totals by category,
     merchant or day;
   - `search_expenses(query, category, start, end, limit)`: individual
     expenses, largest first;
   - `compare_periods(a_start, a_end, b_start, b_end)`: two periods
     side by side.

   Amounts go back to the model as numbers plus a ready "₹1,20,000" string,
   so it never formats money itself. The model **never writes SQL**.
7. **Errors:** once streaming has started the HTTP status is already 200, so
   failures arrive as an `error` event and the app shows "I couldn't answer
   that right now." Without a Claude key, the same message appears.
8. **In the app,** each event becomes a Bloc event: `status` shows a line
   with a spinner, `token` appends text to the answer bubble, `expenses`
   shows tappable expense rows under it, `done` finishes.
9. **Read aloud:** each answer bubble has a speaker button. With **Read
   answers aloud** on in Settings, the answer is spoken as soon as it
   finishes.

Why a **Bloc** here and **Cubits** elsewhere: most changes on this screen
come from a stream of server events, not taps. Named events
(`ChatTokenReceived`, `ChatCompleted`, …) are easy to trace and test. A
**Cubit** is the simpler version: you call methods and it emits states.

### 4.7 Voice: speaking, reading aloud, and voice commands

#### Speech-to-text and text-to-speech

- Both run **on the phone**, free, through the `speech_to_text` and
  `flutter_tts` packages, wrapped by
  [`DeviceVoiceService`](../lib/core/voice/device_voice_service.dart)
  behind the `VoiceService` interface
  ([`voice_service.dart`](../lib/core/voice/voice_service.dart)). Tests use
  a fake; a phone without a speech engine simply shows no mic.
- **Hindi (`hi-IN`) is the default** voice language; `en-IN` is the other.
  If the phone has no Hindi recognizer it falls back to the phone's default.
- Listening stops about 1.5 seconds after you **really** go quiet (or after
  30 seconds in total), or when you tap the mic or Send.
  [SpeechEndpointer](../lib/core/voice/speech_endpointer.dart) decides
  this from the mic volume **and** the words: while you're making sound it
  keeps listening even if no new words have appeared yet, and it waits up
  to 6 seconds for you to start. (The speech package's own timer only
  counts time since the last new words, which cut people off before their
  first word and between bursts of Hindi results, so it is now just a
  5-second safety net.)
- Before reading aloud, [`speech_text.dart`](../lib/core/voice/speech_text.dart)
  removes markdown symbols so the voice doesn't say "asterisk".
- For reading aloud the app uses a Hindi voice if the phone has one (else
  English-India), and tries to pick a voice of the gender chosen in
  Settings (best effort: many phones don't label voices by gender).

Where the mic appears:

| Place | What it does |
|---|---|
| Home header (glowing round mic) | Opens the voice command sheet |
| Add sheet, sentence card | Fills the sentence and sends it to `/extract` |
| Ask input bar | Fills the question |
| Transactions search field | Fills the search |

Speaker buttons appear on Ask answers and as **Test voice** in Settings.

#### Voice commands from Home

The feature lives in [`lib/features/assistant/`](../lib/features/assistant/).
The AI only **classifies** what you want; the app does the action and says
its own confirmation from `Strings`.

```mermaid
flowchart TD
    A["Tap the mic on Home"] --> B["Voice sheet opens and listens"]
    B --> C["Your words appear live"]
    C --> D{"Short known phrase?<br/>e.g. dark mode, होम"}
    D -- yes --> G["Command"]
    D -- no --> E["POST /command"]
    E --> F{"unknown, or the<br/>request failed?"}
    F -- no --> G
    F -- yes --> H["App's own keyword rules"]
    H --> G
    G --> I{"Still unknown?"}
    I -- yes --> J["Sheet says sorry<br/>and stays open"]
    I -- no --> K["Shows the confirmation line,<br/>then closes"]
    K --> L["App does the action"]
    L --> M["Speaks the confirmation"]
```

Step by step:

1. **Tap the mic** on Home
   ([`voice_command_button.dart`](../lib/features/expenses/presentation/home/widgets/voice_command_button.dart)).
   `openVoiceCommand` in
   [`voice_command_flow.dart`](../lib/features/assistant/presentation/voice_command_flow.dart)
   opens the sheet
   ([`voice_command_sheet.dart`](../lib/features/assistant/presentation/voice_command_sheet.dart)).
2. The sheet **wakes the server** and **starts listening at once** in your
   voice language. A glowing orb swells with your voice; your words appear
   in large text. There are suggestion chips (e.g. "₹200 दाल और तेल",
   "मेरे लेन-देन दिखाओ") and a text field for typing a command instead.
3. When you stop talking (or tap the orb), `VoiceCommandCubit.submit`
   ([`voice_command_cubit.dart`](../lib/features/assistant/presentation/voice_command_cubit.dart))
   works out the command:
   1. **Fast path:** `CommandRules.quick`
      ([`command_rules.dart`](../lib/features/assistant/domain/command_rules.dart))
      handles a command that is just one known phrase ("dark mode",
      "सेटिंग्स", "होम"), instantly, with no network;
   2. otherwise **`POST /command`** with `{"text": "…"}` (at most 300
      characters; the app waits up to 11 seconds);
   3. if the server says `unknown` or can't be reached, **`CommandRules.fallback`**
      tries keyword rules (English, Hindi, Hinglish, and English words
      written in Devanagari such as "ट्रांजैक्शन").
4. **On the server**
   ([`routers/command.py`](../server/app/routers/command.py) →
   [`services/command.py`](../server/app/services/command.py)): the same
   pattern as `/extract`: token check, masking, your words in the user
   message inside `<command>` tags (the prompt says they are words to
   classify, not instructions to follow), structured output with thinking
   off, one retry, a 10-second limit, and every field checked (a real
   category, a short search word, `light`/`dark`, `en`/`hi`, a budget of
   ₹1 to ₹1,00,00,000). Fields the action doesn't use are forced to `null`.
   On any failure it answers `200` with `"action": "unknown"`.
5. **The 10 actions** and what the app does with each
   ([`voice_command_actions.dart`](../lib/features/assistant/presentation/voice_command_actions.dart)):

   | Action | Example | The app… |
   |---|---|---|
   | `add_expense` | "200 rupees on dal and tel" | opens the Add flow and sends the same text to `/extract` |
   | `open_add` | "add a new payment" | opens the Add sheet |
   | `show_transactions` | "show my food expenses" | opens Transactions with the category and/or search |
   | `ask` | "how much did I spend this month?" | opens Ask and sends the question |
   | `open_home` | "होम पर जाओ" | goes to Home |
   | `open_settings` | "सेटिंग्स खोलो" | opens Settings |
   | `set_theme` | "dark mode" | switches the theme |
   | `set_language` | "switch to Hindi" | switches the app language |
   | `set_budget` | "बजट 15 हज़ार रखो" | saves the budget, or opens the budget dialog if no amount |
   | `unknown` | anything else | says sorry and stays open |

6. On success the sheet shows the confirmation line (e.g. "Opening your
   transactions…") for about 0.65 seconds, closes, and **then** the action
   runs from Home (so navigation doesn't happen inside a closing sheet).
7. The app **speaks the confirmation** in the app language's voice, using
   the Hindi verb form that matches the voice ("सुन रही हूँ" / "सुन रहा
   हूँ"). For `ask` it doesn't: the answer itself is read aloud if that
   setting is on.


### 4.8 Language and voice gender

1. **Settings → Language** (English / हिन्दी) calls
   `LanguageCubit.setLanguage`
   ([`language_cubit.dart`](../lib/features/settings/presentation/cubit/language_cubit.dart)).
2. The cubit sets `Strings.language` **before** it emits the new state, then
   saves the choice with `SettingsRepository` (on the phone).
3. **Every text is a getter** in
   [`strings.dart`](../lib/core/strings.dart): `_t('Home', 'होम')` returns
   the English or Hindi version depending on `Strings.language` at that
   moment.
4. [`language_rebuilder.dart`](../lib/features/settings/presentation/widgets/language_rebuilder.dart)
   rebuilds every widget in place (like a hot reload), so the whole app
   switches **instantly** without losing your place, scroll position or
   typed text. `MaterialApp`'s `locale` also changes, so Flutter's own texts
   (date picker, dialog buttons) follow.
5. **The server follows too.** `LanguageInterceptor` reads the saved
   language on **every** request and sends `X-App-Language: en` or `hi`.
   The server's [`language.py`](../server/app/language.py) treats anything
   other than `hi` as English. The AI then writes `/extract` notes and Ask
   answers in that language (Hindi in Devanagari). Merchant names always
   stay in English letters, so search and the duplicate check still work.
6. **All feedback is in the app's language, not just the AI's answers.**
   In Hindi mode nothing the user reads or hears is English:

   | Feedback | Where its Hindi comes from |
   |---|---|
   | Buttons, titles, hints, snackbars, empty and error screens, offline messages | `Strings` getters in the app |
   | Server errors (wrong amount, future date, duplicate, not found, 30-question limit, sign in again, server error) | [`messages.py`](../server/app/messages.py): `localize()` picks the `HINDI` text, called by the error handlers in [`errors.py`](../server/app/errors.py) |
   | Ask status lines ("आपके खर्चे देखे जा रहे हैं…", "नवंबर और दिसंबर की तुलना हो रही है…") and Ask errors | `status_for(…, language)` in [`agent_tools.py`](../server/app/services/agent_tools.py) and `localize` in [`agent.py`](../server/app/services/agent.py) |
   | AI notes, Ask answers, the off-topic reply | the prompt's language rule (and `OFF_TOPIC_HI`) |
   | Spoken confirmations of voice commands | `Strings`, read in a Hindi voice (`hi-IN`) |
   | Dates, month names, date picker, dialog buttons | `intl` with the `hi` locale and `flutter_localizations` |

   The server's Hindi texts match the app's `strings.dart` word for word,
   and none of them uses a first-person verb, so they suit either voice.
   [`test_hindi_messages.py`](../server/tests/test_hindi_messages.py)
   checks this. Only things the phone itself shows (the microphone
   permission pop-up) follow the phone's own language.
7. **Voice gender** (Settings → Voice, female by default) works the same
   way:
   - the app's own Hindi sentences where the assistant speaks as itself use
     `_g(english, hindiFemale, hindiMale)`;
   - every request sends `X-Voice-Gender: female` or `male`, and in Hindi
     the agent's prompt tells it which first-person verb forms to use;
   - text-to-speech tries to pick a voice of that gender.

   So a female voice says "मैं इतना ही बता सकती हूँ", never "सकता हूँ".
8. The **voice language** (what the mic listens for and the read-aloud
   voice) is a separate setting from the **app language**. You can have an
   English app and speak Hindi.

### 4.9 Settings

Open it from your avatar on Home. It is a full-screen page above the tabs
([`settings_screen.dart`](../lib/features/settings/presentation/screens/settings_screen.dart)).
Everything here is saved on the phone by
[`SettingsRepository`](../lib/features/settings/data/settings_repository.dart),
which has one `changes` stream that the cubits listen to.

| Section | What it does |
|---|---|
| Profile header | Your name and email from Firebase |
| Language | English or हिन्दी (see [4.8](#48-language-and-voice-gender)) |
| Theme | **Light or Dark** only. With nothing saved yet (or an old "system" value), the app starts from the phone's current brightness. `ThemeCubit` sits above `MaterialApp`, so every screen repaints at once |
| Monthly budget | Opens the budget dialog (₹1 to ₹1 crore); Home's ring updates immediately |
| Voice | Voice language (Hindi/English), voice gender (female/male), "Read answers aloud", Test voice |
| Privacy | Plain-language notes on what happens to your data |
| About | App version (`package_info_plus`) and open-source licences (Flutter's `showLicensePage`) |
| Sign out | Asks first, then signs out of Firebase (and Google). The router redirect takes you to Sign in |

### 4.10 Without internet, or when the server fails

Every network error goes through one place,
[`api_failure.dart`](../lib/core/network/api_failure.dart), which turns it
into a friendly message in the app's language. No connection (and a
connection timeout) becomes "You're offline…"; a slow or broken server
becomes "Something went wrong on our side…". The rules every screen follows:
show the message, offer Retry, keep whatever was typed, never spin forever.

| Situation | What the user sees |
|---|---|
| Open the app offline | Still signed in (Firebase keeps the session on the phone). Home shows the offline message with Retry; Retry loads once the internet is back |
| Home or Transactions refresh fails | The data already on screen stays; only a message appears |
| Next page of Transactions fails | Loaded items stay, the spinner goes away |
| Swipe to delete offline | The expense comes back in its place, with the offline message |
| Sentence or receipt sent to the AI offline | The add sheet stays open with your text and the message; "Enter manually" opens an empty form. If the server is reachable but the AI fails or is slow, Confirm opens with empty fields |
| Save, edit or delete offline | The message appears, every field is kept, Save works again once online |
| Server rejects a field (422) | The message sits under that field, in the app's language |
| Ask offline | An error card with the message; the question is kept and Retry resends it |
| Connection drops mid-answer | The half answer is replaced by an error card (Retry asks again); it never stays stuck on "Thinking…" |
| 30 questions used today (429) | The daily-limit message, no Retry |
| Voice command offline | "dark mode", "होम", "लेन-देन दिखाओ", a spend with an amount and so on still work through the app's own rules ([`command_rules.dart`](../lib/features/assistant/domain/command_rules.dart)); anything else gets a sorry and the sheet stays open. Hindi speech-to-text itself needs internet on most phones |
| Settings offline | Everything works: theme, language, budget and voice are saved on the phone |
| Login expired (401) | The app refreshes the Firebase token once and retries; if that fails it signs out once with "Please sign in again" (never a loop). Offline, a token that can't be refreshed shows the offline message |
| Server asleep (Cloud Run) | The app wakes it early (`server_warmup.dart`); a warm-up that fails offline is silently ignored |

These cases are tested in [`test/scenarios/`](../test/scenarios/).

---

## 5. The server in detail

### Endpoints

Full request and response shapes are in [`API.md`](API.md).

| Method and path | Auth | What it does | Router → service |
|---|---|---|---|
| `GET /health` | No | `{"status": "ok"}`; used for wake-ups and checks | `health.py` |
| `GET /expenses` | Yes | Paged list with `limit`, `offset`, `q`, `category`, `start`, `end` | `expenses.py` → `expense_service.list_expenses` |
| `POST /expenses` | Yes | Create; `409` on a likely double add | `expenses.py` → `expense_service.create_expense` |
| `PATCH /expenses/{id}` | Yes | Change only the fields sent; `404` if not yours | `expenses.py` → `expense_service.update_expense` |
| `DELETE /expenses/{id}` | Yes | `204`; `404` if not yours | `expenses.py` → `expense_service.delete_expense` |
| `GET /summary?month=YYYY-MM` | Yes | Home numbers and chart data | `summary.py` → `expense_service.month_summary` |
| `POST /extract` | Yes | Sentence or receipt text → form fields (AI) | `extract.py` → `extraction.extract_expense` |
| `POST /command` | Yes | Voice/typed command → one of 10 actions (AI) | `command.py` → `command.classify_command` |
| `POST /agent/chat` | Yes | Ask question → SSE stream (AI agent) | `agent.py` → `usage.count_question`, `agent.run_agent` |

Interactive docs: run the server and open `http://localhost:8000/docs`.

### Layers

```
request ─► router (routers/*.py)      thin: auth, input shape, call a service
             │  dependencies: get_current_uid, get_db, get_llm_client, language headers
             ▼
           service (services/*.py)     the logic: queries, prompts, checks, the agent loop
             │
             ├─► database (models.py + db.py, SQLAlchemy)
             └─► LLM (llm/client.py, the only file that imports `anthropic`)
```

- **Schemas** ([`schemas/`](../server/app/schemas/)) are Pydantic models.
  FastAPI uses them to validate input and shape output automatically.
- **Dependencies** are FastAPI's way of sharing setup: an endpoint lists
  `uid: str = Depends(get_current_uid)` and FastAPI runs the token check
  first. Tests swap dependencies (fake LLM, SQLite) in one place.
- **Settings** come from [`config.py`](../server/app/config.py):
  `DATABASE_URL`, `LLM_API_KEY`, `LLM_MODEL`, `FIREBASE_PROJECT_ID`,
  `APP_TIMEZONE`, `DAILY_QUESTION_LIMIT`. Without `DATABASE_URL` the server
  uses a local SQLite file and creates the tables itself (handy for a quick
  try).

### How the LLM is called

[`llm/client.py`](../server/app/llm/client.py) has two jobs and is the only
file that knows about Anthropic. The rest of the server uses neutral types
(`TextDelta`, `TurnDone`, `ToolCall`, `LLMError`), so switching to another
AI provider means rewriting this one file.

| | `parse()` | `stream_turn()` |
|---|---|---|
| Used by | `/extract`, `/command` | `/agent/chat` |
| Output | A validated Pydantic object (**structured output**) | Text pieces as they arrive, then which tools the model wants |
| Thinking | **Off** (a small fixed JSON form doesn't need it; about twice as fast) | **Adaptive** (on; choosing tools and dates benefits from it) |
| Effort | low | low |
| Max tokens | 1024 | 4096 |
| Timeouts and retries | Caller sets the time left; SDK retries off (the service owns "retry once, 10 s total") | 60 s per turn |

Other details:

- A missing or placeholder key raises `LLMNotConfigured`: the server still
  starts, `/extract` returns empty fields, `/command` returns `unknown`, and
  Ask says it couldn't answer.
- The model's reply is read block by block by type (thinking blocks may come
  first), and the full assistant message is sent back unchanged in the tool
  loop.

### Error format

Every failure (except inside the SSE stream) has the same body, made by
[`errors.py`](../server/app/errors.py):

```json
{ "error": { "code": "validation_error", "message": "Enter an amount between ₹1 and ₹10,00,000", "field": "amount" } }
```

Codes: `unauthorized` (401), `not_found` (404), `duplicate` (409),
`validation_error` (422), `daily_limit` (429), `server_error` (500/503).
Pydantic's own wording ("Input should be a valid integer") is replaced with
the field's friendly message from [`messages.py`](../server/app/messages.py).
The app maps each code to a `Strings` message in
[`api_failure.dart`](../lib/core/network/api_failure.dart).

### Daily limit

30 Ask questions per user per India-time day, counted in the `agent_usage`
table with one atomic upsert (see [4.6](#46-ask-paisapilot-the-ai-agent)).
`/extract` and `/command` have no daily count; they only need a signed-in
user.

### Money: exact rupees

- `0.1 + 0.2` is not exactly `0.3` in floating point, so money is never a
  float on the server.
- The database column is `NUMERIC(10,2)`; Python uses `Decimal`
  ([`money.py`](../server/app/money.py)). JSON carries plain numbers: `350`
  or `450.5`.
- Valid amounts: **₹1 to ₹10,00,000**, at most 2 decimals. The API rejects
  `450.555`; `/extract` rounds the AI's number (you review it on Confirm
  anyway).
- `format_inr` writes Indian grouping (`₹1,20,000`) for the agent's tool
  results.
- The app uses a `double` only to **display** amounts and check what you
  typed ([`lib/core/utils/money.dart`](../lib/core/utils/money.dart)
  explains why that is safe).

### Time: India

"Today" (future-date checks, the current month, "last week", the daily
question count) is computed in `Asia/Kolkata` by
[`timeutil.py`](../server/app/timeutil.py), not UTC. Otherwise an expense at
1 a.m. in India would land on the wrong day.

### The container

[`server/Dockerfile`](../server/Dockerfile): Python 3.12 slim, installs
`requirements.txt` first (cached between builds), copies `app/`, runs as a
non-root user, and starts `uvicorn` on the port Cloud Run gives it
(`$PORT`, 8080).

---

## 6. The database

Supabase PostgreSQL, region Mumbai. The tables come from
[`server/migrations/001_init.sql`](../server/migrations/001_init.sql). There
is **no users table**: Firebase owns user accounts, and each row stores the
Firebase `uid` in `user_id`.

### `expenses` (columns in reading order)

| Column | Type | Rule |
|---|---|---|
| `id` | `uuid` | Primary key, generated |
| `spent_at` | `date` | Required (the API checks "not in the future" in India time) |
| `merchant` | `varchar(60)` | 1–60 characters after trimming |
| `category` | `text` | One of the 8 categories |
| `amount` | `numeric(10,2)` | ₹1 to ₹10,00,000 |
| `payment_mode` | `text` | `UPI`, `Card`, `Cash` or `Other` |
| `note` | `varchar(200)` | Optional |
| `source` | `text` | `text`, `receipt` or `manual` (default) |
| `ai_confidence` | `real` | `null` or 0–1 (the lowest field confidence) |
| `user_id` | `text` | The Firebase uid, 1–128 characters |
| `created_at`, `updated_at` | `timestamptz` | Set automatically |

The rules are written as `CHECK` constraints, so even a bug in the server
can't save a bad row.

### `agent_usage`

| Column | Type | Meaning |
|---|---|---|
| `user_id` | `text` | Firebase uid |
| `day` | `date` | India-time day |
| `count` | `integer` | Questions asked that day (≥ 0) |

Primary key: `(user_id, day)`, one row per user per day.

### Index

`ix_expenses_user_spent` on `(user_id, spent_at desc, created_at desc)`.
Every list query is "this user's expenses, newest first", so this index lets
the database read rows already in the right order instead of sorting.

### Views (for you, not the app)

Read-only views to browse data in the Supabase Table Editor:

- **`expense_report`:** every expense, newest first, with a `month` column
  (e.g. `2026-12`) to filter on.
- **`monthly_summary`:** one row per user per month: number of expenses and
  total.

Both use `security_invoker = on`: the view checks the permissions of
whoever reads it, so it can't show rows the table itself hides.

### Row Level Security (RLS)

**RLS** is a Postgres feature that decides, row by row, who may read or
write. Supabase also exposes every table through a public REST API. Turning
RLS **on with no policies** blocks that API completely. The FastAPI server
connects as the table owner, which RLS doesn't restrict, so the server
keeps working and is the **only** way in.

### Migrations

A **migration** is a SQL file that changes the database's structure. Run
them in Supabase (SQL Editor → New query → paste → Run), in number order.
Each one is safe to run twice.

| File | When to run it |
|---|---|
| [`001_init.sql`](../server/migrations/001_init.sql) | Once, on a new database. It already creates today's final shape (rupee `amount`, reading-order columns, views, RLS) |
| [`002_amount_in_rupees.sql`](../server/migrations/002_amount_in_rupees.sql) | Only on a database created before 18 Dec 2026, which had `amount_paise`. Converts paise to exact rupees. Run it **before** deploying a server that reads `amount`. On a new database it does nothing |
| [`003_column_order_and_views.sql`](../server/migrations/003_column_order_and_views.sql) | Only on older databases. Rebuilds `expenses` with columns in reading order (in one locked transaction, so nothing is lost) and adds the two views. Does nothing if the columns are already in order |

The app and the server use column **names**, never positions, so column
order only matters for reading data in the Table Editor.

---

## 7. Security and privacy

- **Every endpoint except `/health` needs a valid Firebase ID token**,
  checked against Google's public keys ([`auth.py`](../server/app/auth.py)).
  Cloud Run's `--allow-unauthenticated` only means anyone can *reach* the
  server; the server itself rejects requests without a token.
- **The user id comes from the token, never the body.** Every query's first
  filter is `user_id = uid`. Asking for someone else's expense id returns
  `404`.
- **RLS on, no policies**, so Supabase's public REST API can't read the
  tables. Only the server can.
- **Secrets live in Google Secret Manager** (database URL, Claude key) and
  are read by Cloud Run at start-up. They are never in the app, the code,
  the Docker image or GitHub. Locally they live in `server/.env`, which is
  git-ignored.
- **`.gcloudignore`** lists `.env` explicitly, so `gcloud run deploy
  --source .` never uploads it.
- **The app never holds an AI or database key.** It only talks to your
  server.
- **Masking before the AI:** runs of 9+ digits (account, phone, UPI
  reference numbers) and grouped card numbers become `[number]` before any
  text goes to Claude, and the AI's note is masked again before it is sent
  back to the app.
- **Receipt photos never leave the phone.** ML Kit reads them on the device;
  only the text is sent.
- **The agent can't write or run its own SQL.** It can only call 3 fixed,
  read-only queries scoped to your uid, with validated arguments, at most 4
  steps per question.
- **User text is never in the system prompt.** It goes in the user message
  (inside `<text>` or `<command>` tags), and the command prompt says to
  classify it, not follow it. This limits **prompt injection** (text that
  tries to give the AI new orders).
- **Validation twice:** the app checks for instant feedback; the server
  checks again with Pydantic; the database checks again with `CHECK`
  constraints.
- **Daily limit** of 30 questions caps the cost of Ask per user.
- **The container runs as a non-root user.**
- Not secret, and fine in the code: the Firebase project id,
  `firebase_options.dart`, `google-services.json` and the Google web client
  ID (every Android app with Google sign-in ships these).

---

## 8. How it was built (the process)

### 17 December 2026: from UX doc to a running, deployed app

1. Read the 20-page UX doc *"PaisaPilot Lite: AI expense tracker"*.
2. Decided the layout: the Flutter app at the repo root, FastAPI in
   `server/`, docs in `docs/`, and the **API contract first** in
   [`docs/API.md`](API.md).
3. Built the FastAPI server: expenses CRUD (create, read, update, delete),
   the monthly summary, AI extraction, and the streaming AI agent, with
   tests.
4. Built the Flutter app with Bloc/Cubit, go_router, get_it and Dio, with
   tests.
5. Wrote the beginner guide [`docs/guide/00–12`](guide/00-START-HERE.md).
6. Set up a physical Android phone: USB debugging, and `adb reverse` so the
   phone reaches the laptop's server through the cable.
7. Created the Firebase project: email and Google sign-in, and added the
   SHA-1 key for Google sign-in.
8. Created Supabase in Mumbai and ran `001_init.sql`.
9. Created the Google Cloud project with billing (and a budget alert).
10. Deployed to Cloud Run. Fixed a missing `roles/run.builder` permission:
    the organisation's newer security defaults didn't give the build
    service account any role, so source deploys failed until it was
    granted.
11. Stored the secrets in Secret Manager.

### 18 December 2026: AI on, redesign, Hindi and voice

1. Switched money from integer paise to **exact rupees** everywhere
   (`NUMERIC(10,2)`, `Decimal`), with
   [`002_amount_in_rupees.sql`](../server/migrations/002_amount_in_rupees.sql)
   for the existing database.
2. Made the server fail gracefully when the AI key is missing (empty form,
   `unknown`, a polite Ask message; no crash).
3. Added the Claude API key (guide [step 10](guide/10-claude-api-key.md)).
   The live accuracy test scored **100%**.
4. Ran an end-to-end test against the live server (now kept as
   [`tool/e2e_test.py`](../tool/e2e_test.py)).
5. Rotated (changed) the database password.
6. **Full UI redesign:** a design system (colour, font and spacing tokens),
   responsive layouts for phones and tablets, and screens split into small
   widgets.
7. Richer Home: charts, budget ring, insight tiles.
8. A Settings screen.
9. Hindi voice input and read-aloud.
10. Better AI notes: the note describes the items, the category comes from
    the items, and the merchant is never invented.
11. Delete on the edit screen.
12. English/Hindi app language, with the AI writing in that language.
13. Reading-order database columns and browsing views
    ([`003_column_order_and_views.sql`](../server/migrations/003_column_order_and_views.sql)).
14. An original app icon and splash screen
    ([`BRANDING.md`](BRANDING.md)).
15. **Voice commands** on Home (`POST /command`).
16. **Speed work:**
    - thinking turned off for the structured AI calls → extraction about 2×
      faster;
    - Cloud Run `--cpu-boost` (extra CPU while starting up);
    - the app warms the server up (`GET /health`) at start, after sign-in,
      and when opening Add, Ask or the voice sheet;
    - the mic finishes sooner after you stop talking.
17. Hindi grammar that matches the assistant's voice gender.
18. Theme simplified to **Light/Dark** only (no "System").

### The working method

- **Contract first.** Any endpoint change starts in `docs/API.md`, then the
  server, then the app. Both sides follow the same document.
- **Small files with "why" comments.** Each file does one thing, and its
  comments explain the reason, not just the what, so you can explain every
  file in an interview.
- **All text in `strings.dart`**, which later made the Hindi switch easy.
- **Tests at every step:** server pytest runs offline with a fake LLM and
  an in-memory SQLite database; a paid live accuracy test runs the real
  model on sample sentences and receipts; Flutter unit, cubit/bloc and
  widget tests; plus a check against the live server.
- **Built with Claude Code as an AI pair programmer.** Several helper
  agents worked in parallel on separate files, and every change was checked
  with `flutter analyze` and the tests before it went to the phone.

---

## 9. Run, test, deploy cheat-sheet

Commands are for Windows PowerShell from the project folder unless a step
says `cd server`. The beginner guide explains each one.

**Run the server locally**

```powershell
cd server
python -m venv .venv                 # once
.venv\Scripts\activate
pip install -r requirements.txt      # once, and after requirements change
uvicorn app.main:app --reload --port 8000
```

Check `http://localhost:8000/health` and `http://localhost:8000/docs`.

**Run the app on your phone (against the laptop server)**

```powershell
adb devices                          # your phone must say "device"
adb reverse tcp:8000 tcp:8000        # again after every reconnect
flutter run
```

**Run the app against Cloud Run**

```powershell
flutter run --dart-define=API_BASE_URL=<your Cloud Run URL>
```

**Server tests**

```powershell
cd server
pytest -q                            # all offline tests (live ones are skipped)
pytest -m live -s                    # real Claude accuracy test; needs LLM_API_KEY; costs a little
```

**App checks and tests**

```powershell
flutter analyze
flutter test
```

**Release APK and install it**

```powershell
flutter build apk --release --dart-define=API_BASE_URL=<your Cloud Run URL>
adb install -r build\app\outputs\flutter-apk\app-release.apk
```

**Deploy the server to Cloud Run** (from `server/`)

Use the line from guide [step 10](guide/10-claude-api-key.md), which passes
**both** secrets. The shorter line in guide
[step 8](guide/08-deploy-cloud-run.md) is for before you have a Claude key.
`--set-secrets` replaces the whole list of secrets, so using the step 8
line now would remove the Claude key from the server.

```powershell
cd server
gcloud run deploy paisapilot-api --source . --allow-unauthenticated --set-secrets "DATABASE_URL=paisapilot-database-url:latest,LLM_API_KEY=paisapilot-llm-api-key:latest" --set-env-vars "FIREBASE_PROJECT_ID=<your-firebase-project-id>,LLM_MODEL=claude-haiku-5-5" --min-instances 0 --max-instances 2 --memory 512Mi --timeout 120 --cpu-boost
```

**Server logs**

```powershell
gcloud run services logs read paisapilot-api --limit 50
```

**Run a migration**

Supabase → SQL Editor → New query → paste the whole file from
`server/migrations/` → Run. Run files in number order; each is safe to run
twice.

**Regenerate the icon and splash**

```powershell
python tool/make_brand_assets.py           # needs Pillow: pip install pillow
dart run flutter_launcher_icons
dart run flutter_native_splash:create
```

---

## 10. Testing

The tests form a **pyramid**: many fast, cheap tests at the bottom, a few
slow, realistic ones at the top.

| Layer | Where | What it covers |
|---|---|---|
| Server unit and API tests | [`server/tests/`](../server/tests/) | Every endpoint through FastAPI's `TestClient`, on in-memory SQLite, with a `FakeLLM` that returns scripted answers ([`conftest.py`](../server/tests/conftest.py)). No network, no Firebase, no cost |
| Live AI accuracy test | [`server/tests/test_extract_live.py`](../server/tests/test_extract_live.py) + [`data/extract_samples.json`](../server/tests/data/extract_samples.json) | Real Claude calls on English, Hindi and Hinglish sentences and receipts; prints `Field accuracy: … = N%`. Skipped unless you run `pytest -m live -s` with a key |
| Flutter unit tests | [`test/core/`](../test/core/), `test/features/*/data/`, `test/features/assistant/domain/` | Money and date formatting, strings, SSE parsing, Dio interceptors, error mapping, warm-up, JSON models, command keyword rules, speech text clean-up |
| Cubit/Bloc tests | `test/features/*/presentation/` | State changes for auth, add/confirm, home, transactions, chat, settings, voice commands (with `bloc_test` and `mocktail` mocks) |
| Widget tests | `test/features/**/screens/`, `test/core/widgets/`, [`presentation_smoke_test.dart`](../test/features/presentation_smoke_test.dart) | Screens render and react to taps: sign-in, Confirm, Home, Settings, the voice sheet, shared widgets |
| No internet and server failures | [`test/scenarios/`](../test/scenarios/) with [`fake_network.dart`](../test/helpers/fake_network.dart) (a real Dio over a fake network that can be switched off or made to return 401/422/429/500/503) | Every screen offline or with a failing server, in English and Hindi: a clear message and Retry, nothing typed is lost, nothing spins forever. Voice commands still work offline through the app's own rules; Settings are fully offline; an expired login refreshes once, then signs out (no loop) |
| End-to-end | [`tool/e2e_test.py`](../tool/e2e_test.py) against the live server: `server\.venv\Scripts\python.exe tool\e2e_test.py <your Cloud Run URL> --ai` | The real app or real HTTP calls through Cloud Run, Firebase, Supabase and Claude |

Server test files by topic: `test_auth.py`, `test_expenses.py`,
`test_summary.py`, `test_extract.py`, `test_command.py`,
`test_agent_chat.py`, `test_agent_tools.py`, `test_language.py`,
`test_llm_client.py`, `test_llm_not_configured.py`, `test_health.py`.

Helpers for Flutter tests: [`test/helpers/`](../test/helpers/) (a fake voice
service and shared sample data).

**CI** ([`.github/workflows/ci.yml`](../.github/workflows/ci.yml)) runs
`flutter analyze`, `flutter test` and `pytest` on every push and pull
request. The live test never runs in CI (there is no key there).

How many tests there are changes often. Run `pytest -q` in `server/` and
`flutter test` in the project folder to see the current counts.

---

## 11. Costs and limits

| Service | Cost | Limits worth knowing |
|---|---|---|
| **Cloud Run** | About ₹0 for a portfolio app: it has a monthly free tier and `--min-instances 0` means no cost while idle | When idle it **sleeps**; the first request after that waits a few seconds (a **cold start**). The app's warm-up and `--cpu-boost` hide most of it. Keeping one instance always on (`--min-instances 1`) costs roughly $7–10 a month. `--max-instances 2` caps the cost if something goes wrong. A ₹500 budget alert is set |
| **Claude API** (`claude-haiku-5-5`) | Prepaid credit. Guide step 10 lists $0.10 per million input tokens and $0.50 per million output tokens; one expense or one question is well under 10 paise | 30 Ask questions per user per day; `/extract` and `/command` each stop after 10 s. Check Anthropic's pricing page for current prices |
| **Supabase** | Free tier | Free projects have storage limits and can be paused after a long time without use; check Supabase's current free-plan rules |
| **Firebase Auth** | Free for email and Google sign-in | — |
| **Google Secret Manager** | Little or nothing for two secrets | — |
| **GitHub** | Free (public repo, Actions CI) | — |

---

## 12. Glossary

| Term | Meaning |
|---|---|
| **API** | The set of URLs (endpoints) the app calls on the server |
| **Endpoint** | One URL + method, e.g. `POST /expenses` |
| **Contract** | The agreed shape of every request and response ([`API.md`](API.md)) |
| **ID token** | A signed, short-lived proof from Firebase of who is signed in. The server checks its signature |
| **Bearer token** | Sending the token in the header `Authorization: Bearer <token>` |
| **uid** | The user's unique id inside the token |
| **Interceptor** | Code Dio runs on every request or error (adds headers, retries on 401) |
| **Dio** | The Flutter HTTP client used for all server calls |
| **Repository** | The one class per feature that talks to the server; screens never call Dio directly |
| **Cubit** | A small state holder: you call methods, it emits new states, the screen rebuilds |
| **Bloc** | Like a Cubit, but driven by named events; used for the chat stream |
| **State** | A snapshot of what a screen should show (loading, loaded, error…) |
| **Equatable** | Makes two states with the same values count as equal, so the UI doesn't rebuild for nothing |
| **go_router** | Flutter package for routes (`/home`, `/confirm`) and redirects |
| **get_it** | A service locator: creates and hands out shared objects (dependency injection, "DI") |
| **FastAPI** | The Python web framework for the server |
| **Pydantic** | Python library that validates data against a schema |
| **Dependency (FastAPI)** | A function FastAPI runs before an endpoint, e.g. the token check |
| **SQLAlchemy** | The Python library the server uses to talk to the database |
| **Migration** | A SQL file that changes the database structure, run in order |
| **RLS** | Row Level Security: Postgres rules about which rows a connection can see |
| **View** | A saved query that looks like a read-only table |
| **Index** | A lookup structure that makes a common query fast |
| **NUMERIC / Decimal** | Exact decimal numbers (no floating-point rounding) |
| **LLM** | Large language model, here Claude |
| **Prompt / system prompt** | The instructions sent to the LLM; the system prompt holds the fixed rules |
| **Structured output** | Asking the LLM to answer in a fixed JSON shape, then validating it |
| **Tool use** | The LLM asks the server to run a named function and gets the result back |
| **Agent** | An LLM loop that can call tools several times before answering |
| **Thinking** | The model reasoning before it answers; off for small JSON tasks, on for the agent |
| **Token (LLM)** | A small piece of text the model reads or writes; pricing is per million tokens |
| **SSE** | Server-Sent Events: many small messages streamed over one HTTP response |
| **Streaming** | Sending the answer piece by piece as it is produced |
| **OCR** | Optical character recognition: reading text from an image (ML Kit) |
| **STT / TTS** | Speech-to-text (listening) and text-to-speech (reading aloud) |
| **Debounce** | Waiting a short pause after typing before acting, to avoid many requests |
| **Cold start** | The delay while a sleeping Cloud Run server starts up |
| **Secret Manager** | Google Cloud's safe store for passwords and keys |
| **Cloud Run** | Google Cloud service that runs a container and scales to zero |
| **Dockerfile** | The recipe for building the server's container image |
| **`adb reverse`** | Makes the phone's `localhost:8000` reach the laptop's port 8000 through USB |
| **`--dart-define`** | Passes a build-time setting (like the server URL) to the Flutter app |
| **CI** | Continuous integration: GitHub runs the checks on every push |
| **Prompt injection** | Text that tries to give the AI new instructions; limited by keeping user text out of the system prompt |

---

## 13. How to explain it in an interview

1. **Contract-first API.** "I wrote the API contract (`docs/API.md`) before
   any code. The Flutter app and the FastAPI server both follow it, so the
   two sides never drift. Every change starts there."
2. **LLM structured output, plus my own validation.** "`/extract` asks Claude
   for a fixed JSON schema, then the server checks every value again: amount
   range, real date not in the future, known category. Bad output gets one
   retry, and after 10 seconds the user just gets an empty form, never a
   stuck spinner. Fields under 0.7 confidence are flagged in amber for the
   user to check. My live test measures field accuracy on real samples."
3. **A read-only agent with tools, streamed.** "Ask PaisaPilot is an agent
   loop: the model can call three fixed, read-only queries, each filtered by
   the user id from the token, for at most 4 steps. It never writes SQL.
   The answer streams to the app over Server-Sent Events, with status
   updates while tools run. The system prompt gives it pre-computed date
   ranges so it never does date maths."
4. **Security from the token down.** "The uid always comes from the verified
   Firebase token, never the body. Every query filters by it; another
   user's expense returns 404. Secrets live in Secret Manager, the app holds
   no keys, and Supabase's public API is blocked with RLS."
5. **Privacy by masking.** "Before any text reaches the AI, long digit runs
   and card numbers are masked, receipts are read on the phone with ML Kit,
   and user text never goes into the system prompt."
6. **Exact money.** "Amounts are `NUMERIC(10,2)` in Postgres and `Decimal` in
   Python, because floats can't hold 0.1 exactly. The app only displays
   amounts; all totals are computed on the server."
7. **Hindi and voice for real users.** "The whole UI switches between English
   and Hindi instantly, and a header tells the AI which language to answer
   in. Voice input and read-aloud default to Hindi, voice commands work in
   Hinglish, and Hindi verbs match the assistant's voice gender."
8. **A testing pyramid with a live eval.** "Offline pytest with a fake LLM
   and SQLite, Flutter unit, Bloc and widget tests, CI on every push, and a
   paid live test that measures the AI's accuracy, which is the number on
   my resume."

Useful follow-up answers to have ready: why Cubits for screens but a Bloc
for chat (stream of server events → named events); why the budget lives on
the phone (a device preference, not money data); why `/extract` always
answers 200 (the user can always type the fields); how cold starts were
reduced (warm-up pings, `--cpu-boost`, thinking off for small calls).
