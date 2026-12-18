# 8 · Put the server online (Google Cloud Run)

**Goal:** the server runs on the internet, so the app works anywhere on
Wi-Fi or mobile data, without your laptop.
**Time:** about 45 minutes the first time. Later updates take one command.

**Cloud Run** runs your server only when requests come in, and scales to
zero when idle. For a portfolio app it costs about ₹0. You'll set a budget
alert anyway.

> These steps use **PowerShell** in VS Code. `server/deploy.md` has the
> same steps in bash syntax, for macOS, Linux or Google Cloud Shell.

---

## A. Create a Google Cloud project and turn on billing

1. Open https://console.cloud.google.com and sign in with your Google
   account.
2. At the top, click the **project picker** → **New project** → name it
   `paisapilot-api` → **Create**. Write down its **Project ID**, which may
   have extra numbers like `paisapilot-api-471203`.

   > This is a separate project from Firebase, so your Firebase project
   > stays on the free plan.

3. Open **☰ menu → Billing**. If you have no billing account, **Create**
   one and add a card. New accounts usually get **free trial credits**
   (e.g. about ₹27,700 for 90 days). Link the billing account to the
   `paisapilot-api` project.

   > **"You have multiple billing accounts"?** Click **Manage billing
   > accounts** and use the one that shows the **free trial credit**. You can
   > also pick the billing account directly on the *New project* screen.

   > ⚠️ **The free trial ends after 90 days.** If you haven't activated a
   > full (paid) account by then, Google **stops your server** and the app
   > stops working online. Before day 90, click **Activate** on the
   > free-trial banner at the top of the console. With this guide's settings
   > it still costs about ₹0 a month, and the budget alert below warns you
   > if that changes.

4. Make sure **`paisapilot-api`** is the project selected at the top of the
   console (not *My First Project*) before you continue.

## B. Set a budget alert (do this first!)

1. **☰ → Billing → Budgets & alerts → Create budget**.
2. **Name:** `paisapilot`, **Projects:** `paisapilot-api`.
3. **Amount:** ₹500 per month.
4. **Alert thresholds:** 50%, 90%, 100% → **Finish**.

You'll get an email if spending ever gets close. With the settings below it
shouldn't.

## C. Install the Google Cloud CLI (`gcloud`)

1. Download the Windows installer from
   https://cloud.google.com/sdk/docs/install. Choose **Windows** → download
   **GoogleCloudSDKInstaller.exe**.
2. Run it and keep the default options. At the end, leave **"Run gcloud
   init"** ticked.
3. A black window opens and asks you to **log in**. Pick your Google
   account in the browser, then choose your **`paisapilot-api`** project.
4. **Close VS Code completely and open it again**, so its terminal knows
   the new `gcloud` command.

✅ **Check:** in the VS Code terminal, `gcloud --version` prints versions.

## D. Set up the project (run once)

In the VS Code terminal, run these **one line at a time**. Use the **Google
Cloud** project ID from step A (e.g. `paisapilot-api`), **not** the Firebase
project ID (`paisapilot-xxxxx`). The Firebase project has no billing, so
the last command would fail with *"Billing account for project … is not
found"*.

```powershell
gcloud auth login
gcloud config set project paisapilot-api
gcloud config set run/region asia-south1
gcloud services enable run.googleapis.com cloudbuild.googleapis.com artifactregistry.googleapis.com secretmanager.googleapis.com
```

- `asia-south1` is **Mumbai**, the closest region to India.
- The last line takes about a minute and switches on the four Google
  services the deploy uses.

## E. Store the database URL in Secret Manager

The online server needs your database URL, which contains your password. It
goes into Google **Secret Manager**, never into the code. (The Claude key is
added the same way in [step 10](10-claude-api-key.md).)

Do this in the website, where you can paste without typing mistakes:

1. Cloud console → search **Secret Manager** → **Create secret**.
2. **Name:** `paisapilot-database-url`. **Secret value:** paste your full
   Supabase connection string from step 5, the one with your password.
   Click **Create secret**.

> Paste with no spaces and no empty line at the end.

Now give Google's build robot the two permissions it needs: reading this
secret, and building your server. In the VS Code terminal, one line at a time:

```powershell
$projectNumber = gcloud projects describe (gcloud config get-value project) --format="value(projectNumber)"
gcloud secrets add-iam-policy-binding paisapilot-database-url --member="serviceAccount:${projectNumber}-compute@developer.gserviceaccount.com" --role="roles/secretmanager.secretAccessor"
gcloud projects add-iam-policy-binding (gcloud config get-value project) --member="serviceAccount:${projectNumber}-compute@developer.gserviceaccount.com" --role="roles/run.builder" --condition=None
```

The second line prints `Updated IAM policy for secret…` and the third
prints `Updated IAM policy for project…`.

> **Why the third line?** New Google Cloud accounts come with security
> defaults that no longer give this robot any permissions automatically.
> Without it, the deploy fails with *"…does not have storage.objects.get
> access…"*.

## F. Deploy

Go into the server folder and run the deploy. It's **one long line**:
copy all of it. Put your **Firebase** project ID (from step 2B) in place of
`<your-firebase-project-id>`:

```powershell
cd server
gcloud run deploy paisapilot-api --source . --allow-unauthenticated --set-secrets "DATABASE_URL=paisapilot-database-url:latest" --set-env-vars "FIREBASE_PROJECT_ID=<your-firebase-project-id>,LLM_MODEL=claude-haiku-5-5" --min-instances 0 --max-instances 2 --memory 512Mi --timeout 120 --cpu-boost
```

- If it asks *"…create an Artifact Registry repository… (Y/n)?"*, type `Y`.
- It uploads the `server` folder, Google builds it with the `Dockerfile`,
  and it goes live. This takes **3–6 minutes**.
- At the end it prints:

  ```
  Service URL: https://paisapilot-api-xxxxxxxxxx.asia-south1.run.app
  ```

  **Save this URL.** That's your server's address on the internet.

Then go back to the project folder:

```powershell
cd ..
```

What the options mean, in case an interviewer asks:

| Option | Why |
|---|---|
| `--allow-unauthenticated` | Anyone can *reach* the server; the server itself rejects requests without a valid Firebase sign-in token |
| `--set-secrets` | Reads secrets (database URL; the Claude key from step 10) from Secret Manager at start-up |
| `--min-instances 0` | Shuts down when idle, so it costs nothing (first request after idle takes a few seconds) |
| `--max-instances 2` | Caps cost if something goes wrong |
| `--timeout 120` | Leaves room for streaming answers |
| `--cpu-boost` | Extra CPU while the server starts, so the first request after a quiet spell is answered sooner |

## G. Check it

Open in your browser:

- `https://<your-service-url>/health` shows `{"status":"ok"}`
- `https://<your-service-url>/expenses` shows an `unauthorized` error.
  **That's good**: it means the server rejects requests without sign-in.

## H. Use the online server from the app

```powershell
flutter run --dart-define=API_BASE_URL=https://<your-service-url>
```

No trailing `/`, and no `adb reverse` needed. Now test with **Wi-Fi off**,
on mobile data: the app still works. Airplane mode now shows *"You're
offline…"*.

✅ **Check:** sign in, add an expense, see it on Home, all against the
online server.

## Updating the server later

After you change code in `server/`, run the `gcloud run deploy …` line
again from the `server` folder. It builds and replaces the old version.
**After step 10, use the longer deploy line from step 10**, which also
passes the Claude key.

To change a secret (e.g. a new Claude key): Secret Manager → the secret →
**+ New version** → paste → then deploy again.

## Logs (when something fails online)

```powershell
gcloud run services logs read paisapilot-api --limit 50
```

Or in the website: **Cloud Run → paisapilot-api → Logs**.

Next: **[9 · Build the release APK →](09-release-apk.md)**
