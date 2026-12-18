# PaisaPilot

An AI expense tracker for Android, in English and Hindi. Type or say
“250 auto rickshaw” (or “200 रुपये दाल और तेल”), or snap a receipt, and
PaisaPilot logs the expense. Then ask it anything about your spending.

| Home | Charts | Transactions | Add an expense |
|:---:|:---:|:---:|:---:|
| <img src="docs/screenshots/home.png" width="200" alt="Home: month total, budget and insights"> | <img src="docs/screenshots/charts.png" width="200" alt="Daily bar chart and category donut"> | <img src="docs/screenshots/transactions.png" width="200" alt="Transactions grouped by day"> | <img src="docs/screenshots/add_expense.png" width="200" alt="Add an expense by typing a sentence"> |

## Download

**Android app:** [PaisaPilot-v1.0.0.apk](https://github.com/flameXpriyanshu/paisa_pilot/releases/latest)
from the Releases page (Android 7.0 or newer).

1. Open the link on your Android phone and download the APK.
2. Open it and allow **Install unknown apps** when Android asks (the app is
   not on the Play Store yet).
3. Sign in with Google or email and add your first expense.

The APK uses the hosted demo server. Each account can ask the AI 30
questions a day.

## Features

- **Add an expense 3 ways:** a quick sentence, a receipt photo (text read on
  the phone with ML Kit), or a manual form. All three end on one Confirm
  screen; fields the AI was unsure about are outlined in amber.
- **Home:** this month's total vs last month, a monthly budget ring, a daily
  bar chart, a category donut, insight tiles and recent expenses.
- **Transactions:** grouped by day, search, category filter, swipe to delete
  with Undo, tap to edit.
- **Ask PaisaPilot:** an AI agent answers questions like “How much did I
  spend on food this month?” with 3 read-only tools, streams its answer word
  by word, and can read it aloud.
- **Voice commands:** tap the mic on Home and say “show food transactions”,
  “dark mode” or “बजट 15 हज़ार रखो”; the app does it and confirms out loud.
- **English or Hindi:** the whole app, the AI's notes and answers switch
  language, and the assistant's Hindi matches its voice: female (“बता सकती
  हूँ”) or male (“बता सकता हूँ”).
- **Light and dark themes.**

## Architecture

```
Android phone                          Google Cloud Run                 Services
┌──────────────────────┐   HTTPS +    ┌───────────────────────────┐
│ Flutter app          │  Firebase    │ FastAPI                   │──▶ Firebase Auth (verify token)
│ Cubits + ChatBloc    │──ID token──▶ │ REST API + SSE streaming  │──▶ PostgreSQL (Supabase)
│ go_router, Dio       │              │ Agent loop with 3 tools   │──▶ Claude Haiku 5.5 (LLM)
│ ML Kit OCR on device │              │ Holds every API key       │
└──────────────────────┘              └───────────────────────────┘
```

- The app never calls the LLM directly. Every AI request goes through
  FastAPI, so the API key stays on the server.
- The agent cannot write SQL. It can only call three fixed, read-only
  queries, each filtered by the signed-in user's id:
  `get_spending_summary`, `search_expenses` and `compare_periods`.
- Card numbers and long digit runs are masked before any text reaches the
  LLM.

## Tech stack and versions

**Tools**

| Tool | Version |
|---|---|
| Flutter | 3.38.7 (stable) |
| Dart | 3.10.7 |
| Android | minSdk 24, targetSdk 36 |
| Java (for Gradle) | 17 |
| Python | 3.12 or newer |
| PostgreSQL | Supabase (Postgres 15+) |
| LLM | Claude Haiku 5.5 (`claude-haiku-5-5`), Anthropic API |
| Auth | Firebase Authentication (Google and email sign-in) |
| Hosting | Google Cloud Run (Docker, `python:3.12-slim`) |
| CI | GitHub Actions |

**Flutter packages**

| Package | Version | Used for |
|---|---|---|
| flutter_bloc | 9.1.2 | State management (Cubit + Bloc) |
| equatable | 3.0.0 | Value equality for states |
| go_router | 17.5.0 | Navigation |
| get_it | 9.3.0 | Dependency injection |
| dio | 5.11.1 | REST calls and SSE streaming |
| firebase_core | 5.1.0 | Firebase setup |
| firebase_auth | 7.0.1 | Sign-in |
| google_sign_in | 7.2.0 | Google sign-in |
| google_mlkit_text_recognition | 0.16.0 | Reading receipts on the phone |
| image_picker | 1.2.3 | Camera and gallery |
| speech_to_text | 7.4.0 | Voice input |
| flutter_tts | 4.2.5 | Reading answers aloud |
| fl_chart | 1.3.2 | Charts |
| google_fonts | 8.2.1 | Plus Jakarta Sans and Inter |
| intl / flutter_localizations | 0.20.2 / SDK | English and Hindi |
| shared_preferences | 2.5.5 | Settings |
| package_info_plus | 10.2.2 | App version in Settings |
| shimmer | 3.0.0 | Loading placeholders |
| bloc_test, mocktail | 10.0.1, 1.0.5 | Tests |
| flutter_lints | 6.0.0 | Lint rules |
| flutter_launcher_icons, flutter_native_splash | 0.14.4, 2.4.7 | App icon and splash |

**Server packages** (`server/requirements.txt`)

| Package | Version |
|---|---|
| fastapi | 0.168 |
| uvicorn | 0.58 |
| pydantic / pydantic-settings | 2.14 / 2.16 |
| SQLAlchemy | 2.1 |
| psycopg (v3) | 3.3 |
| firebase-admin | 7.8 |
| anthropic | 2.22 |
| pytest, httpx | 9.2, 0.28 |

## What you need to run it

- Flutter 3.38+ with the Android SDK, and an Android phone (USB debugging on)
  or emulator
- Python 3.12+
- A **Firebase** project with Authentication (Google and Email/Password)
  turned on
- A **PostgreSQL** database (a free Supabase project works)
- An **Anthropic API key** from https://console.anthropic.com

No keys are in this repository. You create your own:

| File | How to create it |
|---|---|
| `server/.env` | Copy `server/.env.example` and fill in `DATABASE_URL`, `LLM_API_KEY`, `LLM_MODEL`, `FIREBASE_PROJECT_ID` |
| `lib/firebase_options.dart` and `android/app/google-services.json` | `dart pub global activate flutterfire_cli` then `flutterfire configure --platforms=android` |

## Run it

**1. Database.** Run the SQL files in `server/migrations/` in order
(`001`, `002`, `003`) in your database's SQL editor.

**2. Server.**

```bash
cd server
python -m venv .venv
.venv\Scripts\activate            # macOS/Linux: source .venv/bin/activate
pip install -r requirements.txt
copy .env.example .env            # macOS/Linux: cp; then fill in the values
uvicorn app.main:app --reload --port 8000
```

**3. App** (phone connected over USB):

```bash
flutter pub get
adb reverse tcp:8000 tcp:8000     # the phone's localhost:8000 reaches the server
flutter run
```

To use a deployed server instead:
`flutter run --dart-define=API_BASE_URL=https://your-server-url`.
A release APK: `flutter build apk --release --dart-define=API_BASE_URL=https://your-server-url`.

## Tests

```bash
flutter analyze
flutter test                      # app: Bloc/Cubit, widgets, offline cases
cd server && pytest               # server: API, agent tools, security
pytest -m live                    # optional: real LLM accuracy checks (needs a key)
```

## Project structure

```
paisa_pilot/
├── lib/                          Flutter app
│   ├── main.dart                 Start-up: Firebase, DI, theme, language
│   ├── core/
│   │   ├── di/                   get_it registrations
│   │   ├── network/              Dio client, auth + language interceptors, SSE
│   │   ├── router/               go_router routes and bottom navigation
│   │   ├── theme/                Light and dark themes
│   │   ├── voice/                Speech-to-text, text-to-speech
│   │   ├── widgets/              Shared widgets
│   │   └── strings.dart          Every UI text, in English and Hindi
│   └── features/                 One folder per feature
│       ├── auth/                 Sign-in
│       ├── expenses/             Home, add, confirm, transactions
│       ├── chat/                 Ask PaisaPilot (streaming agent)
│       ├── assistant/            Voice commands on Home
│       └── settings/             Theme, language, voice, budget
│           ├── data/             API calls and local storage
│           ├── domain/           Models and rules (where needed)
│           └── presentation/     Cubits/Blocs, screens, widgets
├── test/                         App tests, mirroring lib/
├── server/
│   ├── app/
│   │   ├── routers/              HTTP endpoints
│   │   ├── schemas/              Pydantic request and response models
│   │   ├── services/             Business logic, agent loop, agent tools
│   │   ├── llm/                  Claude client
│   │   ├── models.py             SQLAlchemy tables
│   │   └── messages.py           User-facing messages, English and Hindi
│   ├── migrations/               SQL, run in order
│   ├── tests/                    pytest
│   └── Dockerfile                Cloud Run image
├── docs/
│   ├── API.md                    The API contract between app and server
│   ├── HOW_IT_WORKS.md           Every part and every flow, explained
│   └── SETUP.md                  Accounts, keys and run steps
├── tool/                         End-to-end API test, Firebase config template
└── .github/workflows/ci.yml      flutter analyze, flutter test, pytest
```

## Adding a feature

1. **Contract first:** describe the new endpoint in `docs/API.md`.
2. **Server:** a Pydantic model in `server/app/schemas/`, the logic in
   `server/app/services/`, the route in `server/app/routers/`, and tests in
   `server/tests/`. Every query filters by the signed-in user's id.
3. **App:** a folder in `lib/features/<name>/` with `data/` and
   `presentation/`; register it in `lib/core/di/`, add its route in
   `lib/core/router/`, and its texts (English and Hindi) in
   `lib/core/strings.dart`.
4. **Check:** `flutter analyze`, `flutter test` and `pytest` must pass. CI
   runs them on every push.
