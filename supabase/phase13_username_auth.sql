-- ============================================================
-- Pharmeasy Phase 13 — secure username authentication support
-- Additive only. Requires phases 7-12 to be applied first.
-- ============================================================

-- Normalized, unique usernames for pharmacy owners/staff.
do $$
begin
  if not exists (
    select 1 from pg_constraint where conname = 'profiles_username_normalized_check'
  ) then
    alter table public.profiles
      add constraint profiles_username_normalized_check
      check (
        username is null
        or (length(btrim(username)) between 3 and 32
            and btrim(username) ~ '^[a-z0-9._-]+$')
      );
  end if;
end $$;

create unique index if not exists profiles_username_lower_uidx
  on public.profiles (lower(btrim(username)))
  where username is not null;

-- Rate-limit state for username login. Keys are hashed by the Edge Function;
-- no raw username or client IP is stored here.
create table if not exists public.username_login_attempts (
  bucket_key text primary key,
  attempt_count integer not null default 0,
  window_started_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

alter table public.username_login_attempts enable row level security;

drop trigger if exists username_login_attempts_touch_updated_at
  on public.username_login_attempts;
create trigger username_login_attempts_touch_updated_at
  before update on public.username_login_attempts
  for each row execute function public.touch_updated_at();

revoke all on table public.username_login_attempts from anon, authenticated;
grant select, insert, update, delete on public.username_login_attempts to service_role;

-- Atomic reservation of a rate-limit slot. Returns true when the attempt is
-- allowed. The Edge Function calls this with the service-role key, which is
-- never shipped to Flutter or React clients.
create or replace function public.reserve_username_login_attempt(
  p_bucket_key text,
  p_max_attempts integer default 8,
  p_window_seconds integer default 900
)
returns boolean
language plpgsql
security definer
set search_path = public
as $$
declare
  v_row public.username_login_attempts%rowtype;
begin
  if p_bucket_key is null or btrim(p_bucket_key) = '' then
    return false;
  end if;

  select * into v_row
  from public.username_login_attempts
  where bucket_key = p_bucket_key
  for update;

  if not found then
    insert into public.username_login_attempts (bucket_key, attempt_count, window_started_at)
    values (p_bucket_key, 1, now());
    return true;
  end if;

  if now() - v_row.window_started_at > make_interval(secs => p_window_seconds) then
    update public.username_login_attempts
       set attempt_count = 1,
           window_started_at = now()
     where bucket_key = p_bucket_key;
    return true;
  end if;

  if v_row.attempt_count >= p_max_attempts then
    return false;
  end if;

  update public.username_login_attempts
     set attempt_count = attempt_count + 1
   where bucket_key = p_bucket_key;
  return true;
end;
$$;

create or replace function public.clear_username_login_attempt(
  p_bucket_key text
)
returns void
language plpgsql
security definer
set search_path = public
as $$
begin
  delete from public.username_login_attempts where bucket_key = p_bucket_key;
end;
$$;

revoke all on function public.reserve_username_login_attempt(text, integer, integer) from public;
grant execute on function public.reserve_username_login_attempt(text, integer, integer) to service_role;
revoke all on function public.clear_username_login_attempt(text) from public;
grant execute on function public.clear_username_login_attempt(text) to service_role;
