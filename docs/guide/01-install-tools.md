# 1 · Install the tools

**Goal:** your PC has every program the next steps need.
**Time:** about 10 minutes.

## What's already installed

I checked your PC on 17 Dec 2026. These are already there:

| Tool | Version | Used for |
|---|---|---|
| Flutter + Dart | 3.38.7 / 3.10.7 | Building the app |
| Android SDK + adb | — | Talking to your phone |
| Java | 17 | Android builds |
| Python | 3.14 | The server |
| Server packages | in `server\.venv` | The server's libraries |
| Git | 2.53 | Saving code to GitHub |
| Node.js + npm | 24 / 11 | Installing the Firebase tool |
| VS Code | 1.151 | Editing and running everything |

To double-check, open a terminal in VS Code and run these one at a time.
Each should print a version number:

```powershell
flutter --version
python --version
git --version
npm --version
adb version
```

## What you need to install (2 tools)

### 1. Firebase CLI (the command-line tool for Firebase)

```powershell
npm install -g firebase-tools
```

This takes 1–2 minutes. Warnings in yellow are normal.

✅ **Check:**

```powershell
firebase --version
```

It prints a version number. If it says *"firebase is not recognized"*,
close VS Code completely, open it again, and retry.

### 2. FlutterFire CLI (connects the Flutter app to Firebase)

```powershell
dart pub global activate flutterfire_cli
```

At the end it may warn that a folder *"is not on your path"*. **Ignore
that.** This guide runs the tool in a way that doesn't need it:

✅ **Check:**

```powershell
dart pub global run flutterfire_cli:flutterfire --version
```

It prints a version number.

## Later (not now)

- **Google Cloud CLI (`gcloud`)**: installed in
  [step 8](08-deploy-cloud-run.md), when you put the server online.
- **Docker**: **not needed.** Google builds the server for you.

## Only if you move to a new computer

The server's Python packages are already installed in `server\.venv`. On a
new computer, set them up once:

```powershell
cd server
python -m venv .venv
.venv\Scripts\Activate.ps1
pip install -r requirements.txt
cd ..
```

Next: **[2 · Set up Firebase →](02-firebase-setup.md)**
