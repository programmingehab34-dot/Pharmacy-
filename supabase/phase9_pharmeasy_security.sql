-- ============================================================
--  Pharmeasy — Phase 9: Tenant-aware security
--
--  Run after:
--    phase7_pharmeasy_foundation.sql
--    phase8_pharmeasy_backfill.sql
--
--  This file replaces the single-tenant authorization model with:
--    - profile ownership + pharmacy membership + platform admin;
--    - tenant-aware RLS on every tenant-owned table;
--    - relationship-based customer profile visibility;
--    - tenant-aware Storage policies (including legacy paths);
--    - no direct client order updates;
--    - no global is_admin() data access.
--
--  It is intentionally a security migration: it drops old policies
--  and recreates them. It does not delete tables or rows.
-- ============================================================

-- ------------------------------------------------------------
-- 0) Preconditions
-- ------------------------------------------------------------
do $$
begin
  if to_regclass('public.pharmacies') is null
     or to_regclass('public.pharmacy_members') is null
     or to_regclass('public.platform_admins') is null
     or to_regclass('public.inventory') is null
     or to_regclass('public.audit_logs') is null then
    raise exception
      'Run phase7_pharmeasy_foundation.sql and phase8_pharmeasy_backfill.sql first.';
  end if;

  if not exists (
    select 1 from information_schema.columns
    where table_schema = 'public'
      and table_name = 'profiles'
      and column_name = 'account_status'
  ) then
    raise exception 'profiles.account_status is missing; run phase7 first.';
  end if;
end $$;

-- ------------------------------------------------------------
-- 1) Identity + authorization helpers
-- ------------------------------------------------------------

-- A suspended/disabled profile is treated as no profile for data access.
create or replace function public.current_profile_id()
returns bigint
language sql
stable
security definer
set search_path = public
as $$
  select id
  from public.profiles
  where auth_id = auth.uid()
    and account_status = 'active'
  limit 1;
$$;

create or replace function public.current_account_status()
returns text
language sql
stable
security definer
set search_path = public
as $$
  select coalesce(
    (select account_status from public.profiles where auth_id = auth.uid() limit 1),
    'anonymous'
  );
$$;

create or replace function public.is_platform_admin(p_role text default null)
returns boolean
language sql
stable
security definer
set search_path = public
as $$
  select exists (
    select 1
    from public.platform_admins pa
    join public.profiles p on p.id = pa.profile_id
    where p.auth_id = auth.uid()
      and p.account_status = 'active'
      and pa.is_active = true
      and (
        p_role is null
        or pa.role = p_role
        or pa.role = 'super_admin'
      )
  );
$$;

create or replace function public.is_approved_pharmacy(p_pharmacy_id bigint)
returns boolean
language sql
stable
security definer
set search_path = public
as $$
  select exists (
    select 1 from public.pharmacies
    where id = p_pharmacy_id and status = 'approved'
  );
$$;

create or replace function public.is_pharmacy_member(p_pharmacy_id bigint)
returns boolean
language sql
stable
security definer
set search_path = public
as $$
  select exists (
    select 1
    from public.pharmacy_members pm
    join public.profiles p on p.id = pm.profile_id
    where pm.pharmacy_id = p_pharmacy_id
      and pm.profile_id = public.current_profile_id()
      and pm.status = 'active'
      and p.account_status = 'active'
  );
$$;

create or replace function public.is_pharmacy_owner(p_pharmacy_id bigint)
returns boolean
language sql
stable
security definer
set search_path = public
as $$
  select exists (
    select 1
    from public.pharmacy_members pm
    where pm.pharmacy_id = p_pharmacy_id
      and pm.profile_id = public.current_profile_id()
      and pm.status = 'active'
      and pm.role = 'owner'
  );
$$;

-- Role defaults are used only when the membership has no explicit
-- boolean for the requested permission. Owner always passes.
create or replace function public.pharmacy_role_default_permissions(p_role text)
returns jsonb
language sql
immutable
as $$
  select case p_role
    when 'owner' then jsonb_build_object(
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
      'support.view', true,
      'support.reply', true,
      'reports.view', true,
      'audit.view', true,
      'subscription.view', true,
      'subscription.manage', true
    )
    when 'manager' then jsonb_build_object(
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
      'support.view', true,
      'support.reply', true,
      'reports.view', true,
      'audit.view', true,
      'subscription.view', true,
      'subscription.manage', false
    )
    when 'pharmacist' then jsonb_build_object(
      'pharmacy.profile.view', true,
      'pharmacy.profile.edit', false,
      'pharmacy.settings.view', true,
      'pharmacy.settings.edit', false,
      'members.view', false,
      'members.manage', false,
      'products.view', true,
      'products.manage', false,
      'inventory.view', true,
      'inventory.adjust', true,
      'orders.view', true,
      'orders.update', true,
      'orders.cancel', true,
      'prescriptions.view', true,
      'prescriptions.review', true,
      'chat.view', true,
      'chat.reply', true,
      'support.view', true,
      'support.reply', true,
      'reports.view', false,
      'audit.view', false,
      'subscription.view', false,
      'subscription.manage', false
    )
    when 'staff' then jsonb_build_object(
      'pharmacy.profile.view', true,
      'pharmacy.profile.edit', false,
      'pharmacy.settings.view', true,
      'pharmacy.settings.edit', false,
      'members.view', false,
      'members.manage', false,
      'products.view', true,
      'products.manage', false,
      'inventory.view', true,
      'inventory.adjust', false,
      'orders.view', true,
      'orders.update', false,
      'orders.cancel', false,
      'prescriptions.view', false,
      'prescriptions.review', false,
      'chat.view', true,
      'chat.reply', true,
      'support.view', true,
      'support.reply', true,
      'reports.view', false,
      'audit.view', false,
      'subscription.view', false,
      'subscription.manage', false
    )
    else '{}'::jsonb
  end;
$$;

create or replace function public.has_pharmacy_permission(
  p_pharmacy_id bigint,
  p_permission text
)
returns boolean
language sql
stable
security definer
set search_path = public
as $$
  select exists (
    select 1
    from public.pharmacy_members pm
    join public.profiles p on p.id = pm.profile_id
    where pm.pharmacy_id = p_pharmacy_id
      and pm.profile_id = public.current_profile_id()
      and pm.status = 'active'
      and p.account_status = 'active'
      and p_permission is not null
      and (
        pm.role = 'owner'
        or coalesce(
          case
            when jsonb_typeof(pm.permissions -> p_permission) = 'boolean'
              then (pm.permissions ->> p_permission)::boolean
          end,
          case
            when jsonb_typeof(
              public.pharmacy_role_default_permissions(pm.role) -> p_permission
            ) = 'boolean'
              then (public.pharmacy_role_default_permissions(pm.role) ->> p_permission)::boolean
          end,
          false
        )
      )
  );
$$;

-- Relationship helpers used by policies. All are security definer so
-- policy evaluation does not recurse through the same table's RLS.
create or replace function public.can_access_order(p_order_id bigint)
returns boolean
language sql
stable
security definer
set search_path = public
as $$
  select exists (
    select 1
    from public.orders o
    where o.id = p_order_id
      and (
        o.user_id = public.current_profile_id()
        or (
          o.pharmacy_id is not null
          and public.is_pharmacy_member(o.pharmacy_id)
          and public.has_pharmacy_permission(o.pharmacy_id, 'orders.view')
        )
        or public.is_platform_admin()
      )
  );
$$;

create or replace function public.can_access_consultation(p_consultation_id bigint)
returns boolean
language sql
stable
security definer
set search_path = public
as $$
  select exists (
    select 1
    from public.consultations c
    where c.id = p_consultation_id
      and (
        c.user_id = public.current_profile_id()
        or (
          c.pharmacy_id is not null
          and public.is_pharmacy_member(c.pharmacy_id)
          and public.has_pharmacy_permission(c.pharmacy_id, 'chat.view')
        )
        or public.is_platform_admin()
      )
  );
$$;

create or replace function public.can_access_prescription(p_prescription_id bigint)
returns boolean
language sql
stable
security definer
set search_path = public
as $$
  select exists (
    select 1
    from public.prescriptions rx
    where rx.id = p_prescription_id
      and (
        rx.user_id = public.current_profile_id()
        or (
          rx.pharmacy_id is not null
          and public.is_pharmacy_member(rx.pharmacy_id)
          and public.has_pharmacy_permission(rx.pharmacy_id, 'prescriptions.view')
        )
        or public.is_platform_admin()
      )
  );
$$;

-- A pharmacy staff member may only see a customer profile when that
-- customer has a real relationship with the staff member's pharmacy.
create or replace function public.can_view_customer_profile(p_profile_id bigint)
returns boolean
language sql
stable
security definer
set search_path = public
as $$
  select
    exists (
      select 1
      from public.orders o
      join public.pharmacy_members pm on pm.pharmacy_id = o.pharmacy_id
      where o.user_id = p_profile_id
        and pm.profile_id = public.current_profile_id()
        and pm.status = 'active'
        and public.has_pharmacy_permission(o.pharmacy_id, 'orders.view')
    )
    or exists (
      select 1
      from public.consultations c
      join public.pharmacy_members pm on pm.pharmacy_id = c.pharmacy_id
      where c.user_id = p_profile_id
        and pm.profile_id = public.current_profile_id()
        and pm.status = 'active'
        and public.has_pharmacy_permission(c.pharmacy_id, 'chat.view')
    )
    or exists (
      select 1
      from public.prescriptions rx
      join public.pharmacy_members pm on pm.pharmacy_id = rx.pharmacy_id
      where rx.user_id = p_profile_id
        and pm.profile_id = public.current_profile_id()
        and pm.status = 'active'
        and public.has_pharmacy_permission(rx.pharmacy_id, 'prescriptions.view')
    );
$$;

-- Deprecated compatibility. New policies never use this global
-- predicate. It now means platform administrator only.
create or replace function public.is_admin()
returns boolean
language sql
stable
security definer
set search_path = public
as $$
  select public.is_platform_admin();
$$;

-- ------------------------------------------------------------
-- 2) Profile protection
-- ------------------------------------------------------------
create or replace function public.protect_profile_role()
returns trigger
language plpgsql
security definer
set search_path = public
as $$
begin
  if new.auth_id is distinct from old.auth_id then
    raise exception 'auth_id cannot be changed';
  end if;

  -- SQL Editor / service-role operations (auth.uid() is null) keep
  -- the ability to provision and recover accounts. Authenticated
  -- clients may not change authorization or login identifiers.
  if auth.uid() is not null
     and coalesce(auth.role(), '') <> 'service_role' then
    if new.role is distinct from old.role then
      raise exception 'not allowed to change role';
    end if;
    if new.account_status is distinct from old.account_status then
      raise exception 'not allowed to change account_status';
    end if;
    if new.username is distinct from old.username then
      raise exception 'not allowed to change username';
    end if;
    if new.email is distinct from old.email then
      raise exception 'not allowed to change email';
    end if;
  end if;

  return new;
end;
$$;

drop trigger if exists profiles_protect_role on public.profiles;
create trigger profiles_protect_role
before update on public.profiles
for each row execute function public.protect_profile_role();

-- ------------------------------------------------------------
-- 3) Drop old public policies and recreate the authorization matrix
-- ------------------------------------------------------------
do $$
declare
  r record;
begin
  for r in
    select schemaname, tablename, policyname
    from pg_policies
    where schemaname = 'public'
      and tablename = any (array[
        'profiles', 'products', 'addresses', 'cart_items',
        'orders', 'order_items', 'reminders', 'notifications',
        'cards', 'prescriptions', 'support_tickets', 'favorites',
        'consultations', 'consultation_messages', 'app_settings',
        'order_status_history', 'admin_notifications',
        'categories', 'cities', 'districts', 'pharmacies',
        'platform_admins', 'pharmacy_members', 'pharmacy_settings',
        'pharmacy_documents', 'pharmacy_invitations',
        'subscriptions', 'inventory', 'inventory_movements',
        'audit_logs', 'platform_settings'
      ])
  loop
    execute format(
      'drop policy %I on %I.%I',
      r.policyname, r.schemaname, r.tablename
    );
  end loop;
end $$;

-- Profiles -----------------------------------------------------
create policy profiles_select on public.profiles
  for select to authenticated
  using (
    auth_id = auth.uid()
    or public.is_platform_admin()
    or public.can_view_customer_profile(id)
  );

create policy profiles_insert on public.profiles
  for insert to authenticated
  with check (
    auth_id = auth.uid()
    and role = 'customer'
    and account_status = 'active'
  );

create policy profiles_update on public.profiles
  for update to authenticated
  using (
    auth_id = auth.uid()
    or public.is_platform_admin()
  )
  with check (
    auth_id = auth.uid()
    or public.is_platform_admin()
  );

-- Pharmacies ---------------------------------------------------
create policy pharmacies_select on public.pharmacies
  for select to anon, authenticated
  using (
    status = 'approved'
    or public.is_pharmacy_member(id)
    or public.is_platform_admin()
  );

create policy pharmacies_platform_insert on public.pharmacies
  for insert to authenticated
  with check (public.is_platform_admin());

create policy pharmacies_platform_update on public.pharmacies
  for update to authenticated
  using (public.is_platform_admin())
  with check (public.is_platform_admin());

create policy pharmacies_platform_delete on public.pharmacies
  for delete to authenticated
  using (public.is_platform_admin('super_admin'));

-- Pharmacy members --------------------------------------------
create policy pharmacy_members_select on public.pharmacy_members
  for select to authenticated
  using (
    profile_id = public.current_profile_id()
    or public.is_platform_admin()
    or public.has_pharmacy_permission(pharmacy_id, 'members.view')
  );

-- Platform admins ---------------------------------------------
create policy platform_admins_select on public.platform_admins
  for select to authenticated
  using (
    profile_id = public.current_profile_id()
    or public.is_platform_admin()
  );

-- Pharmacy settings ------------------------------------------
create policy pharmacy_settings_select on public.pharmacy_settings
  for select to anon, authenticated
  using (
    public.is_approved_pharmacy(pharmacy_id)
    or public.is_pharmacy_member(pharmacy_id)
    or public.is_platform_admin()
  );

create policy pharmacy_settings_platform_write on public.pharmacy_settings
  for all to authenticated
  using (public.is_platform_admin())
  with check (public.is_platform_admin());

-- Pharmacy documents ----------------------------------------
create policy pharmacy_documents_select on public.pharmacy_documents
  for select to authenticated
  using (
    public.is_platform_admin()
    or public.has_pharmacy_permission(pharmacy_id, 'pharmacy.profile.view')
  );

-- Pharmacy invitations --------------------------------------
create policy pharmacy_invitations_select on public.pharmacy_invitations
  for select to authenticated
  using (
    public.is_platform_admin()
    or public.has_pharmacy_permission(pharmacy_id, 'members.view')
  );

-- Subscriptions ----------------------------------------------
create policy subscriptions_select on public.subscriptions
  for select to authenticated
  using (
    public.is_platform_admin()
    or public.has_pharmacy_permission(pharmacy_id, 'subscription.view')
  );

create policy subscriptions_platform_write on public.subscriptions
  for all to authenticated
  using (public.is_platform_admin())
  with check (public.is_platform_admin());

-- Reference data ---------------------------------------------
create policy categories_select on public.categories
  for select to anon, authenticated
  using (is_active or public.is_platform_admin());

create policy categories_platform_write on public.categories
  for all to authenticated
  using (public.is_platform_admin())
  with check (public.is_platform_admin());

create policy cities_select on public.cities
  for select to anon, authenticated
  using (is_active or public.is_platform_admin());

create policy cities_platform_write on public.cities
  for all to authenticated
  using (public.is_platform_admin())
  with check (public.is_platform_admin());

create policy districts_select on public.districts
  for select to anon, authenticated
  using (is_active or public.is_platform_admin());

create policy districts_platform_write on public.districts
  for all to authenticated
  using (public.is_platform_admin())
  with check (public.is_platform_admin());

create policy platform_settings_select on public.platform_settings
  for select to anon, authenticated
  using (is_public or public.is_platform_admin());

create policy platform_settings_platform_write on public.platform_settings
  for all to authenticated
  using (public.is_platform_admin())
  with check (public.is_platform_admin());

-- Products ----------------------------------------------------
create policy products_select on public.products
  for select to anon, authenticated
  using (
    (
      active = true
      and pharmacy_id is not null
      and public.is_approved_pharmacy(pharmacy_id)
    )
    or (
      pharmacy_id is not null
      and public.is_pharmacy_member(pharmacy_id)
    )
    or public.is_platform_admin()
  );

create policy products_insert on public.products
  for insert to authenticated
  with check (
    pharmacy_id is not null
    and public.is_pharmacy_member(pharmacy_id)
    and public.has_pharmacy_permission(pharmacy_id, 'products.manage')
  );

create policy products_update on public.products
  for update to authenticated
  using (
    pharmacy_id is not null
    and public.is_pharmacy_member(pharmacy_id)
    and public.has_pharmacy_permission(pharmacy_id, 'products.manage')
  )
  with check (
    pharmacy_id is not null
    and public.is_pharmacy_member(pharmacy_id)
    and public.has_pharmacy_permission(pharmacy_id, 'products.manage')
  );

create policy products_delete on public.products
  for delete to authenticated
  using (
    pharmacy_id is not null
    and public.is_pharmacy_member(pharmacy_id)
    and public.has_pharmacy_permission(pharmacy_id, 'products.manage')
  );

-- Customer-owned tables --------------------------------------
create policy addresses_own on public.addresses
  for all to authenticated
  using (user_id = public.current_profile_id())
  with check (user_id = public.current_profile_id());

create policy cart_items_select on public.cart_items
  for select to authenticated
  using (user_id = public.current_profile_id());

create policy cart_items_insert on public.cart_items
  for insert to authenticated
  with check (
    user_id = public.current_profile_id()
    and pharmacy_id is not null
    and exists (
      select 1
      from public.products p
      where p.id = product_id
        and p.pharmacy_id = pharmacy_id
        and p.active = true
        and public.is_approved_pharmacy(p.pharmacy_id)
    )
  );

create policy cart_items_update on public.cart_items
  for update to authenticated
  using (user_id = public.current_profile_id())
  with check (
    user_id = public.current_profile_id()
    and pharmacy_id is not null
    and exists (
      select 1
      from public.products p
      where p.id = product_id
        and p.pharmacy_id = pharmacy_id
        and p.active = true
        and public.is_approved_pharmacy(p.pharmacy_id)
    )
  );

create policy cart_items_delete on public.cart_items
  for delete to authenticated
  using (user_id = public.current_profile_id());

create policy reminders_own on public.reminders
  for all to authenticated
  using (user_id = public.current_profile_id())
  with check (user_id = public.current_profile_id());

create policy cards_own on public.cards
  for all to authenticated
  using (user_id = public.current_profile_id())
  with check (user_id = public.current_profile_id());

create policy favorites_own on public.favorites
  for all to authenticated
  using (user_id = public.current_profile_id())
  with check (
    user_id = public.current_profile_id()
    and exists (
      select 1
      from public.products p
      where p.id = product_id
        and p.active = true
        and public.is_approved_pharmacy(p.pharmacy_id)
    )
  );

-- Orders ------------------------------------------------------
create policy orders_select on public.orders
  for select to authenticated
  using (
    user_id = public.current_profile_id()
    or (
      pharmacy_id is not null
      and public.is_pharmacy_member(pharmacy_id)
      and public.has_pharmacy_permission(pharmacy_id, 'orders.view')
    )
    or public.is_platform_admin()
  );

-- Direct order updates are denied intentionally. All transitions go
-- through set_order_status() in phase10.
create policy orders_delete on public.orders
  for delete to authenticated
  using (
    public.is_platform_admin()
    or (
      pharmacy_id is not null
      and public.is_pharmacy_member(pharmacy_id)
      and public.has_pharmacy_permission(pharmacy_id, 'orders.cancel')
      and status = 'cancelled'
    )
  );

create policy order_items_select on public.order_items
  for select to authenticated
  using (public.can_access_order(order_id));

create policy order_items_delete on public.order_items
  for delete to authenticated
  using (
    public.is_platform_admin()
    or exists (
      select 1
      from public.orders o
      where o.id = order_id
        and o.status = 'cancelled'
        and o.pharmacy_id is not null
        and public.is_pharmacy_member(o.pharmacy_id)
        and public.has_pharmacy_permission(o.pharmacy_id, 'orders.cancel')
    )
  );

create policy order_status_history_select on public.order_status_history
  for select to authenticated
  using (public.can_access_order(order_id));

-- Consultations ----------------------------------------------
create policy consultations_select on public.consultations
  for select to authenticated
  using (
    user_id = public.current_profile_id()
    or (
      pharmacy_id is not null
      and public.is_pharmacy_member(pharmacy_id)
      and public.has_pharmacy_permission(pharmacy_id, 'chat.view')
    )
    or public.is_platform_admin()
  );

create policy consultations_insert on public.consultations
  for insert to authenticated
  with check (
    user_id = public.current_profile_id()
    and pharmacy_id is not null
    and public.is_approved_pharmacy(pharmacy_id)
  );

create policy consultations_delete on public.consultations
  for delete to authenticated
  using (public.is_platform_admin());

create policy consultation_messages_select on public.consultation_messages
  for select to authenticated
  using (public.can_access_consultation(consultation_id));

create policy consultation_messages_insert on public.consultation_messages
  for insert to authenticated
  with check (
    pharmacy_id is not null
    and exists (
      select 1
      from public.consultations c
      where c.id = consultation_id
        and c.pharmacy_id = pharmacy_id
        and (
          (sender = 'user' and c.user_id = public.current_profile_id())
          or (
            sender = 'pharmacist'
            and (
              public.is_platform_admin()
              or (
                public.is_pharmacy_member(c.pharmacy_id)
                and public.has_pharmacy_permission(c.pharmacy_id, 'chat.reply')
              )
            )
          )
        )
    )
  );

create policy consultation_messages_delete on public.consultation_messages
  for delete to authenticated
  using (public.is_platform_admin());

-- Prescriptions ----------------------------------------------
create policy prescriptions_select on public.prescriptions
  for select to authenticated
  using (
    user_id = public.current_profile_id()
    or (
      pharmacy_id is not null
      and public.is_pharmacy_member(pharmacy_id)
      and public.has_pharmacy_permission(pharmacy_id, 'prescriptions.view')
    )
    or public.is_platform_admin()
  );

create policy prescriptions_insert on public.prescriptions
  for insert to authenticated
  with check (
    user_id = public.current_profile_id()
    and (
      pharmacy_id is null
      or public.is_approved_pharmacy(pharmacy_id)
    )
  );

create policy prescriptions_delete on public.prescriptions
  for delete to authenticated
  using (
    public.is_platform_admin()
    or (
      user_id = public.current_profile_id()
      and status = 'pending'
    )
  );

-- Notifications ----------------------------------------------
create policy notifications_select on public.notifications
  for select to authenticated
  using (
    user_id = public.current_profile_id()
    or public.is_platform_admin()
  );

create policy notifications_update on public.notifications
  for update to authenticated
  using (
    user_id = public.current_profile_id()
    or public.is_platform_admin()
  )
  with check (
    user_id = public.current_profile_id()
    or public.is_platform_admin()
  );

create policy notifications_delete on public.notifications
  for delete to authenticated
  using (
    user_id = public.current_profile_id()
    or public.is_platform_admin()
  );

-- Support tickets --------------------------------------------
create policy support_tickets_select on public.support_tickets
  for select to authenticated
  using (
    user_id = public.current_profile_id()
    or (
      pharmacy_id is not null
      and public.is_pharmacy_member(pharmacy_id)
      and (
        public.has_pharmacy_permission(pharmacy_id, 'support.view')
        or public.has_pharmacy_permission(pharmacy_id, 'orders.view')
      )
    )
    or public.is_platform_admin()
  );

create policy support_tickets_insert on public.support_tickets
  for insert to authenticated
  with check (
    user_id = public.current_profile_id()
    and (
      pharmacy_id is null
      or public.is_approved_pharmacy(pharmacy_id)
    )
  );

create policy support_tickets_delete on public.support_tickets
  for delete to authenticated
  using (public.is_platform_admin());

-- Admin notifications ---------------------------------------
create policy admin_notifications_select on public.admin_notifications
  for select to authenticated
  using (
    public.is_platform_admin()
    or recipient_profile_id = public.current_profile_id()
    or (
      pharmacy_id is not null
      and public.is_pharmacy_member(pharmacy_id)
    )
  );

create policy admin_notifications_update on public.admin_notifications
  for update to authenticated
  using (
    public.is_platform_admin()
    or recipient_profile_id = public.current_profile_id()
    or (
      pharmacy_id is not null
      and public.is_pharmacy_member(pharmacy_id)
    )
  )
  with check (
    public.is_platform_admin()
    or recipient_profile_id = public.current_profile_id()
    or (
      pharmacy_id is not null
      and public.is_pharmacy_member(pharmacy_id)
    )
  );

create policy admin_notifications_delete on public.admin_notifications
  for delete to authenticated
  using (
    public.is_platform_admin()
    or (
      pharmacy_id is not null
      and public.has_pharmacy_permission(pharmacy_id, 'members.manage')
    )
  );

-- Inventory ---------------------------------------------------
create policy inventory_select on public.inventory
  for select to authenticated
  using (
    public.is_platform_admin()
    or (
      pharmacy_id is not null
      and public.is_pharmacy_member(pharmacy_id)
      and public.has_pharmacy_permission(pharmacy_id, 'inventory.view')
    )
  );

create policy inventory_movements_select on public.inventory_movements
  for select to authenticated
  using (
    public.is_platform_admin()
    or (
      pharmacy_id is not null
      and public.is_pharmacy_member(pharmacy_id)
      and public.has_pharmacy_permission(pharmacy_id, 'inventory.view')
    )
  );

-- Audit log ---------------------------------------------------
create policy audit_logs_select on public.audit_logs
  for select to authenticated
  using (
    public.is_platform_admin()
    or (
      pharmacy_id is not null
      and public.is_pharmacy_member(pharmacy_id)
      and public.has_pharmacy_permission(pharmacy_id, 'audit.view')
    )
  );

-- App settings (platform defaults) --------------------------
create policy app_settings_public_read on public.app_settings
  for select to anon, authenticated
  using (true);

create policy app_settings_platform_write on public.app_settings
  for all to authenticated
  using (public.is_platform_admin())
  with check (public.is_platform_admin());

-- ------------------------------------------------------------
-- 4) Storage policies
-- ------------------------------------------------------------
insert into storage.buckets (
  id, name, public, file_size_limit, allowed_mime_types
)
values (
  'pharmacy-documents',
  'pharmacy-documents',
  false,
  10485760,
  array[
    'application/pdf',
    'image/jpeg', 'image/png', 'image/webp', 'image/heic', 'image/heif'
  ]
)
on conflict (id) do update
set public = excluded.public,
    file_size_limit = excluded.file_size_limit,
    allowed_mime_types = excluded.allowed_mime_types;

-- Path helpers. Paths:
--   product:       pharmacy/<pharmacy_id>/products/...
--   prescription:  pharmacy/<pharmacy_id>/customer/<customer_id>/<prescription_id>/...
--   chat:          pharmacy/<pharmacy_id>/consultation/<consultation_id>/...
--   documents:     pharmacy/<pharmacy_id>/documents/...
-- Legacy paths are still checked against their owning database row.
create or replace function public.storage_path_pharmacy_id(p_name text)
returns bigint
language sql
immutable
as $$
  select case
    when (storage.foldername(p_name))[1] = 'pharmacy'
     and (storage.foldername(p_name))[2] ~ '^[0-9]+$'
      then ((storage.foldername(p_name))[2])::bigint
    else null
  end;
$$;

create or replace function public.storage_path_customer_id(p_name text)
returns bigint
language sql
immutable
as $$
  select case
    when (storage.foldername(p_name))[1] = 'pharmacy'
     and (storage.foldername(p_name))[3] = 'customer'
     and (storage.foldername(p_name))[4] ~ '^[0-9]+$'
      then ((storage.foldername(p_name))[4])::bigint
    else null
  end;
$$;

create or replace function public.storage_path_prescription_id(p_name text)
returns bigint
language sql
immutable
as $$
  select case
    when (storage.foldername(p_name))[1] = 'pharmacy'
     and (storage.foldername(p_name))[3] = 'customer'
     and (storage.foldername(p_name))[5] ~ '^[0-9]+$'
      then ((storage.foldername(p_name))[5])::bigint
    else null
  end;
$$;

create or replace function public.storage_path_consultation_id(p_name text)
returns bigint
language sql
immutable
as $$
  select case
    when (storage.foldername(p_name))[1] = 'pharmacy'
     and (storage.foldername(p_name))[3] = 'consultation'
     and (storage.foldername(p_name))[4] ~ '^[0-9]+$'
      then ((storage.foldername(p_name))[4])::bigint
    else null
  end;
$$;

do $$
declare
  p text;
  policy_names text[] := array[
    'prescriptions_upload_own',
    'prescriptions_read_own_or_admin',
    'chat_media_insert',
    'chat_media_read',
    'chat_media_update',
    'chat_media_delete',
    'product_images_public_read',
    'product_images_admin_write',
    'pharmacy_prescriptions_insert',
    'pharmacy_prescriptions_select',
    'pharmacy_prescriptions_update',
    'pharmacy_prescriptions_delete',
    'pharmacy_chat_media_insert',
    'pharmacy_chat_media_select',
    'pharmacy_chat_media_update',
    'pharmacy_chat_media_delete',
    'pharmacy_product_images_read',
    'pharmacy_product_images_write',
    'pharmacy_documents_select',
    'pharmacy_documents_write'
  ];
begin
  foreach p in array policy_names loop
    execute format('drop policy if exists %I on storage.objects', p);
  end loop;
end $$;

-- Product images: public catalog read, member-only tenant-prefixed write.
create policy pharmacy_product_images_read on storage.objects
  for select to anon, authenticated
  using (bucket_id = 'product-images');

create policy pharmacy_product_images_write on storage.objects
  for all to authenticated
  using (
    bucket_id = 'product-images'
    and public.storage_path_pharmacy_id(name) is not null
    and public.has_pharmacy_permission(
      public.storage_path_pharmacy_id(name),
      'products.manage'
    )
  )
  with check (
    bucket_id = 'product-images'
    and public.storage_path_pharmacy_id(name) is not null
    and public.has_pharmacy_permission(
      public.storage_path_pharmacy_id(name),
      'products.manage'
    )
  );

-- Prescriptions: private, customer or authorized pharmacy member.
create policy pharmacy_prescriptions_insert on storage.objects
  for insert to authenticated
  with check (
    bucket_id = 'prescriptions'
    and (
      -- legacy: <profile_id>/...
      (storage.foldername(name))[1] = public.current_profile_id()::text
      or (
        public.storage_path_pharmacy_id(name) is not null
        and public.storage_path_customer_id(name) = public.current_profile_id()
        and public.is_approved_pharmacy(public.storage_path_pharmacy_id(name))
      )
      or (
        public.storage_path_pharmacy_id(name) is not null
        and public.has_pharmacy_permission(
          public.storage_path_pharmacy_id(name),
          'prescriptions.review'
        )
      )
    )
  );

create policy pharmacy_prescriptions_select on storage.objects
  for select to authenticated
  using (
    bucket_id = 'prescriptions'
    and (
      (storage.foldername(name))[1] = public.current_profile_id()::text
      or public.is_platform_admin()
      or exists (
        select 1
        from public.prescriptions rx
        where rx.image_path = name
          and (
            rx.user_id = public.current_profile_id()
            or (
              rx.pharmacy_id is not null
              and public.has_pharmacy_permission(rx.pharmacy_id, 'prescriptions.view')
            )
            or public.is_platform_admin()
          )
      )
      or (
        public.storage_path_pharmacy_id(name) is not null
        and (
          public.storage_path_customer_id(name) = public.current_profile_id()
          or public.has_pharmacy_permission(
            public.storage_path_pharmacy_id(name),
            'prescriptions.view'
          )
        )
      )
    )
  );

create policy pharmacy_prescriptions_update on storage.objects
  for update to authenticated
  using (
    bucket_id = 'prescriptions'
    and (
      (storage.foldername(name))[1] = public.current_profile_id()::text
      or public.is_platform_admin()
      or exists (
        select 1
        from public.prescriptions rx
        where rx.image_path = name
          and rx.user_id = public.current_profile_id()
      )
    )
  )
  with check (
    bucket_id = 'prescriptions'
    and (
      (storage.foldername(name))[1] = public.current_profile_id()::text
      or public.is_platform_admin()
      or exists (
        select 1
        from public.prescriptions rx
        where rx.image_path = name
          and rx.user_id = public.current_profile_id()
      )
    )
  );

create policy pharmacy_prescriptions_delete on storage.objects
  for delete to authenticated
  using (
    bucket_id = 'prescriptions'
    and (
      public.is_platform_admin()
      or (storage.foldername(name))[1] = public.current_profile_id()::text
      or exists (
        select 1
        from public.prescriptions rx
        where rx.image_path = name
          and rx.user_id = public.current_profile_id()
          and rx.status = 'pending'
      )
    )
  );

-- Chat media: private, conversation participant or authorized member.
create policy pharmacy_chat_media_insert on storage.objects
  for insert to authenticated
  with check (
    bucket_id = 'chat-media'
    and (
      -- legacy: <profile_id>/...
      (storage.foldername(name))[1] = public.current_profile_id()::text
      or (
        public.storage_path_pharmacy_id(name) is not null
        and public.storage_path_consultation_id(name) is not null
        and exists (
          select 1
          from public.consultations c
          where c.id = public.storage_path_consultation_id(name)
            and c.pharmacy_id = public.storage_path_pharmacy_id(name)
            and (
              c.user_id = public.current_profile_id()
              or public.is_platform_admin()
              or public.has_pharmacy_permission(c.pharmacy_id, 'chat.reply')
            )
        )
      )
    )
  );

create policy pharmacy_chat_media_select on storage.objects
  for select to authenticated
  using (
    bucket_id = 'chat-media'
    and (
      (storage.foldername(name))[1] = public.current_profile_id()::text
      or public.is_platform_admin()
      or exists (
        select 1
        from public.consultation_messages m
        join public.consultations c on c.id = m.consultation_id
        where m.media_path = name
          and (
            c.user_id = public.current_profile_id()
            or public.has_pharmacy_permission(c.pharmacy_id, 'chat.view')
            or public.is_platform_admin()
          )
      )
      or (
        public.storage_path_pharmacy_id(name) is not null
        and public.storage_path_consultation_id(name) is not null
        and exists (
          select 1
          from public.consultations c
          where c.id = public.storage_path_consultation_id(name)
            and c.pharmacy_id = public.storage_path_pharmacy_id(name)
            and (
              c.user_id = public.current_profile_id()
              or public.has_pharmacy_permission(c.pharmacy_id, 'chat.view')
              or public.is_platform_admin()
            )
        )
      )
    )
  );

create policy pharmacy_chat_media_update on storage.objects
  for update to authenticated
  using (
    bucket_id = 'chat-media'
    and (
      (storage.foldername(name))[1] = public.current_profile_id()::text
      or public.is_platform_admin()
      or (
        public.storage_path_pharmacy_id(name) is not null
        and public.storage_path_consultation_id(name) is not null
        and exists (
          select 1
          from public.consultations c
          where c.id = public.storage_path_consultation_id(name)
            and c.pharmacy_id = public.storage_path_pharmacy_id(name)
            and (
              c.user_id = public.current_profile_id()
              or public.has_pharmacy_permission(c.pharmacy_id, 'chat.reply')
            )
        )
      )
    )
  )
  with check (
    bucket_id = 'chat-media'
    and (
      (storage.foldername(name))[1] = public.current_profile_id()::text
      or public.is_platform_admin()
      or (
        public.storage_path_pharmacy_id(name) is not null
        and public.storage_path_consultation_id(name) is not null
        and exists (
          select 1
          from public.consultations c
          where c.id = public.storage_path_consultation_id(name)
            and c.pharmacy_id = public.storage_path_pharmacy_id(name)
            and (
              c.user_id = public.current_profile_id()
              or public.has_pharmacy_permission(c.pharmacy_id, 'chat.reply')
            )
        )
      )
    )
  );

create policy pharmacy_chat_media_delete on storage.objects
  for delete to authenticated
  using (
    bucket_id = 'chat-media'
    and (
      public.is_platform_admin()
      or (storage.foldername(name))[1] = public.current_profile_id()::text
      or exists (
        select 1
        from public.consultation_messages m
        join public.consultations c on c.id = m.consultation_id
        where m.media_path = name
          and (
            c.user_id = public.current_profile_id()
            or public.has_pharmacy_permission(c.pharmacy_id, 'chat.reply')
          )
      )
    )
  );

-- Pharmacy documents: private onboarding files.
create policy pharmacy_documents_select on storage.objects
  for select to authenticated
  using (
    bucket_id = 'pharmacy-documents'
    and public.storage_path_pharmacy_id(name) is not null
    and (
      public.is_platform_admin()
      or public.has_pharmacy_permission(
        public.storage_path_pharmacy_id(name),
        'pharmacy.profile.view'
      )
    )
  );

create policy pharmacy_documents_write on storage.objects
  for all to authenticated
  using (
    bucket_id = 'pharmacy-documents'
    and public.storage_path_pharmacy_id(name) is not null
    and public.has_pharmacy_permission(
      public.storage_path_pharmacy_id(name),
      'pharmacy.profile.edit'
    )
  )
  with check (
    bucket_id = 'pharmacy-documents'
    and public.storage_path_pharmacy_id(name) is not null
    and public.has_pharmacy_permission(
      public.storage_path_pharmacy_id(name),
      'pharmacy.profile.edit'
    )
  );

-- ------------------------------------------------------------
-- 5) Privileges
-- ------------------------------------------------------------
grant usage on schema public to anon, authenticated;
grant usage, select on all sequences in schema public to authenticated;

-- Existing tables already have the original grants. New tables get
-- explicit grants; RLS is the authority for which rows are visible.
grant select on public.pharmacies, public.pharmacy_settings,
  public.categories, public.cities, public.districts,
  public.platform_settings
  to anon, authenticated;

grant select, insert, update, delete on public.pharmacies,
  public.pharmacy_settings, public.categories, public.cities,
  public.districts, public.platform_settings
  to authenticated;

grant select on public.platform_admins, public.pharmacy_members,
  public.pharmacy_documents, public.pharmacy_invitations,
  public.subscriptions, public.inventory,
  public.inventory_movements, public.audit_logs
  to authenticated;

-- Function execution needed by policies and clients.
grant execute on function public.current_profile_id() to anon, authenticated;
grant execute on function public.current_account_status() to anon, authenticated;
grant execute on function public.is_platform_admin(text) to anon, authenticated;
grant execute on function public.is_approved_pharmacy(bigint) to anon, authenticated;
grant execute on function public.is_pharmacy_member(bigint) to anon, authenticated;
grant execute on function public.is_pharmacy_owner(bigint) to anon, authenticated;
grant execute on function public.pharmacy_role_default_permissions(text) to anon, authenticated;
grant execute on function public.has_pharmacy_permission(bigint, text) to anon, authenticated;
grant execute on function public.can_access_order(bigint) to anon, authenticated;
grant execute on function public.can_access_consultation(bigint) to anon, authenticated;
grant execute on function public.can_access_prescription(bigint) to anon, authenticated;
grant execute on function public.can_view_customer_profile(bigint) to anon, authenticated;
grant execute on function public.is_admin() to authenticated;
grant execute on function public.storage_path_pharmacy_id(text) to anon, authenticated;
grant execute on function public.storage_path_customer_id(text) to anon, authenticated;
grant execute on function public.storage_path_prescription_id(text) to anon, authenticated;
grant execute on function public.storage_path_consultation_id(text) to anon, authenticated;

notify pgrst, 'reload schema';
