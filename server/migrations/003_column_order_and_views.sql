-- PaisaPilot Lite: put the expenses columns in reading order, and add two
-- read-only views for browsing data in the Supabase Table Editor.
-- Run once in Supabase: SQL Editor -> New query -> paste -> Run.
-- Safe to run again: it does nothing when the columns are already in order.
--
-- Why: the Table Editor shows columns in the order they were created, so
-- "amount" sat at the far right. PostgreSQL can't move a column, so the
-- table is rebuilt: copy the rows, recreate the table with the new order,
-- copy them back. It runs as one transaction, so it either fully happens or
-- not at all, and it locks the table first so no new expense can be lost.
-- The app and the API use column names, never positions, so nothing else
-- changes. New installs already get this order from 001_init.sql.

do $$
begin
    if (select string_agg(column_name::text, ',' order by ordinal_position)
          from information_schema.columns
         where table_schema = 'public' and table_name = 'expenses')
       = 'id,spent_at,merchant,category,amount,payment_mode,note,source,'
         'ai_confidence,user_id,created_at,updated_at' then
        raise notice 'expenses columns are already in order; nothing to do';
        return;
    end if;

    -- Block every read and write until this transaction ends.
    lock table public.expenses in access exclusive mode;

    create temp table expenses_copy on commit drop as
        select * from public.expenses;

    -- Views read the table, so they go first (recreated at the end).
    drop view if exists public.expense_report;
    drop view if exists public.monthly_summary;
    drop table public.expenses;  -- also drops its index and constraints

    -- Same definition as 001_init.sql.
    create table public.expenses (
        id             uuid primary key default gen_random_uuid(),
        spent_at       date not null,
        merchant       varchar(60) not null check (length(btrim(merchant)) between 1 and 60),
        category       text not null check (category in
                           ('Food', 'Groceries', 'Transport', 'Shopping',
                            'Bills', 'Entertainment', 'Health', 'Other')),
        amount         numeric(10, 2) not null check (amount between 1 and 1000000),
        payment_mode   text not null check (payment_mode in ('UPI', 'Card', 'Cash', 'Other')),
        note           varchar(200),
        source         text not null default 'manual' check (source in ('text', 'receipt', 'manual')),
        ai_confidence  real check (ai_confidence is null or ai_confidence between 0 and 1),
        user_id        text not null check (length(user_id) between 1 and 128),
        created_at     timestamptz not null default now(),
        updated_at     timestamptz not null default now()
    );

    insert into public.expenses
        (id, spent_at, merchant, category, amount, payment_mode, note,
         source, ai_confidence, user_id, created_at, updated_at)
    select id, spent_at, merchant, category, amount, payment_mode, note,
           source, ai_confidence, user_id, created_at, updated_at
      from expenses_copy;

    create index ix_expenses_user_spent
        on public.expenses (user_id, spent_at desc, created_at desc);
    alter table public.expenses enable row level security;
end $$;

-- Read-only views for the Table Editor (the app never uses them).
-- security_invoker: the view checks the permissions and Row Level Security
-- of whoever reads it, so it can't expose rows the table itself hides.

-- Every expense, newest first, with a "month" column (e.g. 2026-12) to
-- filter on in the Table Editor.
create or replace view public.expense_report with (security_invoker = on) as
    select to_char(spent_at, 'YYYY-MM') as month, spent_at, merchant, category,
           amount, payment_mode, note, source, user_id, id
    from public.expenses
    order by spent_at desc, created_at desc;

-- One row per user per month: how many expenses and how much in total.
create or replace view public.monthly_summary with (security_invoker = on) as
    select to_char(spent_at, 'YYYY-MM') as month, user_id,
           count(*) as expenses, sum(amount) as total
    from public.expenses
    group by 1, 2
    order by 1 desc, 4 desc;
