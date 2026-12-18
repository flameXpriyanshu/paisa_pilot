# 2 · Set up Firebase (sign-in)

**Goal:** the app shows the sign-in screen instead of "Firebase isn't set up
yet".
**Time:** about 20 minutes.

Firebase is Google's service that handles sign-in. The app uses it to know
who you are, and the server checks with it on every request.

---

## A. Create the Firebase project

1. Open https://console.firebase.google.com and sign in with your Google
   account.
2. Click **Create a project**. It may say *Get started by setting up a
   Firebase project*.
3. **Project name:** type `paisapilot` → accept the terms if asked →
   **Continue**.
4. If it asks about **Gemini / AI assistance**, you can turn it off. It isn't
   needed.
5. **Google Analytics:** switch it **off**. It isn't needed. Click **Create
   project**.
6. Wait about 30 seconds, then click **Continue**.

## B. Write down your Project ID

1. On the left, click the **⚙ gear icon** next to *Project Overview* →
   **Project settings**.
2. On the **General** tab, find **Project ID**. It looks like
   `paisapilot-1a2b3`, the name plus some letters and numbers.
3. **Save it** in your notes. You'll need it in step 3 and step 8.

> The *Project ID* is different from the *Project name*. Use the ID.

## C. Turn on the sign-in methods

1. In the left menu, open **Build → Authentication**. If you can't find it,
   type *Authentication* in the search bar at the top. Click **Get
   started**.
2. Open the **Sign-in method** tab.
3. **Email/Password:** click it → turn on the **first** switch
   (*Email/Password*). Leave *Email link* off. Click **Save**.
4. Click **Add new provider** → **Google** → turn on **Enable** → choose
   your email under **Project support email** → **Save**.

You'll finish setting up Google sign-in in step 4. Email sign-in works
right away.

## D. Log the Firebase CLI in to your Google account

In the VS Code terminal (project folder):

```powershell
firebase login
```

- If it asks *"Allow Firebase to collect CLI usage…"* or about Gemini, type
  `n` and press Enter. Either answer is fine.
- Your browser opens. Choose the **same Google account** → **Allow**. It
  should say *Firebase CLI Login Successful*.

✅ **Check:**

```powershell
firebase projects:list
```

Your `paisapilot` project is in the list.

## E. Connect the Flutter app to your Firebase project

Still in the project folder, run:

```powershell
dart pub global run flutterfire_cli:flutterfire configure --platforms=android
```

It asks you questions in the terminal:

| It asks | You answer |
|---|---|
| *Select a Firebase project* | Use the ↑ ↓ arrow keys to pick **paisapilot**, then Enter |
| *Which Android application id…* (only if it asks) | `com.paisapilot.paisa_pilot` |
| *Update the build.gradle / gradle files?* (only if it asks) | `yes` |

When it finishes, it says *Firebase configuration file
lib/firebase_options.dart generated successfully*.

It created or replaced two files:

- `lib/firebase_options.dart` now contains your project's settings. It
  replaces the placeholder that showed the "not set up" message.
- `android/app/google-services.json` is your project's settings for
  Android.

✅ **Check:**

1. Open `lib/firebase_options.dart` in VS Code. It should **not** say
   `PLACEHOLDER` at the top any more.
2. In the VS Code file list, `android/app/google-services.json` exists.

## F. See it on your phone (optional now)

Connect your phone (USB debugging on) and run:

```powershell
adb devices
flutter run
```

The app should open on the **sign-in screen**: *"Log expenses in seconds.
Ask where your money went."* with **Continue with Google** and **Continue
with email**.

Signing in won't fully work yet, because the server isn't running. That's
step 3. Press `q` in the terminal to stop the app.

Next: **[3 · Run the server and the app →](03-run-server-and-app.md)**
