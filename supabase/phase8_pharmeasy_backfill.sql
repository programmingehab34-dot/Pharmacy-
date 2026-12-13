-- ============================================================
--  Pharmeasy — Phase 8: Original tenant + backfill
--
--  Run after phase7_pharmeasy_foundation.sql on the existing
--  single-tenant database. This file is idempotent.
--
--  It:
--    - creates the original AlOla pharmacy tenant;
--    - preserves all existing row IDs, owners and timestamps;
--    - backfills pharmacy_id on existing tenant-owned rows;
--    - maps existing profile.role = 'admin' accounts to memberships;
--    - seeds categories/cities/districts from existing data;
--    - backfills the synchronized inventory read model;
--    - validates that required tenant keys are present.
--
--  It does NOT:
--    - grant platform administrator access to any existing admin;
--    - delete, rename or truncate data;
--    - install RLS policies (phase9) or new RPCs (phase10).
-- ============================================================

do $$
begin
  if to_regclass('public.pharmacies') is null
     or to_regclass('public.pharmacy_members') is null
     or to_regclass('public.inventory') is null then
    raise exception
      'Run supabase/phase7_pharmeasy_foundation.sql before phase8_pharmeasy_backfill.sql.';
  end if;
end $$;

-- ------------------------------------------------------------
-- 1) Reference data from existing rows
-- ------------------------------------------------------------
insert into public.categories (slug, name_ar, name_en, sort_order)
select v.slug, v.name_ar, v.name_en, v.sort_order
from (values
  ('analgesics',           'مسكنات',            'Analgesics',            10),
  ('vitamins',             'فيتامينات',          'Vitamins',              20),
  ('skincare',             'العناية بالبشرة',    'Skincare',              30),
  ('mother-baby',          'الأم والطفل',        'Mother & Baby',         40),
  ('diabetes',             'السكري',             'Diabetes',              50),
  ('heart-blood-pressure', 'القلب والضغط',       'Heart & Blood Pressure',60),
  ('respiratory',          'الجهاز التنفسي',     'Respiratory',           70),
  ('antibiotics',          'مضادات حيوية',       'Antibiotics',           80),
  ('digestive',            'الهضم والمعدة',      'Digestive',             90),
  ('allergy',              'الحساسية',           'Allergy',              100)
) as v(slug, name_ar, name_en, sort_order)
where not exists (
  select 1 from public.categories c
  where lower(c.name_ar) = lower(v.name_ar)
);

-- Preserve any category that is not in the known mapping.
insert into public.categories (slug, name_ar, name_en, sort_order)
select
  'legacy-' || substr(md5(p.category), 1, 12),
  p.category,
  '',
  1000
from (
  select distinct btrim(category) as category
  from public.products
  where btrim(category) <> ''
) p
where not exists (
  select 1 from public.categories c
  where lower(c.name_ar) = lower(p.category)
);

update public.products p
   set category_id = c.id
  from public.categories c
 where p.category_id is null
   and lower(c.name_ar) = lower(btrim(p.category));

insert into public.cities (name_ar)
select distinct btrim(city)
from public.addresses
where btrim(city) <> ''
on conflict (lower(name_ar)) do nothing;

update public.addresses a
   set city_id = c.id
  from public.cities c
 where a.city_id is null
   and lower(btrim(a.city)) = lower(btrim(c.name_ar));

insert into public.districts (city_id, name_ar)
select distinct c.id, btrim(a.district)
from public.addresses a
join public.cities c
  on lower(btrim(a.city)) = lower(btrim(c.name_ar))
where btrim(a.district) <> ''
on conflict (city_id, lower(name_ar)) do nothing;

update public.addresses a
   set district_id = d.id
  from public.districts d
  join public.cities c on c.id = d.city_id
 where a.district_id is null
   and a.city_id = c.id
   and lower(btrim(a.district)) = lower(btrim(d.name_ar));

-- ------------------------------------------------------------
-- 2) Create the original pharmacy tenant
-- ------------------------------------------------------------
do $$
declare
  v_pharmacy_id bigint;
  v_owner_id bigint;
  v_phone text;
  v_address text;
  v_currency text;
  v_delivery_fee numeric(12, 2);
  v_free_delivery numeric(12, 2);
  v_support_hours text;
begin
  select id into v_pharmacy_id
  from public.pharmacies
  where lower(slug) = 'alola-pharmacy';

  select p.id into v_owner_id
  from public.profiles p
  where p.role = 'admin'
  order by p.id
  limit 1;

  select coalesce(s.value #>> '{}', '')
    into v_phone
    from public.app_settings s
   where s.key = 'pharmacy_phone';

  select coalesce(s.value #>> '{}', '')
    into v_address
    from public.app_settings s
   where s.key = 'pharmacy_address';

  select coalesce(s.value #>> '{}', 'YER')
    into v_currency
    from public.app_settings s
   where s.key = 'currency';

  select coalesce(
           case
             when s.value #>> '{}' ~ '^[0-9]+(\.[0-9]+)?$'
               then (s.value #>> '{}')::numeric
             else null
           end,
           1000
         )
    into v_delivery_fee
    from public.app_settings s
   where s.key = 'delivery_fee';

  select coalesce(
           case
             when s.value #>> '{}' ~ '^[0-9]+(\.[0-9]+)?$'
               then (s.value #>> '{}')::numeric
             else null
           end,
           10000
         )
    into v_free_delivery
    from public.app_settings s
   where s.key = 'free_delivery_threshold';

  select coalesce(s.value #>> '{}', '')
    into v_support_hours
    from public.app_settings s
   where s.key = 'support_hours';

  if v_pharmacy_id is null then
    insert into public.pharmacies (
      slug, name, legal_name, description,
      phone, address_text, status,
      owner_profile_id, approved_at
    )
    values (
      'alola-pharmacy',
      'العلا فارما',
      'العلا فارما',
      'الصيدلية الأصلية على منصة Pharmeasy. بياناتها وتاريخها محفوظة كما هي.',
      nullif(v_phone, ''),
      nullif(v_address, ''),
      'approved',
      v_owner_id,
      now()
    )
    returning id into v_pharmacy_id;
  else
    update public.pharmacies
       set name = case when name is null or btrim(name) = '' then 'العلا فارما' else name end,
           status = case when status = 'draft' then 'approved' else status end,
           approved_at = coalesce(approved_at, now()),
           owner_profile_id = coalesce(owner_profile_id, v_owner_id),
           updated_at = now()
     where id = v_pharmacy_id;
  end if;

  insert into public.pharmacy_settings (
    pharmacy_id, currency, delivery_fee, free_delivery_threshold,
    support_phone, support_hours
  )
  values (
    v_pharmacy_id,
    coalesce(nullif(v_currency, ''), 'YER'),
    greatest(coalesce(v_delivery_fee, 1000), 0),
    greatest(coalesce(v_free_delivery, 10000), 0),
    nullif(v_phone, ''),
    nullif(v_support_hours, '')
  )
  on conflict (pharmacy_id) do nothing;
end $$;

-- ------------------------------------------------------------
-- 3) Backfill tenant keys (preserve existing non-null values)
-- ------------------------------------------------------------
do $$
declare
  v_pharmacy_id bigint;
begin
  select id into v_pharmacy_id
  from public.pharmacies
  where lower(slug) = 'alola-pharmacy';

  if v_pharmacy_id is null then
    raise exception 'Original pharmacy row was not created.';
  end if;

  update public.products
     set pharmacy_id = v_pharmacy_id
   where pharmacy_id is null;

  update public.cart_items ci
     set pharmacy_id = p.pharmacy_id
    from public.products p
   where ci.product_id = p.id
     and ci.pharmacy_id is null;

  update public.orders
     set pharmacy_id = v_pharmacy_id
   where pharmacy_id is null;

  update public.order_items oi
     set pharmacy_id = o.pharmacy_id
    from public.orders o
   where oi.order_id = o.id
     and oi.pharmacy_id is null;

  update public.order_status_history h
     set pharmacy_id = o.pharmacy_id
    from public.orders o
   where h.order_id = o.id
     and h.pharmacy_id is null;

  update public.consultations
     set pharmacy_id = v_pharmacy_id
   where pharmacy_id is null;

  update public.consultation_messages m
     set pharmacy_id = c.pharmacy_id,
         sender_profile_id = case
           when m.sender_profile_id is not null then m.sender_profile_id
           when m.sender = 'user' then c.user_id
           when m.sender = 'pharmacist' then c.pharmacist_id
           else null
         end
    from public.consultations c
   where m.consultation_id = c.id
     and (m.pharmacy_id is null or m.sender_profile_id is null);

  update public.prescriptions
     set pharmacy_id = v_pharmacy_id
   where pharmacy_id is null;

  update public.support_tickets
     set pharmacy_id = v_pharmacy_id
   where pharmacy_id is null;

  update public.admin_notifications
     set pharmacy_id = v_pharmacy_id,
         scope = coalesce(scope, 'pharmacy')
   where pharmacy_id is null;

  -- Customer notifications remain user-owned and may legitimately
  -- have no pharmacy scope. They are not forced into the tenant.
end $$;

-- ------------------------------------------------------------
-- 4) Membership backfill for existing pharmacy administrators
--
--  Existing profiles.role = 'admin' was the single-tenant pharmacy
--  administrator. It is mapped to a pharmacy membership. It is NOT
--  mapped to platform_admins.
-- ------------------------------------------------------------
do $$
declare
  v_pharmacy_id bigint;
  v_owner_id bigint;
  v_full_permissions jsonb := jsonb_build_object(
    'pharmacy.profile.view', true,
    'pharmacy.profile.edit', true,
    'pharmacy.settings.view', true,
    'pharmacy.settings.edit', true,
    'members.view', true,
    'members.manage', true,
    'products.view', true,
    'products.manage', true,
    'inventory.view', true,
    'inventory.adjust', true,
    'orders.view', true,
    'orders.update', true,
    'orders.cancel', true,
    'prescriptions.view', true,
    'prescriptions.review', true,
    'chat.view', true,
    'chat.reply', true,
    'reports.view', true,
    'audit.view', true,
    'subscription.view', true,
    'subscription.manage', true
  );
  v_manager_permissions jsonb := jsonb_build_object(
    'pharmacy.profile.view', true,
    'pharmacy.profile.edit', true,
    'pharmacy.settings.view', true,
    'pharmacy.settings.edit', true,
    'members.view', true,
    'members.manage', true,
    'products.view', true,
    'products.manage', true,
    'inventory.view', true,
    'inventory.adjust', true,
    'orders.view', true,
    'orders.update', true,
    'orders.cancel', true,
    'prescriptions.view', true,
    'prescriptions.review', true,
    'chat.view', true,
    'chat.reply', true,
    'reports.view', true,
    'audit.view', true,
    'subscription.view', true,
    'subscription.manage', false
  );
  v_admin record;
  v_index integer := 0;
begin
  select id into v_pharmacy_id
  from public.pharmacies
  where lower(slug) = 'alola-pharmacy';

  for v_admin in
    select id
    from public.profiles
    where role = 'admin'
    order by id
  loop
    v_index := v_index + 1;

    insert into public.pharmacy_members (
      pharmacy_id, profile_id, role, permissions, status,
      invited_at, accepted_at
    )
    values (
      v_pharmacy_id,
      v_admin.id,
      case when v_index = 1 then 'owner' else 'manager' end,
      case when v_index = 1 then v_full_permissions else v_manager_permissions end,
      'active',
      now(),
      now()
    )
    on conflict (pharmacy_id, profile_id) do nothing;
  end loop;

  select profile_id into v_owner_id
  from public.pharmacy_members
  where pharmacy_id = v_pharmacy_id
    and role = 'owner'
    and status = 'active'
  limit 1;

  if v_owner_id is not null then
    update public.pharmacies
       set owner_profile_id = v_owner_id,
           updated_at = now()
     where id = v_pharmacy_id;
  end if;
end $$;

-- ------------------------------------------------------------
-- 5) Inventory read-model backfill
-- ------------------------------------------------------------
insert into public.inventory (
  pharmacy_id, product_id, quantity_on_hand, low_stock_threshold, updated_at
)
select
  p.pharmacy_id,
  p.id,
  greatest(p.stock, 0),
  10,
  now()
from public.products p
where p.pharmacy_id is not null
on conflict (product_id) do update
  set pharmacy_id = excluded.pharmacy_id,
      quantity_on_hand = excluded.quantity_on_hand,
      updated_at = now();

-- ------------------------------------------------------------
-- 6) Validation
-- ------------------------------------------------------------
do $$
declare
  v_missing bigint;
begin
  select count(*) into v_missing from public.products where pharmacy_id is null;
  if v_missing > 0 then
    raise exception 'Backfill incomplete: % products have no pharmacy_id', v_missing;
  end if;

  select count(*) into v_missing from public.cart_items where pharmacy_id is null;
  if v_missing > 0 then
    raise exception 'Backfill incomplete: % cart_items have no pharmacy_id', v_missing;
  end if;

  select count(*) into v_missing from public.orders where pharmacy_id is null;
  if v_missing > 0 then
    raise exception 'Backfill incomplete: % orders have no pharmacy_id', v_missing;
  end if;

  select count(*) into v_missing from public.order_items where pharmacy_id is null;
  if v_missing > 0 then
    raise exception 'Backfill incomplete: % order_items have no pharmacy_id', v_missing;
  end if;

  select count(*) into v_missing from public.order_status_history where pharmacy_id is null;
  if v_missing > 0 then
    raise exception 'Backfill incomplete: % order_status_history rows have no pharmacy_id', v_missing;
  end if;

  select count(*) into v_missing from public.consultations where pharmacy_id is null;
  if v_missing > 0 then
    raise exception 'Backfill incomplete: % consultations have no pharmacy_id', v_missing;
  end if;

  select count(*) into v_missing from public.consultation_messages where pharmacy_id is null;
  if v_missing > 0 then
    raise exception 'Backfill incomplete: % consultation_messages have no pharmacy_id', v_missing;
  end if;

  select count(*) into v_missing from public.prescriptions where pharmacy_id is null;
  if v_missing > 0 then
    raise exception 'Backfill incomplete: % prescriptions have no pharmacy_id', v_missing;
  end if;

  select count(*) into v_missing from public.support_tickets where pharmacy_id is null;
  if v_missing > 0 then
    raise exception 'Backfill incomplete: % support_tickets have no pharmacy_id', v_missing;
  end if;

  select count(*) into v_missing from public.admin_notifications where pharmacy_id is null;
  if v_missing > 0 then
    raise exception 'Backfill incomplete: % admin_notifications have no pharmacy_id', v_missing;
  end if;

  select count(*) into v_missing
  from public.products p
  where p.pharmacy_id is not null
    and not exists (
      select 1 from public.inventory i where i.product_id = p.id
    );
  if v_missing > 0 then
    raise exception 'Inventory backfill incomplete: % products have no inventory row', v_missing;
  end if;
end $$;

-- ------------------------------------------------------------
-- 7) Explicit platform-admin bootstrap (manual, not executed)
--
--  Existing pharmacy admins are deliberately not platform admins.
--  After verifying a real account, a trusted operator may run:
--
--    insert into public.platform_admins (profile_id, role)
--    select id, 'super_admin'
--    from public.profiles
--    where lower(email) = lower('REPLACE_WITH_VERIFIED_EMAIL')
--    on conflict (profile_id) do update
--      set role = 'super_admin', is_active = true;
--
--  This requires service_role / SQL Editor access and is audited by
--  the phase10 platform RPCs. Do not expose it as a client action.
-- ------------------------------------------------------------

-- ------------------------------------------------------------
-- 8) Verification snapshot (safe to run repeatedly)
-- ------------------------------------------------------------
select
  (select id from public.pharmacies where lower(slug) = 'alola-pharmacy') as original_pharmacy_id,
  (select count(*) from public.pharmacies) as pharmacies,
  (select count(*) from public.pharmacy_members) as pharmacy_members,
  (select count(*) from public.products where pharmacy_id is null) as products_without_tenant,
  (select count(*) from public.orders where pharmacy_id is null) as orders_without_tenant,
  (select count(*) from public.consultations where pharmacy_id is null) as consultations_without_tenant,
  (select count(*) from public.platform_admins) as platform_admins;

notify pgrst, 'reload schema';
