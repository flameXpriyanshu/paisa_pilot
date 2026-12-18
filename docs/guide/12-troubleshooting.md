# 12 · Troubleshooting

Find the message you see, then follow the fix. If nothing here helps, copy
the **exact** error text (the red lines in the terminal) and ask Claude
Code. Never paste secrets (`sk-ant-…`, database URL) into a chat.

**Where to look for errors:**

| Problem shows up in… | Look at… |
|---|---|
| The app on the phone | **Terminal 1 (server)** for red `Traceback` lines, then Terminal 2 (`flutter run`) |
| A build | The terminal where you ran `flutter run` / `flutter build`; the real error is under **"What went wrong"** |
| The online server | `gcloud run services logs read paisapilot-api --limit 50` |

---

## Phone not detected

`adb devices` should show your phone as **`device`**.

1. **Turn on USB debugging.** Phone **Settings → About phone** → tap **Build
   number** 7 times ("You are now a developer"). Then **Settings → System →
   Developer options** → turn on **USB debugging**.
2. **Allow this computer.** Unlock the phone after plugging in, and tap
   **Allow** on *"Allow USB debugging?"* (tick *Always allow*). If
   `adb devices` says **`unauthorized`**, unplug, plug in again and look for
   that prompt.
3. **Cable and port.** Many cables only charge. If Windows Device Manager
   shows **"Unknown USB Device (Device Descriptor Request Failed)"**, it's
   the cable or port. Try another cable and a USB port directly on the
   laptop, not a hub.
4. **USB mode.** Pull down the notification shade → tap the **USB**
   notification → **File transfer**.
5. **iQOO / vivo / Xiaomi:** in Developer options also turn on **Install via
   USB** and **USB debugging (Security settings)** if you see them, and tap
   **Install** on the phone during `flutter run`.
6. **Driver:** Samsung, Xiaomi, Oppo/Realme and vivo may need their Windows
   USB driver from the maker's website.
7. **No working cable? Use Wi-Fi** (Android 11+, phone and laptop on the
   same Wi-Fi): Developer options → **Wireless debugging** → turn on → **Pair
   device with pairing code**, then on the laptop:

   ```powershell
   adb pair <ip>:<pairing-port>
   adb connect <ip>:<port>
   adb reverse tcp:8000 tcp:8000
   ```

   For `adb pair`, type the 6-digit code when asked. For `adb connect`, use
   the IP and port shown on the main Wireless debugging screen, which is a
   different port from pairing.

Check with `flutter devices`: your phone appears by name (e.g. `I2221`).

---

## Messages in the app

### "Firebase isn't set up yet…"
You haven't connected Firebase. Do [step 2E](02-firebase-setup.md#e-connect-the-flutter-app-to-your-firebase-project).

### "You're offline. Check your connection and try again."
The app can't reach the server.
- **Local server:** is Terminal 1 running uvicorn? Does
  http://localhost:8000/health work in your PC's browser? Then run
  **`adb reverse tcp:8000 tcp:8000`** again. You must redo it after every
  reconnect.
- **Release APK:** did you build with
  `--dart-define=API_BASE_URL=https://…`? See
  [step 9A](09-release-apk.md#a-build-it).

### "Please sign in again." (right after signing in)
The server rejects your sign-in token. Usually **`FIREBASE_PROJECT_ID`** in
`server/.env` (or in the Cloud Run deploy command) doesn't match your
Firebase **Project ID**. Fix it, save, and restart the server (`Ctrl+C`,
then `uvicorn …` again).

### "Sign-in didn't work. Please try again." (Google)
See the checklist at the end of [step 4](04-google-sign-in.md).

### "Something went wrong on our side. Please try again."
The server crashed on that request. Look at **Terminal 1** for the red
error. Common causes:
- **Supabase paused** → Supabase dashboard → **Restore project**.
- **Wrong `DATABASE_URL`** → see *Database errors* below.

### Typed expense opens an *empty* Confirm form
**Before step 10 this is normal**: the server has no Claude key yet. After
step 10 it means the AI call failed, so the app lets you type the fields
yourself. Check:
- `LLM_API_KEY` in `server/.env` is correct (starts with `sk-ant-`, no
  spaces or quotes).
- You have **credit**: console.anthropic.com → Billing.
- Terminal 1 shows the exact reason.

### Ask: "I couldn't answer that right now." + Retry
**Before step 10 this is normal.** After step 10: same causes as above (key
or credit). Tap **Retry** after fixing.

### "You've used today's 30 questions. Try again tomorrow."
That's the daily limit working. It resets at midnight India time. For
testing, add `DAILY_QUESTION_LIMIT=100` to `server/.env` and restart the
server.

---

## Terminal / tool errors

### "running scripts is disabled on this system"
PowerShell is blocking scripts like `Activate.ps1` or `firebase`. Run once:

```powershell
Set-ExecutionPolicy -Scope CurrentUser RemoteSigned
```

Type `Y` and press Enter, then try again.

### "uvicorn is not recognized" or "No module named fastapi"
The server's Python environment isn't active. In the `server` folder run
`.venv\Scripts\Activate.ps1` first. The prompt should start with
`(.venv)`. Or skip activation:

```powershell
.venv\Scripts\python -m uvicorn app.main:app --reload --port 8000
```

### "flutterfire is not recognized"
Use the full form: `dart pub global run flutterfire_cli:flutterfire configure --platforms=android`.

### "firebase is not recognized"
Close and reopen VS Code. If it still fails, run
`npm install -g firebase-tools` again.

### "[WinError 10013] An attempt was made to access a socket…" or "[Errno 10048] … address already in use" (port 8000)
Another server is already using port 8000: in another terminal, or one
Claude Code started for you. Use that one, or stop it (`Ctrl+C` in its
terminal, or ask Claude to stop the one it started). To see what's using
the port:

```powershell
Get-NetTCPConnection -LocalPort 8000 -State Listen | Select-Object OwningProcess
```

---

## Build errors

### Kotlin: "Module was compiled with an incompatible version of Kotlin… expected version is 2.2.0"
Already fixed: `android/settings.gradle.kts` uses Kotlin **2.4.21**. If a
future package update shows this again with a higher number, raise the
version on the `org.jetbrains.kotlin.android` line to the newest version
that matches.

### "mergeDebugNativeLibs … NoSuchFileException"
Two builds ran at the same time and broke each other's files. Make sure
nothing else is building, then:

```powershell
flutter clean
flutter run
```

### Stuck on "Running Gradle task 'assembleDebug'…" for a long time
- The **first** build can take 5–25 minutes (it downloads a lot). Later
  builds take under a minute.
- **Only one build at a time**: close other `flutter run` terminals and
  Android Studio builds.
- Stuck for more than 30 minutes? Press `Ctrl+C`, then:

  ```powershell
  cd android
  .\gradlew --stop
  cd ..
  flutter run
  ```

### "Warning: SDK processing. This version only understands SDK XML versions up to 3…"
Harmless. Your Android Studio and command-line tools are different ages.
Ignore it.

### Lines about "Impeller opt-out" or "FlutterLoader" from another app
Those logs come from other apps on your phone. Ignore them.

---

## Database errors (Supabase)

| Error in Terminal 1 | Fix |
|---|---|
| `password authentication failed` | Wrong password in `DATABASE_URL`. Check you replaced `[YOUR-PASSWORD]` **including the brackets** |
| `could not translate host name` / `Network is unreachable` | You copied the **Direct** connection. Use **Session pooler** (step 5C) |
| `Tenant or user not found` | The username part is wrong. Copy the Session pooler URI again |
| `relation "expenses" does not exist` | You didn't run `001_init.sql` (step 5B) |
| Connection timed out | Project **paused**: Supabase dashboard → **Restore project** |

---

## Cloud Run errors

### Deploy fails with "does not have storage.objects.get access", "PERMISSION_DENIED" or "missing required IAM permissions" for a service account
The build robot (`…-compute@developer.gserviceaccount.com`) has no roles,
because new accounts' security defaults don't grant them automatically.
Give it the builder role:

```powershell
$projectNumber = gcloud projects describe (gcloud config get-value project) --format="value(projectNumber)"
gcloud projects add-iam-policy-binding (gcloud config get-value project) --member="serviceAccount:${projectNumber}-compute@developer.gserviceaccount.com" --role="roles/run.builder" --condition=None
```

Wait one minute, then run the deploy again.

### Deploy succeeds but the server won't start ("Secret … permission denied")
You skipped an `add-iam-policy-binding` line: for the database URL in
[step 8E](08-deploy-cloud-run.md#e-store-the-database-url-in-secret-manager),
or for the Claude key in
[step 10G](10-claude-api-key.md#g-turn-the-ai-on-in-the-online-server-cloud-run).
Run it, then deploy again.

### "Setting IAM policy failed", or the server URL shows "403 Forbidden"
Your Google Cloud **organisation** blocks making services public (a
security default on newer organisations). Turn off Cloud Run's own access
check for this service. That's safe here, because the server still rejects
every request without a valid Firebase sign-in:

```powershell
gcloud run services update paisapilot-api --no-invoker-iam-check
```

Then open `https://<your-service-url>/health` again. It should show
`{"status":"ok"}`.

### Online app is slow on the first request
Normal: with `--min-instances 0` the server sleeps when idle and takes a
few seconds to wake. Before a demo, open `/health` first.

### "gcloud is not recognized"
Close VS Code completely and open it again after installing the Google
Cloud CLI.

---

## GitHub

### `git push` asks for a password
Use the browser sign-in window that opens. Your GitHub *account password*
won't work in the terminal. If no window opens, run `git push` again.

### "remote origin already exists"
You ran `git remote add` twice. Fix the address with:
`git remote set-url origin https://github.com/<your-username>/paisapilot.git`

### CI shows a red ✗
Click the red run → the red job → the red step to read the error. Then run
the same check on your laptop:
- **Flutter analyze + test** failed → run `flutter analyze` and
  `flutter test` in the project folder.
- **FastAPI pytest** failed → `cd server`, activate, run `pytest`.

Fix, then `git add .`, `git commit -m "Fix …"`, `git push`.

### I accidentally committed `server/.env`
1. **Immediately** delete the Claude key in console.anthropic.com and
   create a new one. Reset the Supabase database password too.
2. Remove the file from Git: `git rm --cached server/.env`, then commit and
   push.
3. Put the new values in `server/.env` and in Secret Manager.

Deleting the file isn't enough: it stays in Git history, so **change the
secrets**.
