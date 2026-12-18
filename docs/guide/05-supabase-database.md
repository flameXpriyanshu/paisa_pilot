# 5 · Set up the Supabase database

**Goal:** expenses are saved in a real PostgreSQL database online, instead
of a file on your laptop.
**Time:** about 20 minutes.

So far the server stores expenses in a small file (`server/paisapilot.db`).
That's fine for trying things, but the online server (step 8) needs a real
database, and the project calls for PostgreSQL. Supabase gives you one for
free.

---

## A. Create a Supabase account and project

1. Open https://supabase.com → **Start your project** → sign up with GitHub
   or email.
2. If asked, create an **organization** (any name, e.g. your name) on the
   **Free** plan.
3. Click **New project** and fill in:
   - **Name:** `paisapilot`
   - **Database password:** use **only letters and numbers**, at least 16
     characters, e.g. `Pp7xK2mQ9vL4nR8sT3wY`.

     > Symbols like `@ : / # ? %` break the connection URL later. Avoid
     > them.

     **Save this password in your notes now.** You need it in step D.
   - **Region:** **South Asia (Mumbai)**, the closest to India.
4. Click **Create new project** and wait about 2 minutes while it sets up.

## B. Create the tables

The tables are described in `server/migrations/001_init.sql`. Run that file
once in Supabase:

1. In VS Code, open `server/migrations/001_init.sql` → press `Ctrl+A`
   (select all) → `Ctrl+C` (copy).
2. In Supabase, in the left menu, click **SQL Editor** → **+ / New query**.
3. Click in the editor → `Ctrl+V` (paste) → click **Run** (or press
   `Ctrl+Enter`).
4. It should say **Success. No rows returned**.

✅ **Check:** left menu → **Table Editor**. You see two tables,
**`expenses`** and **`agent_usage`**, and two views,
**`expense_report`** and **`monthly_summary`**.

> **Created your database before 18 Dec 2026?** Also run the newer files
> in `server/migrations/`, in number order, the same way. Each is safe to
> run twice. `003_column_order_and_views.sql` puts the columns in reading
> order (date, merchant, category, amount…) and adds the two views.

### Reading your data in the Table Editor

- **`expenses`**: the real table. The useful columns come first: `spent_at`
  (the date), `merchant`, `category`, `amount` (rupees), `payment_mode`,
  `note`. Click a column name to sort by it.
- **`expense_report`** (a view, read-only): the same expenses, newest first,
  with a **`month`** column such as `2026-12`. To see one month, click
  **Filter** → `month` → `equals` → `2026-12`. Sorting and filtering here
  never changes the data.
- **`monthly_summary`** (a view, read-only): one row per user per month,
  with the number of expenses and the total. The quickest way to see how
  much was spent each month.

> Supabase may show a warning that the tables have **"RLS enabled but no
> policies"**. **That's on purpose.** It blocks anyone who tries to reach
> the tables directly through Supabase's public API. Only your server, which
> logs in with the database password, can read and write them.

## C. Copy the connection string

1. At the top of your project page, click **Connect**. On older layouts:
   **Project Settings → Database → Connection string**.
2. Choose **Session pooler**. Not *Direct connection*, not *Transaction
   pooler*.

   > Why session pooler? It works over IPv4, which your laptop and Google
   > Cloud Run both use.

3. Copy the **URI**. It looks like:

   ```
   postgresql://postgres.abcdefghijklmnop:[YOUR-PASSWORD]@aws-0-ap-south-1.pooler.supabase.com:5432/postgres
   ```

4. Replace **`[YOUR-PASSWORD]`**, square brackets included, with your
   database password from step A:

   ```
   postgresql://postgres.abcdefghijklmnop:Pp7xK2mQ9vL4nR8sT3wY@aws-0-ap-south-1.pooler.supabase.com:5432/postgres
   ```

5. Save this full line in your notes. It's a **secret**: it contains your
   password.

## D. Point the server at Supabase

1. Open `server/.env` in VS Code (`code server\.env`).
2. Find the `DATABASE_URL` line, **remove the `#`** at the start, and
   replace the value with your full connection string:

   ```ini
   DATABASE_URL=postgresql://postgres.abcdefghijklmnop:Pp7xK2mQ9vL4nR8sT3wY@aws-0-ap-south-1.pooler.supabase.com:5432/postgres
   ```

3. Save (`Ctrl+S`).
4. **Restart the server**: in Terminal 1 press `Ctrl+C`, then run the
   server again:

   ```powershell
   uvicorn app.main:app --reload --port 8000
   ```

   (`--reload` restarts when code changes, but not when `.env` changes,
   so restart by hand.)

✅ **Check:**

1. http://localhost:8000/health still shows `{"status":"ok"}`.
2. On your phone, add a new expense with **+ → Enter manually** (e.g.
   Amount `450`, Merchant `Swiggy`, Category **Food**).
3. In Supabase → **Table Editor → expenses**, the new row is there.

> Expenses you added before this step stay in the old laptop file. They
> don't move to Supabase. Your Supabase database starts empty.

## Good to know

- **Free projects pause after about a week without use.** If the app
  suddenly shows *"Something went wrong on our side"*, open your Supabase
  dashboard. If it says *paused*, click **Restore project** and wait a
  minute. **Check this before recording your demo.**
- To change the password: Supabase → **Project Settings → Database → Reset
  database password**. Then update `server/.env`, and later Google Secret
  Manager too.

Next: **[6 · Test everything →](06-test-everything.md)**
