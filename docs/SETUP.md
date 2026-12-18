# Setup: what you need to do

> **New to all this? Use the detailed beginner guide instead:
> [docs/guide/00-START-HERE.md](guide/00-START-HERE.md).** It covers the
> same steps, click by click, with a check after each one. This page is the
> short checklist.

The code, tests and CI are written. These steps need your accounts, keys or
devices, so only you can do them. Do them in order; each says how to check it
worked.

Time: about 2 hours the first time.

## 1. Accounts and keys (Day 1)

1. **Claude API key: do this last** (see [section 6](#6-turn-on-the-ai-last)).
   Until then everything works except the AI fill-in and Ask.
2. **Supabase project.** https://supabase.com → New project (region: Mumbai,
   `ap-south-1`). Save the database password.
   - SQL Editor → paste all of `server/migrations/001_init.sql` → Run.
   - Project Settings → Database → Connection string → **Session pooler** →
     copy it and put your password in it.
3. **Server `.env`.** Copy `server/.env.example` to `server/.env` and fill in
   `DATABASE_URL` and `FIREBASE_PROJECT_ID` (from step 4). Leave
   `LLM_API_KEY=` empty until section 6.
   Never commit `.env` (it is already in `.gitignore`).

## 2. Firebase (Day 1)

4. https://console.firebase.google.com → Add project (e.g. `paisapilot`).
   - Build → Authentication → Get started → enable **Google** and
     **Email/Password**.
   - Project settings → General → copy the **Project ID** into `server/.env`.
5. Connect the Flutter app (run in the project folder):

   ```bash
   dart pub global activate flutterfire_cli
   firebase login            # needs the Firebase CLI: npm install -g firebase-tools
   flutterfire configure --platforms=android
   ```

   Pick your project. The Android package name is
   `com.paisapilot.paisa_pilot`. This replaces the placeholder
   `lib/firebase_options.dart` and adds `android/app/google-services.json`.
6. **Google sign-in needs your SHA-1 fingerprint.**

   ```bash
   cd android && ./gradlew signingReport
   ```

   Copy the `SHA1` of the `debug` variant → Firebase → Project settings →
   your Android app → Add fingerprint. Then run `flutterfire configure` again
   so `google-services.json` includes the OAuth client.
   Then paste the **Web client ID** (Firebase → Authentication → Sign-in
   method → Google → Web SDK configuration) into `defaultValue` of
   `googleServerClientId` in `lib/core/config.dart`. Details:
   [guide/04-google-sign-in.md](guide/04-google-sign-in.md).

## 3. Run everything locally (Day 1-2)

7. **Server:**

   ```bash
   cd server
   python -m venv .venv
   .venv\Scripts\activate          # Windows (macOS/Linux: source .venv/bin/activate)
   pip install -r requirements.txt
   uvicorn app.main:app --reload --port 8000
   ```

   Check: http://localhost:8000/health shows `{"status":"ok"}` and
   http://localhost:8000/docs lists the endpoints.
8. **App on your phone** (USB cable). Keep the server from step 7 running,
   and in a second terminal in the project folder run:

   ```bash
   adb devices                      # your phone must show as "device"
   adb reverse tcp:8000 tcp:8000    # phone's localhost:8000 -> this PC's :8000
   flutter run
   ```

   The app's default API URL is `http://127.0.0.1:8000`. `adb reverse`
   sends that through the cable to the server on your computer, so you need
   no Wi-Fi IP and no firewall rule. **Run `adb reverse` again every time you
   unplug or reconnect the phone.** If the app says it can't reach the
   server, that is almost always the cause.

   If `adb devices` is empty, see [Phone not detected](#phone-not-detected)
   below. An emulator works the same way (`adb reverse` works there too).
9. **Try it:** sign in → + → **Enter manually** → fill in → Save. (Typing
   `250 auto rickshaw` opens an empty form and Ask can't answer until
   section 6; that's expected.)
10. **Tests:** `flutter analyze`, `flutter test`, and `pytest` in `server/`.

## 4. Deploy (Day 4)

11. Install the gcloud CLI (Docker is not needed: Cloud Build builds the
    image). Follow `server/deploy.md`: create the project with a ₹500 budget
    alert, put `DATABASE_URL` in Secret Manager, then `gcloud run deploy`
    with only the `DATABASE_URL` secret (the Claude key is added in
    section 6).
12. Run the app against the cloud server:

    ```bash
    flutter run --dart-define=API_BASE_URL=https://<your-service>.a.run.app
    ```

## 5. GitHub and APK (Days 12-14)

13. Create a public GitHub repo `paisapilot` and push this folder (it already
    has `.gitignore` files that keep `.env` and `.venv` out). The CI workflow
    in `.github/workflows/ci.yml` runs analyze, Flutter tests and pytest on
    every push.
14. Release APK:

    ```bash
    flutter build apk --release --dart-define=API_BASE_URL=https://<your-service>.a.run.app
    ```

    The file is `build/app/outputs/flutter-apk/app-release.apk`. Attach it to
    a GitHub Release. (It is signed with the debug key, which is fine for a
    portfolio APK; for the Play Store you would create an upload key.)
    Add the SHA-1 of any new signing key to Firebase too, or Google sign-in
    fails in that build.

## 6. Turn on the AI (last)

15. **Claude API key.** Sign in at https://console.anthropic.com, add a few
    dollars of credit (Claude Haiku 5.5 costs $0.10 per million input
    tokens, so a few dollars lasts the whole project), then Settings → API
    keys → Create key.
16. **Laptop:** put it in `server/.env` as `LLM_API_KEY=sk-ant-…`, restart
    uvicorn, then try `250 auto rickshaw`, a receipt scan and Ask → "Food
    spend this month".
17. **Accuracy for your resume:** `cd server`, then `pytest -m live -s`. It
    runs 10 samples against Claude and prints `Field accuracy: … = N%`. Use
    that number for the resume's `[X]%`.
18. **Cloud Run:** create the secret `paisapilot-llm-api-key`, give the
    Compute service account *Secret Manager Secret Accessor* on it, and
    deploy again with both secrets
    (`--set-secrets DATABASE_URL=…,LLM_API_KEY=paisapilot-llm-api-key:latest`).
    No need to rebuild the APK: the key lives on the server.

## 7. Demo

19. Seed a demo account: sign in with a demo email account and add about two
    months of realistic expenses (or ask me to write a seeding script).
20. Record the 2-minute demo, take screenshots for the README, and update
    the resume.

## Phone not detected

`adb devices` should list your phone as `device`. If it doesn't:

1. **Turn on USB debugging.** Settings → About phone → tap *Build number*
   7 times. Then Settings → System → Developer options → turn on
   *USB debugging*.
2. **Allow this computer.** Unlock the phone after plugging in and tap
   *Allow* on the "Allow USB debugging?" prompt (tick *Always allow*). If the
   phone shows `unauthorized`, unplug, re-plug and look for the prompt.
3. **Use a data cable and a direct port.** Many cables only charge. If
   Windows Device Manager shows *Unknown USB Device (Device Descriptor
   Request Failed)*, the cable or port is the problem: try another cable and
   a USB port on the laptop itself, not a hub.
4. **USB mode.** Pull down the notification shade → *USB* → choose *File
   transfer*.
5. **vivo / iQOO / Xiaomi:** in Developer options also turn on *Install via
   USB* (and *USB debugging (Security settings)* if it's there), then tap
   *Install* when the phone asks during `flutter run`.
6. **Driver.** Some brands (Samsung, Xiaomi, Oppo/Realme, vivo) need their
   USB driver on Windows; install it from the maker's site.
7. **No cable that works? Use Wi-Fi** (Android 11+, phone and PC on the same
   Wi-Fi): Developer options → *Wireless debugging* → *Pair device with
   pairing code*, then on the PC:

   ```bash
   adb pair <ip>:<pairing-port>     # type the 6-digit code
   adb connect <ip>:<port>          # the port shown on the Wireless debugging screen
   adb reverse tcp:8000 tcp:8000    # works over Wi-Fi too
   flutter run
   ```

Then check with `flutter devices`: your phone should be listed by name.

## Where things are

| What | Where |
|---|---|
| API contract (app ↔ server) | `docs/API.md` |
| Your daily notes for interviews | `docs/LEARNINGS.md` |
| Server code and how to run it | `server/README.md` |
| Cloud Run deploy steps | `server/deploy.md` |
| All app texts | `lib/core/strings.dart` |
