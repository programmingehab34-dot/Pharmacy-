-- ============================================================
--  العلا فارما — المرحلة الثالثة (Phase 3)
--  شغّل هذا الملف مرة واحدة في Supabase SQL Editor.
--
--  ما يفعله:
--    1) ينشئ Bucket عاماً لصور المنتجات مع حد 5 ميجابايت.
--    2) يسمح للجميع بقراءة صور المنتجات، وللمدير فقط بالرفع والحذف.
--    3) يفعّل التحديثات اللحظية (Realtime) للطلبات والإشعارات
--       والمنتجات والوصفات والدعم والاستشارات.
--
--  آمن لإعادة التشغيل: كل الأوامر idempotent.
-- ============================================================

-- ------------------------------------------------------------
-- 1) Bucket صور المنتجات
-- ------------------------------------------------------------
insert into storage.buckets (
  id,
  name,
  public,
  file_size_limit,
  allowed_mime_types
)
values (
  'product-images',
  'product-images',
  true,
  5242880,
  array['image/jpeg', 'image/png', 'image/webp', 'image/heic', 'image/heif']
)
on conflict (id) do update
set public = excluded.public,
    file_size_limit = excluded.file_size_limit,
    allowed_mime_types = excluded.allowed_mime_types;

-- قراءة عامة للصور (التطبيق يعرضها بدون تسجيل دخول)
drop policy if exists product_images_public_read on storage.objects;
create policy product_images_public_read on storage.objects
  for select
  using (bucket_id = 'product-images');

-- المدير فقط يرفع/يستبدل/يحذف صور المنتجات
drop policy if exists product_images_admin_write on storage.objects;
create policy product_images_admin_write on storage.objects
  for all
  to authenticated
  using (bucket_id = 'product-images' and public.is_admin())
  with check (bucket_id = 'product-images' and public.is_admin());

-- ------------------------------------------------------------
-- 2) عمود صورة المنتج (موجود مسبقاً، هذا احتياط للتركيبات القديمة)
-- ------------------------------------------------------------
alter table public.products
  add column if not exists image_url text;

-- ------------------------------------------------------------
-- 3) تفعيل Realtime
--    Supabase ينشئ publication باسم supabase_realtime تلقائياً.
-- ------------------------------------------------------------
do $$
begin
  if not exists (
    select 1 from pg_publication where pubname = 'supabase_realtime'
  ) then
    create publication supabase_realtime;
  end if;
end $$;

do $$
declare
  t text;
begin
  foreach t in array array[
    'orders',
    'order_items',
    'products',
    'notifications',
    'prescriptions',
    'support_tickets',
    'consultations',
    'consultation_messages'
  ]
  loop
    if not exists (
      select 1
      from pg_publication_tables
      where pubname = 'supabase_realtime'
        and schemaname = 'public'
        and tablename = t
    ) then
      execute format(
        'alter publication supabase_realtime add table public.%I',
        t
      );
    end if;
  end loop;
end $$;

-- نحتاج السجل الكامل عند الحذف حتى يعرف التطبيق أي طلب حُذف.
alter table public.orders replica identity full;

-- ------------------------------------------------------------
-- 4) تحقق سريع
-- ------------------------------------------------------------
select id, public, file_size_limit, allowed_mime_types
from storage.buckets
where id = 'product-images';

select tablename
from pg_publication_tables
where pubname = 'supabase_realtime'
  and schemaname = 'public'
order by tablename;
