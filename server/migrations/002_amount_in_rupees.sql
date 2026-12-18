-- PaisaPilot Lite: switch money from integer paise to exact rupees.
--
-- Only for a database created before 2026-12-18, when 001_init.sql still made
-- an `amount_paise` column (₹450.50 stored as 45050). A database created from
-- today's 001_init.sql already has `amount`, and there this file does nothing.
-- Safe to run more than once. Run it in Supabase: SQL Editor -> New query ->
-- paste -> Run, BEFORE deploying the server version that reads `amount`.
--
-- The column is renamed and retyped in place, so it keeps its position in the
-- table viewer. Everything runs as one transaction: if any row fails the new
-- rule (an amount under ₹1), nothing changes and the error names the problem.
do $$
begin
    if exists (select 1 from information_schema.columns
               where table_schema = 'public' and table_name = 'expenses'
                 and column_name = 'amount_paise') then
        -- A read-only helper column that was briefly added on 2026-12-18.
        -- It is computed from amount_paise, so it must go first.
        alter table public.expenses drop column if exists amount_rupees;
        alter table public.expenses drop constraint if exists expenses_amount_paise_check;
        alter table public.expenses rename column amount_paise to amount;
        -- 45050 paise / 100 = 450.50 rupees, exactly (NUMERIC maths, no floats).
        alter table public.expenses
            alter column amount type numeric(10, 2) using amount / 100.0;
        alter table public.expenses
            add constraint expenses_amount_check check (amount between 1 and 1000000);
    end if;
end $$;
