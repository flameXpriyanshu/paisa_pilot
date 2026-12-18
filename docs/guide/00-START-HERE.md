# Start here: your step-by-step guide

The code for PaisaPilot is already written and tested. What's left needs
**your** accounts, keys and phone, so only you can do it. This guide walks you
through every click and every command, in order. You don't need to know
anything beforehand.

Do the steps **in order**. Each one ends with a **✅ Check** so you know it
worked before you move on. If something goes wrong, look in
[12 · Troubleshooting](12-troubleshooting.md).

---

## The steps

| # | Step | Time | What you get |
|---|---|---|---|
| 1 | [Install the tools](01-install-tools.md) | 10 min | Firebase tools on your PC |
| 2 | [Set up Firebase](02-firebase-setup.md) | 20 min | Sign-in works |
| 3 | [Run the server and the app](03-run-server-and-app.md) | 20 min | **The app works on your phone** 🎉 |
| 4 | [Turn on Google sign-in](04-google-sign-in.md) | 15 min | "Continue with Google" works |
| 5 | [Set up the Supabase database](05-supabase-database.md) | 20 min | Expenses saved in a real database |
| 6 | [Test everything](06-test-everything.md) | 30 min | Every screen checked |
| 7 | [Put the code on GitHub](07-github.md) | 20 min | Public repo with green CI |
| 8 | [Put the server online (Cloud Run)](08-deploy-cloud-run.md) | 45 min | App works without your laptop |
| 9 | [Build the release APK](09-release-apk.md) | 30 min | An APK anyone can install |
| 10 | [Turn on the AI (Claude API key)](10-claude-api-key.md) | 30 min | AI fill-in and Ask work; your accuracy number |
| 11 | [Demo, screenshots, resume](11-demo-and-resume.md) | 1–2 h | Portfolio ready |
| 12 | [Troubleshooting](12-troubleshooting.md) | — | Fixes for common errors |

After step 3 you have a working app on your phone. Steps 4–9 make it
complete and public.

> **The AI comes last (step 10).** Until then everything works except the
> AI parts: typing "250 auto" or scanning a receipt opens an **empty**
> Confirm form that you fill in yourself, and the **Ask** tab replies *"I
> couldn't answer that right now."* That's expected. Step 10 switches the
> AI on, on your laptop and online.

### Your progress (tick as you go)

- [ ] 1 Tools installed
- [ ] 2 Firebase connected
- [ ] 3 App running on phone
- [ ] 4 Google sign-in works
- [ ] 5 Supabase connected
- [ ] 6 All tests pass, every screen checked
- [ ] 7 Code on GitHub, CI green
- [ ] 8 Server on Cloud Run, URL: ______________________
- [ ] 9 Release APK on GitHub
- [ ] 10 AI on; accuracy number written down: ____ %
- [ ] 11 Demo video + screenshots + resume updated

---

## How the pieces fit together

```
   Your phone (Flutter app)
        │   1. sign in  ───────────────►  Firebase Auth (Google)
        │                                   gives the app an "ID token"
        │
        │   2. every request + ID token
        ▼
   FastAPI server (Python, in server/)
        │   checks the token with Firebase, so it knows who you are
        │
        ├──►  Supabase (PostgreSQL database)   stores the expenses
        │
        └──►  Claude API (Anthropic)           reads "250 auto" → ₹250, Transport
                                               answers "Food spend this month?"
```

- The **app** never talks to Claude or the database directly. Everything goes
  through **your server**, so your secret keys stay on the server.
- While developing, the server runs **on your laptop** (step 3). In step 8 you
  put it **online** on Google Cloud Run.

---

## How to run commands (read this once)

Most steps say "run this in the terminal". The terminal is the text window
at the bottom of VS Code.

1. Open the project in VS Code: **File → Open Folder…** →
   `C:\Visio Apps Projects\PaisaPilot\paisa_pilot` → **Select Folder**.
2. Open a terminal: **Terminal → New Terminal** (or press `` Ctrl+` ``).
3. The line where you type looks like this:

   ```
   PS C:\Visio Apps Projects\PaisaPilot\paisa_pilot>
   ```

   That means you are in the **project folder**. Commands in this guide
   start from here unless the step says otherwise.
4. Copy one command from the guide, click in the terminal, paste it
   (`Ctrl+V` or right-click), and press **Enter**. Run commands **one line at
   a time** and wait for each one to finish. You know it has finished when
   the `PS C:\…>` line comes back.
5. To **stop** something that keeps running, such as the server, click in
   that terminal and press `Ctrl+C`.
6. To open a **second terminal** next to the first, click the **+** at the
   top right of the terminal panel. You'll need two terminals: one for the
   server and one for the app.

Lines starting with `#` in the guide are comments. You don't type them.

Text in `<angle brackets>`, like `<your-project-id>`, is a placeholder.
Replace the whole thing, brackets included, with your own value.

---

## Accounts you'll create

| Service | What it does here | Cost |
|---|---|---|
| Google account (you have one) | Firebase + Google Cloud | — |
| [Firebase](https://console.firebase.google.com) | Sign-in (email and Google) | Free |
| [Anthropic Console](https://console.anthropic.com) | Claude API key for the AI | Prepaid; a few dollars lasts the whole project |
| [Supabase](https://supabase.com) | PostgreSQL database | Free |
| [GitHub](https://github.com) | Hosts your code, runs tests (CI) | Free |
| [Google Cloud](https://console.cloud.google.com) | Runs the server online | Needs a card; about ₹0 with the settings in step 8 |

---

## Keep your secrets safe

You will collect a few **secret** values: the Claude API key, the database
password and the database URL.

- Keep them in one private place, like a password manager or a private note
  on your phone. **Not** in a file inside the project folder (except
  `server/.env`, which is set up to never be uploaded).
- Never paste them into GitHub, a chat, a screenshot or the app's code.
- If a secret leaks, delete it in that service's website and create a new
  one.

These are **not** secret, and it's fine for them to be in the code: the
Firebase project ID, `lib/firebase_options.dart`,
`android/app/google-services.json`, and the Google Web client ID.

---

## Words you'll see

| Word | Meaning |
|---|---|
| **Terminal** | The text window where you type commands |
| **Server / backend** | The Python program in `server/` that the app talks to |
| **API** | The list of addresses the server answers, like `/expenses` |
| **API key** | A secret password that lets your server use Claude |
| **`.env` file** | A file with the server's secret settings (`server/.env`) |
| **Database** | Where expenses are stored (Supabase PostgreSQL) |
| **adb** | Android's tool for talking to your phone over USB |
| **APK** | The Android app file you can install on any phone |
| **Git / GitHub** | Git saves versions of your code; GitHub stores them online |
| **Commit / push** | Commit = save a version; push = upload it to GitHub |
| **CI** | GitHub automatically runs the tests on every push |
| **Deploy** | Put the server online |

Next: **[1 · Install the tools →](01-install-tools.md)**
