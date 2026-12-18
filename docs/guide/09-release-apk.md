# 9 · Build the release APK

**Goal:** an `.apk` file that anyone can install, which talks to your
online server, attached to a GitHub Release.
**Time:** about 30 minutes, mostly waiting for the build.

A **release** build is the fast, final version of the app, without the
debug banner and without needing your laptop.

---

## A. Build it

In the project folder, with **no other build running**, use your Cloud Run
URL from step 8:

```powershell
flutter build apk --release --dart-define=API_BASE_URL=https://<your-service-url>
```

- This takes 5–20 minutes. The first release build earlier took much longer
  because it downloaded tools.
- At the end:

  ```
  √ Built build\app\outputs\flutter-apk\app-release.apk (77MB)
  ```

> **Forgot the `--dart-define`?** Then the APK tries to reach
> `127.0.0.1:8000` and shows *"You're offline"* on every phone. Build again
> with the URL.

**Optional: smaller files.** Add `--split-per-abi` to get three smaller
APKs. Most phones from the last 6+ years need **`app-arm64-v8a-release.apk`**.

## B. Install it on your phone and test

Phone connected:

```powershell
adb install -r build\app\outputs\flutter-apk\app-release.apk
```

It prints `Success`. iQOO may ask you to confirm on the phone. Open
**PaisaPilot** from the phone's app list.

✅ **Check, with the laptop out of the picture:** unplug the phone, turn
Wi-Fi off and use mobile data. Then sign in with email **and** Google, and
add an expense. (AI fill-in and Ask start working in step 10. You **don't**
need to rebuild the APK for that: the key goes on the server, not in the
app.)

> **Google sign-in works in this APK** because Flutter signs release builds
> with your **debug key** for now (see `android/app/build.gradle.kts`), the
> one whose SHA-1 you added in step 4. That's fine for a portfolio APK. For
> the Play Store you'd create a real release key and add **its** SHA-1 to
> Firebase too.

## C. Publish it as a GitHub Release

1. Your repo on GitHub → **Releases** (right side) → **Create a new
   release**.
2. **Choose a tag** → type `v1.0.0` → **Create new tag**.
3. **Title:** `PaisaPilot Lite v1.0.0`
4. **Description**, for example:

   ```
   AI expense tracker. Type "250 auto" or scan a receipt, confirm, save.
   Ask "Food spend this month?" and get an answer from your own data.

   Install: download app-release.apk on an Android phone → open it →
   allow "Install unknown apps" for your browser when asked.
   ```

5. Drag `build\app\outputs\flutter-apk\app-release.apk` into the
   **attach binaries** box and wait for the upload.
6. Click **Publish release**.

✅ **Check:** on another Android phone (a friend's), open the release page,
download the APK, install it and sign in.

## D. Link it from the README

Open `README.md` and add a line near the top, with your username:

```markdown
**[Download the APK](https://github.com/<your-username>/paisapilot/releases/latest)**
```

Then save the change to GitHub:

```powershell
git add README.md
git commit -m "Link the release APK"
git push
```

Next: **[10 · Turn on the AI (Claude API key) →](10-claude-api-key.md)**
