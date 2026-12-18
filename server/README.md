# PaisaPilot API (FastAPI)

The backend for PaisaPilot Lite. It verifies Firebase sign-ins, stores
expenses in Postgres (Supabase), fills in expenses with an LLM, and runs the
Ask PaisaPilot agent. The app never calls the LLM directly: every key lives
here. The full contract is in [../docs/API.md](../docs/API.md).

## Folder tour

```
app/
  main.py            builds the FastAPI app, registers routers and error handlers
  config.py          settings from environment variables / .env
  db.py              SQLAlchemy engine and sessions
  auth.py            Firebase ID token -> uid (a FastAPI dependency)
  models.py          tables: expenses, agent_usage
  errors.py          one error format: {"error": {"code", "message", "field"}}
  messages.py        every user-facing message (matches the app's strings)
  money.py           exact Decimal rupees: rounding, JSON numbers, Indian digit grouping
  timeutil.py        "today", months and "last week" in India time
  language.py        X-App-Language (en/hi) and X-Voice-Gender (female/male) headers
  schemas/           request/response shapes with validation rules
  routers/           thin HTTP endpoints, one file per feature
  services/          the logic: expense queries, extraction, agent loop, tools, daily limit
    command.py       POST /command: a voice or typed command -> one of 10 app actions
                     (prompt, LLM call, checks; schemas/command.py, routers/command.py)
  llm/client.py      LLMClient: the only file that talks to the LLM provider
migrations/                run in Supabase, in number order (each is safe to re-run)
  001_init.sql             tables, indexes, Row Level Security, browsing views
  002_amount_in_rupees.sql  older databases only: paise integer -> rupees decimal
  003_column_order_and_views.sql  older databases only: reading-order columns + views
tests/                    pytest suite (SQLite + a fake LLM, no network)
```

## Run locally

Needs Python 3.12+.

```bash
cd server
python -m venv .venv
source .venv/bin/activate          # Windows (Git Bash): source .venv/Scripts/activate
                                   # Windows (PowerShell): .venv\Scripts\Activate.ps1
pip install -r requirements.txt
cp .env.example .env               # then fill in the values
```

1. **Database.** In Supabase: SQL Editor -> New query -> paste
   `migrations/001_init.sql` -> Run. Put the "Session pooler" connection string
   in `DATABASE_URL`. (For a quick try without Supabase, delete the
   `DATABASE_URL` line: the server then uses a local SQLite file and creates
   the tables itself.)
2. **LLM key.** Create a key at console.anthropic.com and put it in
   `LLM_API_KEY`. The model is Claude Haiku 5.5 (`claude-haiku-5-5`), fast and
   cheap: one extraction or chat answer costs a fraction of a paisa.
3. **Firebase.** Put your Firebase project id in `FIREBASE_PROJECT_ID`. No
   service-account file is needed: verifying ID tokens only uses Google's
   public keys.

Start the server:

```bash
uvicorn app.main:app --reload --host 0.0.0.0 --port 8000
```

- http://localhost:8000/health -> `{"status": "ok"}`
- http://localhost:8000/docs -> interactive API docs
- From a phone or emulator connected with adb: run
  `adb reverse tcp:8000 tcp:8000` and the app reaches the server at its
  default `http://127.0.0.1:8000`.

## Tests

```bash
pytest              # all offline tests: SQLite in memory, fake LLM, no Firebase
pytest -m live -s   # the extraction samples (English, Hindi, Hinglish) against the real LLM (needs LLM_API_KEY)
```

The live run prints a field accuracy like `Field accuracy: 31/33 = 94%`.
That is the number to put in the resume line ("auto-filling expense fields at
[X]% accuracy").

## Deploy

See [deploy.md](deploy.md) (Cloud Run + Secret Manager).

## Design notes worth knowing for interviews

- **The uid comes from the token, never the body.** `auth.get_current_uid`
  verifies the Firebase ID token's signature; every query's first filter is
  `user_id == uid`. Another user's expense id returns 404, not 403.
- **Money is exact decimal rupees.** `0.1 + 0.2 != 0.3` in floating point, so
  the column is `NUMERIC(10,2)` and the server does all money maths with
  Python `Decimal`. JSON carries plain numbers (`350`, `450.5`); a request
  amount must be ₹1 to ₹10,00,000 with at most 2 decimals (`450.555` is
  rejected, not rounded).
- **Validation happens twice.** The app checks for instant feedback; Pydantic
  checks again because the server must never trust the client.
- **Structured output.** `/extract` asks the model for a fixed JSON schema,
  validates it with Pydantic, then range-checks each value. Invalid output is
  retried once; after 10 seconds the app gets empty fields instead of a spinner.
  `/command` works the same way. Thinking is off for these small JSON calls
  (faster); the agent keeps adaptive thinking.
- **The agent never writes SQL.** It can only call 3 tools; each runs a fixed
  query scoped to the uid, with arguments validated first. Max 4 tool steps.
- **Streaming.** `/agent/chat` returns Server-Sent Events (`status`, `token`,
  `expenses`, `done`, `error`). The stream opens its own DB session because it
  keeps running after the endpoint function returns.
- **Hindi and Hinglish.** `/extract` reads English, Hindi and Hinglish
  ("डेढ़ सौ की चाय" is ₹150) and keeps merchants in English letters. The
  `X-App-Language` header (`en`/`hi`) sets the language of `/extract` notes
  and agent answers; agent answers are plain sentences so text-to-speech
  can read them aloud. `X-Voice-Gender` (`female`/`male`) makes Hindi answers
  use the matching verb forms ("बता सकती हूँ" in a female voice).
- **Charts from one query.** `/summary`'s `daily` rows come from one
  `GROUP BY spent_at` query; Python fills the days without expenses with 0.
- **One file per provider.** `llm/client.py` is the only file importing the
  Anthropic SDK; switching to Gemini means rewriting that file only.
