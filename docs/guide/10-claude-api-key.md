# 10 · Turn on the AI (Claude API key)

**Goal:** typing "250 auto rickshaw" fills in the expense, receipts are
read, the **Ask** tab answers, and you have your **accuracy number** for the
resume.
**Time:** about 30 minutes.

The server uses Claude (model **Claude Haiku 5.5**) for two jobs:

- turning "250 auto" or a receipt photo into amount, merchant, category and
  date
- answering questions like "Food spend this month"

The API key is how Anthropic knows those requests come from you. It's a
**secret**: it lives only in `server/.env` on your laptop and in Google
Secret Manager. Never in the app, never on GitHub. That's why the APK you
already built doesn't change: only the server gets the key.

---

## A. Create an Anthropic Console account

1. Open https://console.anthropic.com.
2. Sign up with your email or Google account and confirm your email. It may
   also ask for a phone number.

> This is a separate account from claude.ai (the chat website). API keys
> come from **console.anthropic.com**.

## B. Add credit

The API is prepaid: you add credit, and each request uses a tiny bit.

1. In the Console, open **Settings → Billing**. It may be under your
   organization name.
2. Add a card and buy the **smallest amount of credit it offers**. Indian
   cards need *international/online transactions* enabled.
3. Optional but smart: in **Settings → Limits**, set a low **monthly spend
   limit**.

**How much does it cost?** Claude Haiku 5.5 costs $0.10 per million input
tokens and $0.50 per million output tokens. One expense or one question is
usually well under 10 paise. A few dollars covers this whole project,
including testing and the demo.

## C. Create the key

1. Open **Settings → API keys** → **Create key**.
2. Name it `paisapilot-server` → **Create**.
3. **Copy the key now.** It starts with `sk-ant-` and is shown **only
   once**.
4. Paste it into your private notes.

> **Lost it?** Delete that key in **Settings → API keys** and create a new
> one. **Leaked it** (pushed to GitHub, posted in a screenshot)? Delete it
> **immediately** and create a new one.

## D. Turn the AI on, on your laptop

1. Open `server/.env` (`code server\.env`) and put the key after
   `LLM_API_KEY=`, with no quotes and no spaces:

   ```ini
   LLM_API_KEY=sk-ant-api03-your-real-key-here
   ```

2. Save (`Ctrl+S`).
3. Restart the local server: in Terminal 1 press `Ctrl+C`, then:

   ```powershell
   uvicorn app.main:app --reload --port 8000
   ```

4. Run the app against the laptop (Terminal 2):

   ```powershell
   adb reverse tcp:8000 tcp:8000
   flutter run
   ```

## E. Try the AI features on your phone

| # | Do this | You should see |
|---|---|---|
| 1 | **+** → type `250 auto rickshaw` → **Send** | *"Filling in details…"*, then Confirm already filled: ₹250, Auto rickshaw, **Transport**, today |
| 2 | **Save** | *"Saved ₹250 to Transport"* with **Undo** |
| 3 | **+** → type `Swiggy 450 upi` | Food, ₹450, UPI |
| 4 | **+** → type `paid 1200 electricity bill by card yesterday` | Bills, ₹1,200, Card, **yesterday's** date |
| 5 | Type vague lines like `300 yesterday maybe` | Fields the AI is unsure about get an amber **"Check this"** outline (not every time) |
| 6 | **+** → **Scan receipt** → **Take a photo** of a printed bill | Confirm filled from the receipt, with a **Receipt** thumbnail you can tap to zoom |
| 7 | **Ask** tab → tap **Food spend this month** | Status line, then the answer word by word, plus matching expenses you can tap |
| 8 | Ask **Compare with last month** | An answer comparing the two months |
| 9 | Ask **Biggest expense last week** | The biggest expense, with the expense row |
| 10 | Ask something off-topic, like *"write a poem"* | *"I can only help with your expenses."* |

✅ **Check:** rows 1, 6 and 7 work. In Terminal 1 you see
`"POST /extract HTTP/1.1" 200 OK` and `"POST /agent/chat HTTP/1.1" 200 OK`.

## F. Measure the AI's accuracy for your resume (2 minutes, a few paise)

This runs 10 sample expenses (typed sentences and receipt texts) through the
real Claude model and checks each field against the right answer. Use a
terminal where the server is **not** running:

```powershell
cd server
.venv\Scripts\Activate.ps1
pytest -m live -s
cd ..
```

Near the end it prints a line like:

```
Field accuracy: 37/39 = 95%
```

✅ **Write this percentage in your progress list** (in
[00-START-HERE](00-START-HERE.md)). It's the **`[X]%`** in your resume line,
and a real, repeatable number you can explain in interviews: *"I built a
10-sample test set and measured field-level accuracy."*

## G. Turn the AI on in the online server (Cloud Run)

1. **Store the key:** Cloud console → **Secret Manager** → **Create
   secret** → **Name:** `paisapilot-llm-api-key` → **Secret value:** paste
   your Claude key (no spaces, no empty line) → **Create secret**.
2. **Let Cloud Run read it.** In the VS Code terminal, one line at a time:

   ```powershell
   $projectNumber = gcloud projects describe (gcloud config get-value project) --format="value(projectNumber)"
   gcloud secrets add-iam-policy-binding paisapilot-llm-api-key --member="serviceAccount:${projectNumber}-compute@developer.gserviceaccount.com" --role="roles/secretmanager.secretAccessor"
   ```

3. **Deploy again with both secrets.** This is one long line; put in your
   Firebase project ID:

   ```powershell
   cd server
   gcloud run deploy paisapilot-api --source . --allow-unauthenticated --set-secrets "DATABASE_URL=paisapilot-database-url:latest,LLM_API_KEY=paisapilot-llm-api-key:latest" --set-env-vars "FIREBASE_PROJECT_ID=<your-firebase-project-id>,LLM_MODEL=claude-haiku-5-5" --min-instances 0 --max-instances 2 --memory 512Mi --timeout 120 --cpu-boost
   cd ..
   ```

   **From now on, this is your deploy command** whenever you update the
   server.

✅ **Check:** open the **release APK** on your phone (no laptop, mobile
data) → **+** → type `250 auto rickshaw` → the form fills in. Then **Ask** →
**Food spend this month** answers.

🎉 **Everything is on.** Next: **[11 · Demo, screenshots, resume →](11-demo-and-resume.md)**
