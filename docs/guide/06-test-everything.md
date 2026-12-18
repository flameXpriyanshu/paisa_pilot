# 6 · Test everything

**Goal:** every automated test passes and you've tried every screen on
your phone. The AI checks come later, in [step 10](10-claude-api-key.md).
**Time:** about 30 minutes.

---

## A. Automated tests (2 minutes)

These tests were written with the code. Run them whenever you change
something.

**App tests**, in the project folder:

```powershell
flutter analyze
flutter test
```

✅ `flutter analyze` ends with **No issues found!**, and `flutter test` ends
with **All tests passed!** (53 tests).

**Server tests**, in a terminal where the server is *not* running:

```powershell
cd server
.venv\Scripts\Activate.ps1
pytest
cd ..
```

✅ It ends with something like **86 passed, 2 deselected**. The 2
"deselected" are the paid live AI tests from [step 10](10-claude-api-key.md).

## B. Try every screen on your phone (15 minutes)

Server running, `adb reverse` done, app running (see
[step 3](03-run-server-and-app.md)). Go down the list and tick each row.

| # | Do this | You should see |
|---|---|---|
| 1 | Open the app signed out | Sign-in screen with *"Log expenses in seconds. Ask where your money went."* |
| 2 | Sign in with email | Home with *"Hi, …"* |
| 3 | **+** → **Enter manually** → Amount `250`, Merchant `Auto rickshaw`, Category **Transport** → **Save** | Snackbar *"Saved ₹250 to Transport"* with **Undo** |
| 4 | Tap **Undo** on that snackbar | The expense disappears again |
| 5 | Add the same expense again, then **once more within 2 minutes** | *"Looks like you already added this. Add again?"* |
| 6 | **+** → **Enter manually** → leave Amount empty → **Save** | *"Enter an amount between ₹1 and ₹10,00,000"* |
| 6b | Same form: Amount `0.50`, then `450.555`, then `1000001` → **Save** each time | The same message each time (under ₹1, more than 2 decimals, over ₹10,00,000) |
| 6c | Amount `99.50`, Merchant `Chai`, Category **Food** → **Save** | *"Saved ₹99.50 to Food"*. In Supabase → **Table Editor** → `expenses`, the `amount` column shows **99.50** (rupees) |
| 7 | Same form: leave Merchant empty → **Save** | *"Add where you spent this"* |
| 8 | Tap the date | Future dates can't be picked |
| 9 | Type a very long note | Typing stops at 200 characters (the counter shows 200/200) |
| 10 | **+** → **Scan receipt** → photo of something with no text (e.g. a wall) | *"Couldn't read that. Try again or enter it manually."* |
| 11 | **Transactions** tab | Expenses grouped by day (*Today*, *Yesterday*, …) with day totals |
| 12 | Type in **Search by merchant or note** | List filters as you type |
| 13 | Tap a category chip (e.g. **Food**) | Only that category is shown |
| 14 | Swipe an expense from right to left | *"Expense deleted"* with **Undo**; Undo brings it back |
| 15 | Tap an expense | **Edit expense** screen opens; change something and Save |
| 16 | Stop the server (`Ctrl+C` in Terminal 1), then pull down on Home to refresh | *"You're offline. Check your connection and try again."* |
| 17 | Start the server again, pull to refresh | Data comes back |
| 18 | Phone settings → **dark theme** → back to the app | App switches to dark colors |
| 19 | **⋮** on Home → **Sign out** | Back to the sign-in screen |

The AI checks (typing `250 auto rickshaw`, scanning a real receipt, the
**Ask** tab) are in [step 10](10-claude-api-key.md).

> Why not airplane mode for row 16? While developing, the app reaches your
> laptop through the **USB cable** (`adb reverse`), which airplane mode
> doesn't cut. After step 8, when the server is online, airplane mode is
> the right test.

Something doesn't match? Look at the server terminal for a red error, then
see [Troubleshooting](12-troubleshooting.md).

Next: **[7 · Put the code on GitHub →](07-github.md)**
