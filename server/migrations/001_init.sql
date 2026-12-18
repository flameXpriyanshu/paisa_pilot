-- PaisaPilot Lite: initial schema for Supabase (PostgreSQL).
-- Run once in the Supabase dashboard: SQL Editor -> New query -> paste -> Run.
-- Safe to run again: every statement uses IF NOT EXISTS.

-- One row per expense. There is no users table: Firebase owns users, and
-- user_id stores the Firebase uid. Money is rupees as an exact decimal
-- (NUMERIC, not floating point), so ₹450.50 is stored as exactly 450.50.
-- Columns are in reading order (when, where, what, how much, how), so the
-- Supabase Table Editor shows the useful ones first; ids and timestamps last.
create table if not exists public.expenses (
    id             uuid primary key default gen_random_uuid(),
    -- "Not in the future" is checked by the API in India time; a CHECK
    -- constraint can't use a moving "today".
    spent_at       date not null,
    merchant       varchar(60) not null check (length(btrim(merchant)) between 1 and 60),
    category       text not null check (category in
                       ('Food', 'Groceries', 'Transport', 'Shopping',
                        'Bills', 'Entertainment', 'Health', 'Other')),
    amount         numeric(10, 2) not null check (amount between 1 and 1000000),  -- ₹1 to ₹10,00,000
    payment_mode   text not null check (payment_mode in ('UPI', 'Card', 'Cash', 'Other')),
    note           varchar(200),
    source         text not null default 'manual' check (source in ('text', 'receipt', 'manual')),
    ai_confidence  real check (ai_confidence is null or ai_confidence between 0 and 1),
    user_id        text not null check (length(user_id) between 1 and 128),
    created_at     timestamptz not null default now(),
    updated_at     timestamptz not null default now()
);

-- Every list query is "this user's expenses, newest first".
create index if not exists ix_expenses_user_spent
    on public.expenses (user_id, spent_at desc, created_at desc);

-- Questions asked to the agent per user per day (30-a-day limit).
create table if not exists public.agent_usage (
    user_id  text not null,
    day      date not null,
    count    integer not null default 0 check (count >= 0),
    primary key (user_id, day)
);

-- Supabase also exposes tables through its public REST API. Turning on Row
-- Level Security with no policies blocks that API completely. Our FastAPI
-- server connects as the table owner (postgres), which is not affected.
alter table public.expenses enable row level security;
alter table public.agent_usage enable row level security;

-- Read-only views for browsing in the Supabase Table Editor. The app never
-- uses them. security_invoker: a view checks the permissions (and Row Level
-- Security) of whoever reads it, not of its owner, so it can't leak rows.
-- Every expense, newest first, with a month column to filter on (2026-12).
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
