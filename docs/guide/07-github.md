# 7 · Put the code on GitHub

**Goal:** your code is in a public GitHub repository, and GitHub runs the
tests automatically (green ✓).
**Time:** about 20 minutes.

Recruiters and interviewers will look at this repository. It's also your
backup.

---

## A. Create a GitHub account (skip if you have one)

Go to https://github.com/signup and follow the steps. Pick a professional
username, since it appears in your repo's URL.

## B. Tell Git who you are (once per computer)

In the VS Code terminal, run both lines with **your** name and the email
of your GitHub account:

```powershell
git config --global user.name "Your Name"
git config --global user.email "you@example.com"
```

## C. Save the first version (commit)

In the **project folder**:

```powershell
git init -b main
git add .
git status
```

`git status` lists every file that will be saved. **Read the list before
going on.** These must **not** be in it:

- `server/.env` (your secrets!)
- `server/.venv/`
- `build/`

They're excluded by the `.gitignore` files, so they shouldn't appear. If
`server/.env` **does** appear, **stop** and ask for help before going on.

Then save the version:

```powershell
git commit -m "PaisaPilot Lite: Flutter app, FastAPI server, tests and CI"
```

## D. Create the repository on GitHub

1. On https://github.com, click **+** (top right) → **New repository**.
2. **Repository name:** `paisapilot`
3. **Description:** `AI expense tracker: Flutter + Bloc, FastAPI, PostgreSQL, Claude tool-calling agent`
4. Choose **Public**.
5. **Do not** tick *Add a README*, *.gitignore* or *license*. The project
   already has a README and .gitignore files, and an empty GitHub repo
   accepts the first push without conflicts.
6. Click **Create repository**.

## E. Upload (push) your code

GitHub now shows a page with commands. Use the ones under **"…or push an
existing repository from the command line"**. They look like this, with
your username:

```powershell
git remote add origin https://github.com/<your-username>/paisapilot.git
git push -u origin main
```

The first time, a **browser window opens to sign in to GitHub**. Sign in →
**Authorize**. Don't type your GitHub password into the terminal.

✅ **Check:** refresh the GitHub page. You see your files and the README.

## F. Check the automatic tests (CI)

1. On your repo page, open the **Actions** tab.
2. You'll see a run called **CI** with two jobs: **Flutter analyze + test**
   and **FastAPI pytest**. Wait about 5 minutes.
3. Both should get a **green ✓**.

✅ **Check:** the repo's main page shows a green ✓ next to the latest
commit.

If you get a red ✗, click it to read which line failed, and see
[Troubleshooting](12-troubleshooting.md#github).

## G. Every time you change something later

```powershell
git add .
git commit -m "Short description of what you changed"
git push
```

Commit small steps with clear messages, like *"Fix date picker on Confirm
screen"*. Interviewers sometimes read the history.

## About GitHub's "secret" warnings

GitHub may email you that it found a **"Google API Key"** in
`lib/firebase_options.dart` or `android/app/google-services.json`. **For
Firebase that's expected and safe.** Those keys only identify your Firebase
project and are meant to ship inside the app. Your data is protected by
Firebase sign-in and by your server checking every request.

What would be a **real** leak: your Claude key (`sk-ant-…`) or your database
URL/password. Those live only in `server/.env`, which Git ignores.

Next: **[8 · Put the server online (Cloud Run) →](08-deploy-cloud-run.md)**
