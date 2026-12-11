-- H2S Detector: supervisor-managed worker profiles.
--
-- A supervisor adds each worker in the Supabase dashboard (Table Editor →
-- workers): employee id, name in English and Hindi. Every row gets a claim
-- code. The worker types that code into the app once; from then on the
-- name shown to teammates is the supervisor's, and the worker cannot change
-- it (the app has no write access to this table at all).
--
-- Photos: a worker uploads their own photo (storage bucket `worker-photos`)
-- and always sees it. Teammates only see it after a supervisor sets
-- photo_status = 'approved' in the dashboard.
--
-- Supervisors use the dashboard (service role), which bypasses RLS, so no
-- supervisor login or policy is needed here.

-- ── workers ────────────────────────────────────────────────────────────────

-- 10 random hex digits (~1e12 codes), shown as XXXXX-XXXXX.
create or replace function public.new_claim_code()
returns text
language sql
volatile
set search_path = ''
as $$
  select upper(substr(h, 1, 5) || '-' || substr(h, 6, 5))
  from (select md5(gen_random_uuid()::text) as h) s;
$$;

create table if not exists public.workers (
  id uuid primary key default gen_random_uuid(),
  employee_id text not null unique
    check (char_length(employee_id) between 1 and 32),
  name text not null check (char_length(name) between 1 and 60),
  name_hi text check (name_hi is null or char_length(name_hi) between 1 and 60),
  claim_code text not null unique default public.new_claim_code(),
  active boolean not null default true,
  photo_path text,
  photo_status text not null default 'none'
    check (photo_status in ('none', 'pending', 'approved', 'rejected', 'removed')),
  -- What teammates may see. Set by the trigger below, never by the app.
  approved_photo_path text,
  claimed_by uuid references auth.users (id) on delete set null,
  claimed_at timestamptz,
  -- The per-install ids the app stamps on readings. Claiming registers this
  -- device's id here, so readings (old and new, across reinstalls) resolve
  -- to the worker's name. Pseudonymous; shown to teammates like the readings.
  device_ids text[] not null default '{}',
  created_at timestamptz not null default now()
);

comment on table public.workers is
  'Supervisor-managed worker directory. Edit in the dashboard only.';
comment on column public.workers.claim_code is
  'Give this to the worker once. Never exposed to the app except by claiming.';
comment on column public.workers.photo_status is
  'none | pending (awaiting review) | approved | rejected | removed (take down).';

create index if not exists workers_claimed_by_idx on public.workers (claimed_by);

-- Approval is the only way a photo becomes visible to teammates. A new
-- upload while one is approved keeps the old approved photo visible until
-- the new one is reviewed; 'removed' takes the photo down immediately.
create or replace function public.workers_sync_approved_photo()
returns trigger
language plpgsql
set search_path = ''
as $$
begin
  if new.photo_status = 'approved' then
    new.approved_photo_path := new.photo_path;
  elsif new.photo_status = 'removed' then
    new.approved_photo_path := null;
  end if;
  return new;
end;
$$;

drop trigger if exists workers_sync_approved_photo on public.workers;
create trigger workers_sync_approved_photo
  before insert or update on public.workers
  for each row execute function public.workers_sync_approved_photo();

alter table public.workers enable row level security;

-- The app may read the directory (names, ids, approved photos) but never the
-- claim code, the review state or who claimed whom, and can never write.
revoke all on public.workers from anon, authenticated;
grant select (id, employee_id, name, name_hi, approved_photo_path, device_ids,
              active)
  on public.workers to authenticated;

drop policy if exists "Workers read the active directory" on public.workers;
create policy "Workers read the active directory"
  on public.workers for select
  to authenticated
  using (active);

-- ── helpers ────────────────────────────────────────────────────────────────

-- The worker this device has claimed, if any.
create or replace function public.my_worker_id()
returns uuid
language sql
stable
security definer
set search_path = ''
as $$
  select w.id
  from public.workers w
  where w.claimed_by = (select auth.uid()) and w.active
  order by w.claimed_at desc nulls last
  limit 1;
$$;

-- A reading or order may not be filed under an id that belongs to a worker
-- another device has claimed (stops one worker posting as a named colleague).
-- Ids nobody has claimed (workers without a profile) stay unrestricted.
create or replace function public.worker_id_allowed(p_worker_id text)
returns boolean
language sql
stable
security definer
set search_path = ''
as $$
  select not exists (
    select 1 from public.workers w
    where (w.id::text = p_worker_id or p_worker_id = any (w.device_ids))
      and w.claimed_by is distinct from (select auth.uid())
  );
$$;

-- ── claiming ───────────────────────────────────────────────────────────────

create table if not exists public.claim_attempts (
  id bigint generated always as identity primary key,
  user_id uuid not null,
  attempted_at timestamptz not null default now()
);
create index if not exists claim_attempts_at_idx
  on public.claim_attempts (attempted_at desc);
alter table public.claim_attempts enable row level security;
revoke all on public.claim_attempts from anon, authenticated;

create or replace function public.profile_json(p_id uuid)
returns jsonb
language sql
stable
security definer
set search_path = ''
as $$
  select jsonb_build_object(
    'worker_id', w.id,
    'employee_id', w.employee_id,
    'name', w.name,
    'name_hi', w.name_hi,
    'photo_status', w.photo_status,
    'photo_path', w.photo_path,
    'approved_photo_path', w.approved_photo_path,
    'device_ids', to_jsonb(w.device_ids)
  )
  from public.workers w
  where w.id = p_id;
$$;
revoke all on function public.profile_json(uuid) from public, anon, authenticated;

-- Link this device to the worker that owns the code. Returns
-- {ok: true, profile: {...}} or {ok: false, error: 'invalid' | 'too_many'}.
-- (Errors are returned, not raised, so the failed attempt is still recorded.)
-- p_device_id is the id the app stamps on this install's readings.
create or replace function public.claim_worker(p_code text, p_device_id text)
returns jsonb
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_uid uuid := (select auth.uid());
  v_norm text := upper(regexp_replace(coalesce(p_code, ''), '[^0-9A-Za-z]', '', 'g'));
  v_id uuid;
begin
  if v_uid is null then
    return jsonb_build_object('ok', false, 'error', 'invalid');
  end if;

  delete from public.claim_attempts where attempted_at < now() - interval '1 day';

  -- Guessing guard: a few tries per device, and a cap across all devices
  -- (anonymous sign-ins are free, so a per-device limit alone isn't enough).
  if (select count(*) from public.claim_attempts
        where user_id = v_uid and attempted_at > now() - interval '10 minutes') >= 5
     or (select count(*) from public.claim_attempts
        where attempted_at > now() - interval '10 minutes') >= 60 then
    return jsonb_build_object('ok', false, 'error', 'too_many');
  end if;

  select w.id into v_id
  from public.workers w
  where w.active
    and length(v_norm) = 10
    and replace(w.claim_code, '-', '') = v_norm;

  if v_id is null then
    insert into public.claim_attempts (user_id) values (v_uid);
    return jsonb_build_object('ok', false, 'error', 'invalid');
  end if;

  -- Re-claiming (new phone, reinstall) moves the identity to this device.
  -- The device id belongs to one worker at a time; keep the 10 newest.
  if p_device_id is not null and char_length(p_device_id) between 1 and 64 then
    update public.workers
       set device_ids = array_remove(device_ids, p_device_id)
     where id <> v_id and p_device_id = any (device_ids);
    update public.workers
       set claimed_by = v_uid,
           claimed_at = now(),
           device_ids = (
             select coalesce(array_agg(d order by n), '{}')
             from (
               select d, n from unnest(
                 array_append(array_remove(device_ids, p_device_id), p_device_id)
               ) with ordinality as t(d, n)
               order by n desc limit 10
             ) x
           )
     where id = v_id;
  else
    update public.workers
       set claimed_by = v_uid, claimed_at = now()
     where id = v_id;
  end if;

  return jsonb_build_object('ok', true, 'profile', public.profile_json(v_id));
end;
$$;

create or replace function public.my_profile()
returns jsonb
language sql
stable
security definer
set search_path = ''
as $$
  select public.profile_json(public.my_worker_id());
$$;

-- Register an uploaded photo for review. The file must already be in the
-- bucket, under this worker's own folder.
create or replace function public.submit_photo(p_path text)
returns jsonb
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_id uuid := public.my_worker_id();
begin
  if v_id is null then
    raise exception 'not_linked' using errcode = 'P0001';
  end if;
  if p_path is null or p_path !~ ('^' || v_id::text || '/[0-9a-f-]{36}\.jpg$') then
    raise exception 'bad_path' using errcode = 'P0001';
  end if;
  if not exists (
    select 1 from storage.objects o
    where o.bucket_id = 'worker-photos' and o.name = p_path
  ) then
    raise exception 'missing_file' using errcode = 'P0001';
  end if;

  update public.workers
     set photo_path = p_path, photo_status = 'pending'
   where id = v_id;

  return public.profile_json(v_id);
end;
$$;

revoke all on function public.my_worker_id() from public, anon;
revoke all on function public.worker_id_allowed(text) from public, anon;
revoke all on function public.claim_worker(text, text) from public, anon;
revoke all on function public.my_profile() from public, anon;
revoke all on function public.submit_photo(text) from public, anon;
grant execute on function public.my_worker_id() to authenticated;
grant execute on function public.worker_id_allowed(text) to authenticated;
grant execute on function public.claim_worker(text, text) to authenticated;
grant execute on function public.my_profile() to authenticated;
grant execute on function public.submit_photo(text) to authenticated;

-- ── no posting as a colleague ──────────────────────────────────────────────

drop policy if exists "Workers insert own readings" on public.dosimeter_logs;
create policy "Workers insert own readings"
  on public.dosimeter_logs for insert
  to authenticated
  with check (
    user_id = (select auth.uid())
    and created_at <= now() + interval '10 minutes'
    and public.worker_id_allowed(worker_id)
  );

drop policy if exists "Workers issue evacuation orders as themselves"
  on public.evacuation_orders;
create policy "Workers issue evacuation orders as themselves"
  on public.evacuation_orders for insert
  to authenticated
  with check (
    issued_by = (select auth.uid())
    and cleared_at is null
    and issued_at between now() - interval '1 minute'
                      and now() + interval '1 minute'
    and public.worker_id_allowed(worker_id)
  );

-- ── photo storage ──────────────────────────────────────────────────────────

insert into storage.buckets (id, name, public, file_size_limit, allowed_mime_types)
values ('worker-photos', 'worker-photos', false, 204800, array['image/jpeg'])
on conflict (id) do update
  set public = false,
      file_size_limit = 204800,
      allowed_mime_types = array['image/jpeg'];

drop policy if exists "Workers upload their own photo" on storage.objects;
drop policy if exists "Workers read approved photos and their own" on storage.objects;

-- Insert-only, one folder per worker, unique file names: nobody can replace
-- a photo that has already been approved.
create policy "Workers upload their own photo"
  on storage.objects for insert
  to authenticated
  with check (
    bucket_id = 'worker-photos'
    and (storage.foldername(name))[1] = (select public.my_worker_id())::text
  );

create policy "Workers read approved photos and their own"
  on storage.objects for select
  to authenticated
  using (
    bucket_id = 'worker-photos'
    and (
      (storage.foldername(name))[1] = (select public.my_worker_id())::text
      or name in (
        select w.approved_photo_path from public.workers w
        where w.active and w.approved_photo_path is not null
      )
    )
  );
