-- ============================================================
--  العلا فارما — المرحلة الخامسة (Phase 5)
--  محادثات الصيدلاني: نص + صور + صوت + إشعارات قراءة + Realtime
--
--  شغّل هذا الملف مرة واحدة في: Supabase Dashboard > SQL Editor
--  الملف آمن لإعادة التشغيل (idempotent) ولا يحذف أي بيانات موجودة.
--
--  يعيد استخدام:
--    • public.consultations و public.consultation_messages
--    • public.profiles / Supabase Auth / public.is_admin()
--    • جدول الإشعارات الموجود
--    • Realtime الموجود في المشروع
--
--  يضيف فقط الحقول والسياسات والـ Bucket اللازمة للمحادثات.
-- ============================================================

-- ------------------------------------------------------------
-- 1) بيانات إضافية للمحادثة (دون المساس بالبيانات القديمة)
-- ------------------------------------------------------------
alter table public.consultations
  add column if not exists pharmacist_id bigint
    references public.profiles(id) on delete set null,
  add column if not exists last_message_at timestamptz,
  add column if not exists last_message_preview text not null default '',
  add column if not exists last_message_sender text,
  add column if not exists user_unread_count integer not null default 0,
  add column if not exists pharmacist_unread_count integer not null default 0,
  add column if not exists user_last_read_at timestamptz,
  add column if not exists pharmacist_last_read_at timestamptz,
  add column if not exists updated_at timestamptz not null default now();

create index if not exists consultations_pharmacist_idx
  on public.consultations(pharmacist_id);
create index if not exists consultations_last_message_idx
  on public.consultations(last_message_at desc);

alter table public.consultation_messages
  add column if not exists kind text not null default 'text',
  add column if not exists media_path text,
  add column if not exists media_mime text,
  add column if not exists media_name text,
  add column if not exists media_size bigint,
  add column if not exists duration_ms integer,
  add column if not exists width integer,
  add column if not exists height integer,
  add column if not exists read_by_user_at timestamptz,
  add column if not exists read_by_pharmacist_at timestamptz,
  add column if not exists delivered_at timestamptz default now(),
  add column if not exists client_id text;

do $$
begin
  if not exists (
    select 1 from pg_constraint
    where conname = 'consultation_messages_kind_check'
  ) then
    alter table public.consultation_messages
      add constraint consultation_messages_kind_check
      check (kind in ('text', 'image', 'audio', 'file', 'system'));
  end if;
end $$;

create index if not exists consultation_messages_media_idx
  on public.consultation_messages(consultation_id, kind);

-- تعبئة بيانات آخر رسالة للمحادثات الموجودة مسبقاً.
with latest as (
  select distinct on (m.consultation_id)
    m.consultation_id,
    m.sender,
    m.kind,
    m.body,
    m.created_at
  from public.consultation_messages m
  order by m.consultation_id, m.created_at desc
)
update public.consultations c
set
  last_message_at = latest.created_at,
  last_message_sender = latest.sender,
  last_message_preview = case latest.kind
    when 'image' then '📷 صورة'
    when 'audio' then '🎤 رسالة صوتية'
    when 'file' then '📎 مرفق'
    else left(coalesce(latest.body, ''), 160)
  end,
  updated_at = coalesce(c.updated_at, latest.created_at, now())
from latest
where c.id = latest.consultation_id;

-- ------------------------------------------------------------
-- 2) تحديث ملخص المحادثة وعدّادات غير المقروء تلقائياً
-- ------------------------------------------------------------
create or replace function public.touch_consultation_message_summary()
returns trigger
language plpgsql
security definer
set search_path = public
as $$
declare
  v_preview text;
  v_pharmacist bigint;
begin
  v_preview := case new.kind
    when 'image' then '📷 صورة'
    when 'audio' then '🎤 رسالة صوتية'
    when 'file' then '📎 مرفق'
    else left(coalesce(new.body, ''), 160)
  end;

  -- أول رد من الصيدلاني يربط المحادثة بحسابه ويحوّلها إلى "قيد المتابعة".
  if new.sender = 'pharmacist' then
    select id into v_pharmacist
    from public.profiles
    where auth_id = auth.uid() and role = 'admin'
    limit 1;
  end if;

  update public.consultations
  set
    last_message_at = new.created_at,
    last_message_preview = v_preview,
    last_message_sender = new.sender,
    user_unread_count = case
      when new.sender = 'pharmacist' then user_unread_count + 1
      else user_unread_count
    end,
    pharmacist_unread_count = case
      when new.sender = 'user' then pharmacist_unread_count + 1
      else pharmacist_unread_count
    end,
    pharmacist_id = coalesce(
      case when new.sender = 'pharmacist' then v_pharmacist else null end,
      pharmacist_id
    ),
    status = case
      when new.sender = 'pharmacist' and status = 'pending' then 'accepted'
      else status
    end,
    updated_at = now()
  where id = new.consultation_id;

  return new;
end;
$$;

drop trigger if exists consultation_messages_touch_summary
  on public.consultation_messages;
create trigger consultation_messages_touch_summary
after insert on public.consultation_messages
for each row execute function public.touch_consultation_message_summary();

-- إشعار داخل التطبيق للعميل عند وصول رد من الصيدلاني.
create or replace function public.notify_chat_reply()
returns trigger
language plpgsql
security definer
set search_path = public
as $$
declare
  v_user bigint;
  v_body text;
begin
  if new.sender <> 'pharmacist' then
    return new;
  end if;

  select user_id into v_user
  from public.consultations
  where id = new.consultation_id;

  if v_user is null then
    return new;
  end if;

  v_body := case new.kind
    when 'image' then 'أرسل لك الصيدلاني صورة جديدة في المحادثة.'
    when 'audio' then 'أرسل لك الصيدلاني رسالة صوتية جديدة.'
    when 'file' then 'أرسل لك الصيدلاني مرفقاً جديداً.'
    else left(coalesce(new.body, 'رد جديد من الصيدلاني'), 120)
  end;

  insert into public.notifications (user_id, title, body)
  values (v_user, 'رد جديد من الصيدلاني', v_body);

  return new;
end;
$$;

drop trigger if exists consultation_messages_notify_reply
  on public.consultation_messages;
create trigger consultation_messages_notify_reply
after insert on public.consultation_messages
for each row execute function public.notify_chat_reply();

-- ------------------------------------------------------------
-- 3) علامات القراءة
-- ------------------------------------------------------------
create or replace function public.mark_consultation_read(
  p_consultation_id bigint,
  p_as_pharmacist boolean default false
)
returns void
language plpgsql
security definer
set search_path = public
as $$
declare
  v_user bigint := public.current_profile_id();
  v_admin boolean := public.is_admin();
begin
  if p_as_pharmacist and v_admin then
    update public.consultation_messages
    set read_by_pharmacist_at = now()
    where consultation_id = p_consultation_id
      and sender = 'user'
      and read_by_pharmacist_at is null;

    update public.consultations
    set
      pharmacist_unread_count = 0,
      pharmacist_last_read_at = now(),
      updated_at = now()
    where id = p_consultation_id;
    return;
  end if;

  if v_user is null or not exists (
    select 1 from public.consultations
    where id = p_consultation_id and user_id = v_user
  ) then
    raise exception 'not allowed';
  end if;

  update public.consultation_messages
  set read_by_user_at = now()
  where consultation_id = p_consultation_id
    and sender = 'pharmacist'
    and read_by_user_at is null;

  update public.consultations
  set
    user_unread_count = 0,
    user_last_read_at = now(),
    updated_at = now()
  where id = p_consultation_id and user_id = v_user;
end;
$$;

grant execute on function public.mark_consultation_read(bigint, boolean)
  to authenticated;

-- ------------------------------------------------------------
-- 4) تحديث updated_at تلقائياً
-- ------------------------------------------------------------
drop trigger if exists consultations_touch_updated_at on public.consultations;
create trigger consultations_touch_updated_at
before update on public.consultations
for each row execute function public.touch_updated_at();

-- ------------------------------------------------------------
-- 5) Bucket خاص لصور ورسائل المحادثة الصوتية
--    المسار: <user_profile_id>/<consultation_id>/<timestamp>_<file>
-- ------------------------------------------------------------
insert into storage.buckets (
  id,
  name,
  public,
  file_size_limit,
  allowed_mime_types
)
values (
  'chat-media',
  'chat-media',
  false,
  15728640,
  array[
    'image/jpeg', 'image/png', 'image/webp', 'image/heic', 'image/heif',
    'image/gif', 'audio/mp4', 'audio/x-m4a', 'audio/m4a', 'audio/aac',
    'audio/mpeg', 'audio/webm', 'audio/ogg', 'audio/wav'
  ]
)
on conflict (id) do update
set public = excluded.public,
    file_size_limit = excluded.file_size_limit,
    allowed_mime_types = excluded.allowed_mime_types;

drop policy if exists chat_media_insert on storage.objects;
create policy chat_media_insert on storage.objects
  for insert to authenticated
  with check (
    bucket_id = 'chat-media'
    and (
      public.is_admin()
      or (storage.foldername(name))[1] = public.current_profile_id()::text
    )
  );

drop policy if exists chat_media_read on storage.objects;
create policy chat_media_read on storage.objects
  for select to authenticated
  using (
    bucket_id = 'chat-media'
    and (
      public.is_admin()
      or (storage.foldername(name))[1] = public.current_profile_id()::text
    )
  );

drop policy if exists chat_media_update on storage.objects;
create policy chat_media_update on storage.objects
  for update to authenticated
  using (
    bucket_id = 'chat-media'
    and (
      public.is_admin()
      or (storage.foldername(name))[1] = public.current_profile_id()::text
    )
  )
  with check (
    bucket_id = 'chat-media'
    and (
      public.is_admin()
      or (storage.foldername(name))[1] = public.current_profile_id()::text
    )
  );

drop policy if exists chat_media_delete on storage.objects;
create policy chat_media_delete on storage.objects
  for delete to authenticated
  using (
    bucket_id = 'chat-media'
    and (
      public.is_admin()
      or (storage.foldername(name))[1] = public.current_profile_id()::text
    )
  );

-- ------------------------------------------------------------
-- 6) Realtime للمحادثات والرسائل
-- ------------------------------------------------------------
alter table public.consultation_messages replica identity full;

do $$
begin
  if exists (
    select 1 from pg_publication where pubname = 'supabase_realtime'
  ) then
    if not exists (
      select 1 from pg_publication_tables
      where pubname = 'supabase_realtime'
        and schemaname = 'public'
        and tablename = 'consultations'
    ) then
      execute 'alter publication supabase_realtime add table public.consultations';
    end if;

    if not exists (
      select 1 from pg_publication_tables
      where pubname = 'supabase_realtime'
        and schemaname = 'public'
        and tablename = 'consultation_messages'
    ) then
      execute 'alter publication supabase_realtime add table public.consultation_messages';
    end if;
  end if;
end $$;

-- ------------------------------------------------------------
-- 7) تحقق سريع
-- ------------------------------------------------------------
select id, user_id, status, pharmacist_id, last_message_at,
       user_unread_count, pharmacist_unread_count
from public.consultations
order by coalesce(last_message_at, created_at) desc
limit 20;
