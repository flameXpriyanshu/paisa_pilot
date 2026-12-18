# PaisaPilot

Type or say “250 auto rickshaw” (or “200 रुपये दाल और तेल”), or snap a
receipt, and PaisaPilot logs the expense for you. Then ask it anything about
your spending, in English or Hindi.

**New here?** [docs/HOW_IT_WORKS.md](docs/HOW_IT_WORKS.md) explains every
part of the project, every flow end to end, and how it was built.

An Android-first AI expense tracker: a Flutter app with Bloc/Cubit, a FastAPI +
PostgreSQL backend, structured LLM extraction, and a tool-calling agent that
streams its answers.

<!-- Add screenshots and the demo GIF here. -->

## Features

- **Add an expense 3 ways:** a quick sentence, a receipt photo (text read
  on the phone with ML Kit), or a manual form. All three end on one Confirm
  screen, where fields the AI was unsure about are outlined in amber.
  The AI writes a note of what was bought (“Dal and oil”), picks the
  category from the items, and asks “Where did you buy it?” instead of
  inventing a shop.
- **Home:** this month's total vs last month, a monthly budget ring, a daily
  bar chart, a category donut, insight tiles and recent expenses.
- **Transactions:** grouped by day, search, category filter, swipe to delete
  with Undo, tap to edit or delete.
- **Ask PaisaPilot:** an AI agent answers questions like “How much did I spend
  on food this month?” using 3 read-only tools, streaming its answer word by
  word, and can read the answer aloud.
- **Voice commands:** tap the mic on Home and say “खाने के लेन-देन दिखाओ”,
  “dark mode” or “बजट 15 हज़ार रखो”. Claude works out the intent; the app
  does it and confirms out loud.
- **English or Hindi:** the whole app, the AI's notes and answers switch
  language, and the assistant's Hindi matches its voice (“बता सकती हूँ”).
- **Light and dark themes**, an original app icon and splash screen.

## Architecture

```
Android phone                          Google Cloud Run                 Services
┌──────────────────────┐   HTTPS +    ┌───────────────────────────┐
│ Flutter app          │  Firebase    │ FastAPI                   │──▶ Firebase Auth (verify token)
│ Cubits + ChatBloc    │──ID token──▶ │ REST API + SSE streaming  │──▶ Supabase Postgres (SQL)
│ go_router, Dio, get_it│             │ Agent loop with 3 tools   │──▶ Claude Haiku 5.5 (LLM)
│ ML Kit OCR on device │              │ Holds every API key       │
└──────────────────────┘              └───────────────────────────┘
```

The app never calls the LLM directly: every AI request goes through FastAPI,
so the API key stays on the server. The agent cannot write SQL; it can only
call three fixed queries, each filtered by the signed-in user's id:

| Tool | Returns |
|---|---|
| `get_spending_summary(start, end, group_by)` | Totals by category, merchant or day |
| `search_expenses(query, category, start, end, limit)` | Up to 20 matching expenses |
| `compare_periods(a_start, a_end, b_start, b_end)` | Totals for two periods and the change |

**State management:** Cubits for screens driven by taps (Auth, Home, Add,
Transactions); a Bloc for the chat, because it reacts to a stream of server
events (`status`, `token`, `expenses`, `done`), each mapped to a named event.

## Tech stack

| Layer | Choice |
|---|---|
| App | Flutter 3.38, Dart 3, Material 3 |
| State | flutter_bloc (Cubit + Bloc), equatable |
| Navigation + DI | go_router, get_it |
| Network | Dio (REST and SSE streaming) |
| On-device ML | google_mlkit_text_recognition |
| Backend | Python, FastAPI, Pydantic, SQLAlchemy |
| Database | PostgreSQL on Supabase |
| Auth | Firebase Auth (Google + email) |
| LLM | Claude Haiku 5.5 via the Anthropic SDK |
| Hosting | Google Cloud Run |
| Tests + CI | bloc_test, mocktail, pytest, GitHub Actions |

## Project layout

```
lib/                 Flutter app (core/ + features/auth, expenses, chat,
                     settings, assistant)
test/                bloc_test and unit tests, mirroring lib/
server/              FastAPI app, SQL migrations, pytest, Dockerfile
tool/                Brand-art generator and the end-to-end API test
docs/HOW_IT_WORKS.md Every part, every flow, and how it was built
docs/API.md          The API contract shared by app and server
docs/SETUP.md        Accounts, keys and run steps (short checklist)
docs/guide/          The same steps for beginners, click by click
.github/workflows/   CI: flutter analyze, flutter test, pytest
```

## Run locally

Full steps, including Firebase and Supabase setup, are in
[docs/SETUP.md](docs/SETUP.md), or click by click in
[docs/guide/](docs/guide/00-START-HERE.md). Short version:

```bash
# Server
cd server
python -m venv .venv && .venv\Scripts\activate
pip install -r requirements.txt
cp .env.example .env        # fill in the keys
uvicorn app.main:app --reload --port 8000

# App (phone on USB with debugging on; adb reverse sends the phone's
# localhost:8000 to this computer, so the default API URL just works)
flutter pub get
adb reverse tcp:8000 tcp:8000
flutter run
```

Tests:

```bash
flutter analyze && flutter test
cd server && pytest            # pytest -m live runs real LLM accuracy checks
```

## Future work

- Bank SMS import with native Kotlin, and a home-screen widget
- Unusual-spend alerts and push notifications
- Offline mode with a local database that syncs
- Agent actions that change data, behind a confirm step
