# 4 · Turn on Google sign-in

**Goal:** **Continue with Google** signs you in.
**Time:** about 15 minutes.

Email sign-in already works. Google sign-in needs two more things:

1. **Your app's fingerprint (SHA-1).** Google only lets *your* signed app
   use your project's Google sign-in. The fingerprint identifies the key
   that signs your app.
2. **The Web client ID.** The app needs it to ask Google for a token that
   Firebase accepts.

---

## A. Get the SHA-1 fingerprint

In the VS Code terminal, run this as **one line**:

```powershell
keytool -list -v -keystore "$env:USERPROFILE\.android\debug.keystore" -alias androiddebugkey -storepass android -keypass android | Select-String "SHA1:"
```

It prints one line like:

```
SHA1: E9:F5:E5:18:C5:F5:25:AF:E6:BC:5B:AB:BC:6F:46:1E:8F:FD:AA:45
```

Copy everything after `SHA1: `, the 20 pairs separated by colons.

> This is the fingerprint of the **debug key** on this laptop. Your release
> APK in step 9 is signed with the same key, so one fingerprint covers
> both. On a different computer the key is different: add that computer's
> fingerprint too.

## B. Add the fingerprint to Firebase

1. Firebase console → **⚙ → Project settings** → **General** tab.
2. Scroll down to **Your apps** → your Android app
   (`com.paisapilot.paisa_pilot`).
3. Click **Add fingerprint** → paste the SHA-1 → **Save**.

## C. Download the updated settings

Firebase now creates a Google sign-in entry for your app. Pull the updated
settings into the project. In the project folder, run the same command as
before:

```powershell
dart pub global run flutterfire_cli:flutterfire configure --platforms=android
```

Choose the same **paisapilot** project. It rewrites
`android/app/google-services.json` with the new entry.

## D. Copy the Web client ID

1. Firebase console → **Build → Authentication** → **Sign-in method** tab.
2. Click **Google** (the pencil/edit icon).
3. Open **Web SDK configuration**.
4. Copy the **Web client ID**. It ends with `.apps.googleusercontent.com`.

## E. Paste it into the app

1. Open `lib/core/config.dart` in VS Code.
2. Find this line:

   ```dart
   defaultValue: '', // ← paste your Web client ID here
   ```

3. Paste the ID **between the two quotes**:

   ```dart
   defaultValue: '123456789-abc123.apps.googleusercontent.com', // ← paste your Web client ID here
   ```

4. Save (`Ctrl+S`).

The Web client ID is **not a secret**. Every Android app with Google
sign-in contains one, so it's fine on GitHub.

## F. Try it

Restart the app so it picks up the new settings. In the `flutter run`
terminal press `q`, then run:

```powershell
flutter run
```

1. In the app, open the **⋮** menu on Home → **Sign out**.
2. Tap **Continue with Google** → pick your Google account.
3. Home opens with *"Hi, <your first name>"*.

✅ **Check:** you're signed in with Google, and Home loads your expenses.

## If it says "Sign-in didn't work"

- **Wait 5 minutes and try again.** Google can take a few minutes to accept
  a new fingerprint.
- Check you pasted the **Web** client ID, not an "Android" one. It must end
  in `.apps.googleusercontent.com`.
- Check the SHA-1 in Firebase matches the one from step A exactly.
- Check step C ran **after** you added the fingerprint.
- Check a **support email** is chosen in the Google provider settings
  (step 2C).

Next: **[5 · Set up the Supabase database →](05-supabase-database.md)**
