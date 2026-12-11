-- H2S Detector: per-device Supabase Auth, insert-only readings, and
-- evacuation broadcasts.
--
-- Requires: Authentication → Sign In / Providers → "Allow anonymous sign-ins"
-- enabled in the Supabase dashboard (the app signs each device in
-- anonymously on first sync).
--
-- Replaces the previous policies, which let the public `anon` key select,
-- insert and UPDATE every worker's readings.

-- ── dosimeter_logs ─────────────────────────────────────────────────────────

alter table public.dosimeter_logs
  add column if not exists user_id uuid
    default auth.uid()
    references auth.users (id) on delete cascade;

-- Rows without an owner (written before this migration) can't be attributed;
-- they would be invisible under the new policies anyway.
delete from public.dosimeter_logs where user_id is null;

alter table public.dosimeter_logs
  alter column user_id set not null,
  alter column created_at set not null;

alter table public.dosimeter_logs
  drop constraint if exists dosimeter_logs_status_check;
alter table public.dosimeter_logs
  add constraint dosimeter_logs_status_check
    check (status in ('safe', 'warning', 'critical'));

create index if not exists dosimeter_logs_user_created_idx
  on public.dosimeter_logs (user_id, created_at desc);
create index if not exists dosimeter_logs_created_idx
  on public.dosimeter_logs (created_at desc);

alter table public.dosimeter_logs enable row level security;

drop policy if exists "Allow anon update" on public.dosimeter_logs;
drop policy if exists "Allow anon select" on public.dosimeter_logs;
drop policy if exists "Allow anon insert" on public.dosimeter_logs;
drop policy if exists "Workers insert own readings" on public.dosimeter_logs;
drop policy if exists "Workers read own readings and the current shift"
  on public.dosimeter_logs;

revoke all on public.dosimeter_logs from anon, authenticated;
grant select, insert on public.dosimeter_logs to authenticated;

-- A device may only add readings as itself, and not post-date them (which
-- would keep them visible to the team beyond the shift window).
create policy "Workers insert own readings"
  on public.dosimeter_logs for insert
  to authenticated
  with check (
    user_id = (select auth.uid())
    and created_at <= now() + interval '10 minutes'
  );

-- Own readings always; other workers' readings only from the last 12 hours
-- (the TEAM tab). No update or delete policy: readings are append-only.
create policy "Workers read own readings and the current shift"
  on public.dosimeter_logs for select
  to authenticated
  using (
    user_id = (select auth.uid())
    or created_at > now() - interval '12 hours'
  );

-- ── evacuation_orders ──────────────────────────────────────────────────────

create table if not exists public.evacuation_orders (
  id uuid primary key default gen_random_uuid(),
  issued_by uuid not null default auth.uid()
    references auth.users (id) on delete cascade,
  worker_id text not null check (char_length(worker_id) between 1 and 64),
  message text not null check (char_length(message) between 1 and 280),
  latitude double precision check (latitude between -90 and 90),
  longitude double precision check (longitude between -180 and 180),
  issued_at timestamptz not null default now(),
  cleared_at timestamptz
);

create index if not exists evacuation_orders_issued_at_idx
  on public.evacuation_orders (issued_at desc);
create index if not exists evacuation_orders_issued_by_idx
  on public.evacuation_orders (issued_by);

alter table public.evacuation_orders enable row level security;

revoke all on public.evacuation_orders from anon, authenticated;
grant select, insert on public.evacuation_orders to authenticated;
-- Only the "all clear" timestamp can ever be changed.
grant update (cleared_at) on public.evacuation_orders to authenticated;

drop policy if exists "Workers read recent evacuation orders"
  on public.evacuation_orders;
drop policy if exists "Workers issue evacuation orders as themselves"
  on public.evacuation_orders;
drop policy if exists "Issuer can clear own evacuation order"
  on public.evacuation_orders;

-- Orders (and the issuer's location) are visible for 24 hours.
create policy "Workers read recent evacuation orders"
  on public.evacuation_orders for select
  to authenticated
  using (issued_at > now() - interval '24 hours');

create policy "Workers issue evacuation orders as themselves"
  on public.evacuation_orders for insert
  to authenticated
  with check (
    issued_by = (select auth.uid())
    and cleared_at is null
    and issued_at between now() - interval '1 minute'
                      and now() + interval '1 minute'
  );

create policy "Issuer can clear own evacuation order"
  on public.evacuation_orders for update
  to authenticated
  using (issued_by = (select auth.uid()))
  with check (issued_by = (select auth.uid()));

-- Deliver new orders to every running app.
do $$
begin
  if not exists (
    select 1 from pg_publication_tables
    where pubname = 'supabase_realtime'
      and schemaname = 'public'
      and tablename = 'evacuation_orders'
  ) then
    alter publication supabase_realtime add table public.evacuation_orders;
  end if;
end $$;
