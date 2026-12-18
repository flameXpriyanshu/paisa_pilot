# 11 · Demo account, video, screenshots and resume

**Goal:** a demo account full of realistic data, a 2-minute video,
screenshots in the README, and an updated resume.
**Time:** 1–2 hours.

---

## A. Create a demo account with realistic data

An empty app makes a weak demo. Give it about two months of history.

1. Use the **release APK** or `flutter run` with your Cloud Run URL, so the
   data goes to the online database.
2. Sign out → **Continue with email** → **Create account** with an email you
   control (e.g. a new Gmail like `paisapilot.demo@gmail.com`) and a
   password you'll remember. Put both in your notes and on the README, so
   reviewers can log in.
3. Add **40–60 expenses** spread over **this month and last month**. Use the
   date field on the Confirm screen to set past dates. Mix all categories,
   for example:

   | Typed | Category |
   |---|---|
   | `Swiggy 450 upi` | Food |
   | `zomato 320 card yesterday` | Food |
   | `BigBasket 1850 upi` | Groceries |
   | `250 auto rickshaw` | Transport |
   | `uber 410` | Transport |
   | `Myntra 1299 card` | Shopping |
   | `electricity bill 1450` | Bills |
   | `jio recharge 299` | Bills |
   | `PVR 600` | Entertainment |
   | `Apollo pharmacy 380 cash` | Health |

   Also **scan 3–4 real printed receipts**.

   > This takes about 30 minutes. If you'd rather not type it all, ask
   > Claude Code: *"write a script that seeds my demo account with two
   > months of expenses"*.

4. Make **this month's spending lower than last month's**, so the hero card
   shows *"₹X less than last month"*. It looks good on video.

## B. Before you record

- [ ] Open `https://<your-service-url>/health` in a browser to wake the
      server up (the first request after idling is slow).
- [ ] Open your Supabase dashboard and check the project isn't **paused**.
- [ ] Phone: **Do Not Disturb** on, clean notification bar, battery above
      50%, brightness high.
- [ ] Use **light theme**, which is easier to see in videos.

## C. Record a 2-minute demo

Use the phone's built-in **screen recorder**. On iQOO: swipe down → control
center → **Screen recording**.

A simple script:

| Time | Show | Say |
|---|---|---|
| 0:00 | Home screen | "PaisaPilot logs expenses in seconds and answers questions about your spending." |
| 0:10 | **+** → type `250 auto rickshaw` → Send | "I just type what I spent. Claude extracts amount, merchant, category and date…" |
| 0:25 | Confirm → Save → Undo snackbar | "…and I confirm before anything is saved." |
| 0:35 | **+** → **Scan receipt** → photo of a bill | "Receipts: on-device text recognition, then the same AI extraction." |
| 0:50 | Amber **Check this** field (if shown) | "Fields the model isn't sure about are highlighted." |
| 1:00 | **Transactions**: search, filter, swipe to delete, Undo | "Search, filters, swipe to delete with undo." |
| 1:15 | **Ask** → *Food spend this month* → *Compare with last month* | "An agent with three read-only tools queries my data and streams the answer." |
| 1:45 | Back to Home | "Flutter with Bloc, FastAPI, PostgreSQL, Firebase Auth, Cloud Run. Tests and CI on GitHub." |

Upload it to **YouTube as "Unlisted"** (or Google Drive) and put the link
in the README.

## D. Screenshots for the README

With the phone connected and the screen you want open, run:

```powershell
New-Item -ItemType Directory -Force docs\screenshots
adb shell screencap -p /sdcard/home.png
adb pull /sdcard/home.png docs\screenshots\home.png
```

Repeat with names like `add.png`, `confirm.png`, `transactions.png`,
`ask.png`, changing the screen on the phone each time.

Then add them to `README.md`, below the title:

```markdown
| Home | Confirm | Transactions | Ask |
|---|---|---|---|
| <img src="docs/screenshots/home.png" width="200"> | <img src="docs/screenshots/confirm.png" width="200"> | <img src="docs/screenshots/transactions.png" width="200"> | <img src="docs/screenshots/ask.png" width="200"> |

**Demo video:** <your YouTube link> · **Demo login:** paisapilot.demo@gmail.com / <password>
```

Save to GitHub:

```powershell
git add .
git commit -m "Add screenshots and demo video to README"
git push
```

## E. Update your resume

Use the resume line from the UX doc and fill in **`[X]%`** with the number
from [step 10F](10-claude-api-key.md#f-measure-the-ais-accuracy-for-your-resume-2-minutes-a-few-paise).
Add the GitHub link and the APK link.

## F. Get ready for interviews

Open [`docs/LEARNINGS.md`](../LEARNINGS.md). For each day it has the
questions from the UX doc's "Understand" sections and points to the files
that answer them. Write your answers there **in your own words**. Being
able to explain every file is the point of this project.

🎉 **You're done!** Tick the last box in
[00-START-HERE](00-START-HERE.md).
