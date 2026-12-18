# 3 · Run the server and the app on your phone

**Goal:** you sign in on your phone and add your first expense. The AI
parts are switched on later, in [step 10](10-claude-api-key.md).
**Time:** about 20 minutes.

You'll use **two terminals**: one runs the server, the other runs the app.

---

## A. Create the server's secret settings file (`server/.env`)

1. In the terminal (project folder), copy the example file:

   ```powershell
   Copy-Item server\.env.example server\.env
   ```

2. Open it in VS Code:

   ```powershell
   code server\.env
   ```

3. Change it so it looks like this, using **your** values:

   ```ini
   # DATABASE_URL=postgresql://postgres.abcdefghijklmnop:[YOUR-PASSWORD]@aws-0-ap-south-1.pooler.supabase.com:5432/postgres

   LLM_API_KEY=
   LLM_MODEL=claude-haiku-5-5

   FIREBASE_PROJECT_ID=paisapilot-1a2b3
   ```

   - **Put a `#` at the start of the `DATABASE_URL` line.** That turns it
     off, so the server uses a small database file on your laptop for now.
     You switch to Supabase in step 5.
   - **Leave `LLM_API_KEY=` empty** for now. You fill it in at
     [step 10](10-claude-api-key.md).
   - `FIREBASE_PROJECT_ID`: your Project ID from step 2B.
   - No quotes, and no spaces around `=`.

4. Save with `Ctrl+S`.

> `server/.env` is listed in `server/.gitignore`, so Git will never upload
> it. Keep it that way.

## B. Start the server (Terminal 1)

```powershell
cd server
.venv\Scripts\Activate.ps1
uvicorn app.main:app --reload --port 8000
```

- After the second line, the prompt starts with `(.venv)`. That means the
  server's Python packages are active.
- After the third line you should see something like:

  ```
  INFO:     Uvicorn running on http://127.0.0.1:8000 (Press CTRL+C to quit)
  INFO:     Application startup complete.
  ```

**Leave this terminal running.** The server stops if you close it or press
`Ctrl+C`.

✅ **Check:** open these in your PC's browser:

- http://localhost:8000/health shows `{"status":"ok"}`
- http://localhost:8000/docs shows a page listing the API (expenses,
  extract, agent/chat…)

## C. Connect the phone (Terminal 2)

Click the **+** in the terminal panel to open a **second terminal**. It
starts in the project folder.

1. Plug in your phone with a **data** USB cable, unlock it, and allow USB
   debugging if it asks.
2. Check the PC sees it:

   ```powershell
   adb devices
   ```

   You should see a line ending in **`device`**, for example
   `10BFAA02GA00607    device`. If the list is empty or says
   `unauthorized`, see
   [Troubleshooting → Phone not detected](12-troubleshooting.md#phone-not-detected).

3. Link the phone to the server:

   ```powershell
   adb reverse tcp:8000 tcp:8000
   ```

   It prints `8000`. Now when the app on your phone calls
   `127.0.0.1:8000`, the request goes through the USB cable to the server on
   your laptop.

   > ⚠️ **Run `adb reverse` again every time you unplug or reconnect the
   > phone.** If you forget, the app says *"You're offline. Check your
   > connection and try again."*

## D. Run the app (Terminal 2)

```powershell
flutter run
```

- The first build takes a few minutes. Later ones take seconds.
- **iQOO/vivo phones:** watch the phone and tap **Install** if it asks.
- When the app is running, this terminal accepts single-key commands:

  | Key | Does |
  |---|---|
  | `r` | Hot reload: shows your code changes in about a second |
  | `R` | Hot restart: restarts the app from the start |
  | `q` | Quit: stops the app |

> **Only one build at a time.** Don't start `flutter run` or
> `flutter build` in another terminal (or in Android Studio) while one is
> building. Two builds at once break each other's files.

## E. Use it for the first time

1. Tap **Continue with email** → **New here? Create account** → enter any
   email and a password of 6+ characters → **Create account**.
2. **Home** opens: *"No expenses yet. Add your first one with +."*
3. Tap **+** → **Enter manually**. On the **Confirm expense** screen fill
   in: Amount `250`, Merchant `Auto rickshaw`, Category **Transport**. Date
   is already today, and Payment mode is already **UPI**.
4. Tap **Save**. You see *"Saved ₹250 to Transport"* with **Undo**, and the
   expense appears on Home with the month total.

✅ **Check:** in Terminal 1 (the server) you can see lines like:

```
INFO:     127.0.0.1:xxxxx - "POST /expenses HTTP/1.1" 201 Created
INFO:     127.0.0.1:xxxxx - "GET /summary?month=2026-12 HTTP/1.1" 200 OK
```

🎉 **The app works end to end on your phone.**

> **Not working yet, until [step 10](10-claude-api-key.md):** typing
> `250 auto rickshaw` in the **+** box opens an **empty** Confirm form
> instead of a filled one, and the **Ask** tab says *"I couldn't answer
> that right now."* That's expected: the server has no Claude key yet.

---

## Every time you sit down to work

```powershell
# Terminal 1: server
cd server
.venv\Scripts\Activate.ps1
uvicorn app.main:app --reload --port 8000

# Terminal 2: app (phone plugged in)
adb reverse tcp:8000 tcp:8000
flutter run
```

Next: **[4 · Turn on Google sign-in →](04-google-sign-in.md)**
