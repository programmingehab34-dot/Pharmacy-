-- ============================================================
--  Pharmeasy — Phase 10: Tenant-aware RPCs and compatibility
--
--  Run after:
--    phase7_pharmeasy_foundation.sql
--    phase8_pharmeasy_backfill.sql
--    phase9_pharmeasy_security.sql
--
--  This migration closes the application gap left by phase 9:
--    - checkout derives the tenant from the cart and writes
--      orders/order_items/inventory atomically;
--    - order transitions are validated server-side and the
--      cancellation stock restoration is idempotent;
--    - chat read receipts, prescription review, support updates,
--      inventory adjustments and dashboard counts are tenant-aware;
--    - pharmacy lifecycle and membership actions write audit rows;
--    - legacy clients that omit new tenant columns are safely
--      defaulted to the original AlOla tenant, never to another
--      pharmacy.
--
--  Additive and idempotent. No table is dropped or truncated.
-- ============================================================

-- ------------------------------------------------------------
-- 0) Preconditions
-- ------------------------------------------------------------
do $$
begin
  if to_regclass('public.pharmacies') is null
     or to_regclass('public.pharmacy_members') is null
     or to_regclass('public.inventory_movements') is null
     or to_regclass('public.audit_logs') is null then
    raise exception 'Run phase7–phase9 before phase10_pharmeasy_rpcs.sql.';
  end if;

  if not exists (
    select 1 from information_schema.columns
    where table_schema = 'public'
      and table_name = 'orders'
      and column_name = 'pharmacy_id'
  ) then
    raise exception 'orders.pharmacy_id is missing; run phase7 first.';
  end if;

  if not exists (
    select 1 from public.pharmacies
    where lower(slug) = 'alola-pharmacy'
  ) then
    raise exception 'Original AlOla tenant is missing; run phase8 first.';
  end if;
end $$;

-- ------------------------------------------------------------
-- 1) Audit helper and original-tenant compatibility helpers
-- ------------------------------------------------------------
create or replace function public.write_audit_log(
  p_pharmacy_id bigint,
  p_action text,
  p_entity_type text,
  p_entity_id text,
  p_old_values jsonb default null,
  p_new_values jsonb default null,
  p_metadata jsonb default '{}'::jsonb
)
returns void
language plpgsql
security definer
set search_path = public
as $$
declare
  v_actor bigint := public.current_profile_id();
  v_role text;
begin
  v_role := case
    when public.is_platform_admin() then 'platform_admin'
    else coalesce(
      (
        select pm.role
        from public.pharmacy_members pm
        where pm.pharmacy_id = p_pharmacy_id
          and pm.profile_id = v_actor
          and pm.status = 'active'
        limit 1
      ),
      'customer'
    )
  end;

  insert into public.audit_logs (
    pharmacy_id, actor_profile_id, actor_role, action,
    entity_type, entity_id, old_values, new_values, metadata
  )
  values (
    p_pharmacy_id, v_actor, v_role, p_action,
    p_entity_type, p_entity_id, p_old_values, p_new_values,
    coalesce(p_metadata, '{}'::jsonb)
  );
end;
$$;

revoke all on function public.write_audit_log(bigint, text, text, text, jsonb, jsonb, jsonb)
  from public;
grant execute on function public.write_audit_log(bigint, text, text, text, jsonb, jsonb, jsonb)
  to authenticated;

create or replace function public.default_original_pharmacy_id()
returns bigint
language sql
stable
security definer
set search_path = public
as $$
  select id
  from public.pharmacies
  where lower(slug) = 'alola-pharmacy'
  order by id
  limit 1;
$$;

-- Legacy clients did not send pharmacy_id. Existing single-tenant
-- rows belong to the original pharmacy, so an omitted value is
-- resolved there. A non-null value is never overwritten.
create or replace function public.set_original_tenant_if_missing()
returns trigger
language plpgsql
security definer
set search_path = public
as $$
begin
  if new.pharmacy_id is null then
    new.pharmacy_id := public.default_original_pharmacy_id();
  end if;
  return new;
end;
$$;

drop trigger if exists products_set_original_tenant on public.products;
create trigger products_set_original_tenant
before insert on public.products
for each row execute function public.set_original_tenant_if_missing();

drop trigger if exists consultations_set_original_tenant on public.consultations;
create trigger consultations_set_original_tenant
before insert on public.consultations
for each row execute function public.set_original_tenant_if_missing();

drop trigger if exists prescriptions_set_original_tenant on public.prescriptions;
create trigger prescriptions_set_original_tenant
before insert on public.prescriptions
for each row execute function public.set_original_tenant_if_missing();

drop trigger if exists support_tickets_set_original_tenant on public.support_tickets;
create trigger support_tickets_set_original_tenant
before insert on public.support_tickets
for each row execute function public.set_original_tenant_if_missing();

-- Order items inherit their order tenant and can never disagree.
create or replace function public.set_order_item_tenant()
returns trigger
language plpgsql
security definer
set search_path = public
as $$
declare
  v_pharmacy_id bigint;
begin
  select o.pharmacy_id into v_pharmacy_id
  from public.orders o
  where o.id = new.order_id;

  if not found then
    raise exception 'ORDER_NOT_FOUND';
  end if;

  if v_pharmacy_id is null then
    raise exception 'ORDER_PHARMACY_MISSING';
  end if;

  if new.pharmacy_id is null then
    new.pharmacy_id := v_pharmacy_id;
  elsif new.pharmacy_id <> v_pharmacy_id then
    raise exception 'ORDER_ITEM_PHARMACY_MISMATCH';
  end if;

  return new;
end;
$$;

drop trigger if exists order_items_set_tenant on public.order_items;
create trigger order_items_set_tenant
before insert or update of order_id, pharmacy_id on public.order_items
for each row execute function public.set_order_item_tenant();

-- Chat messages inherit the consultation tenant and record the real
-- sender profile. The existing RLS policy still checks who may send.
create or replace function public.set_consultation_message_tenant()
returns trigger
language plpgsql
security definer
set search_path = public
as $$
declare
  v_pharmacy_id bigint;
begin
  select c.pharmacy_id into v_pharmacy_id
  from public.consultations c
  where c.id = new.consultation_id;

  if not found then
    raise exception 'CONSULTATION_NOT_FOUND';
  end if;

  if v_pharmacy_id is null then
    raise exception 'CONSULTATION_PHARMACY_MISSING';
  end if;

  if new.pharmacy_id is null then
    new.pharmacy_id := v_pharmacy_id;
  elsif new.pharmacy_id <> v_pharmacy_id then
    raise exception 'MESSAGE_PHARMACY_MISMATCH';
  end if;

  if new.sender_profile_id is null then
    new.sender_profile_id := public.current_profile_id();
  end if;

  return new;
end;
$$;

drop trigger if exists consultation_messages_set_tenant on public.consultation_messages;
create trigger consultation_messages_set_tenant
before insert on public.consultation_messages
for each row execute function public.set_consultation_message_tenant();

-- ------------------------------------------------------------
-- 2) Replace notification triggers so new alerts are tenant-scoped
-- ------------------------------------------------------------
create or replace function public.admin_notify_new_order()
returns trigger
language plpgsql
security definer
set search_path = public
as $$
begin
  insert into public.admin_notifications (
    kind, title, body, entity_type, entity_id, pharmacy_id, scope
  )
  values (
    'order',
    'طلب جديد #' || new.id,
    'طلب دواء جديد بقيمة ' || coalesce(new.total, 0) || ' وبانتظار التأكيد.',
    'order',
    new.id,
    new.pharmacy_id,
    case when new.pharmacy_id is null then 'platform' else 'pharmacy' end
  );
  return new;
end;
$$;

create or replace function public.admin_notify_order_cancelled()
returns trigger
language plpgsql
security definer
set search_path = public
as $$
declare
  v_actor bigint := public.current_profile_id();
begin
  -- Only a customer cancellation is an operational alert for the
  -- pharmacy. Pharmacy/platform cancellations are already audited.
  if new.status = 'cancelled'
     and old.status is distinct from 'cancelled'
     and v_actor is not null
     and v_actor = new.user_id
     and not public.is_pharmacy_member(new.pharmacy_id) then
    insert into public.admin_notifications (
      kind, title, body, entity_type, entity_id, pharmacy_id, scope
    )
    values (
      'intervention',
      'تم إلغاء الطلب #' || new.id,
      'ألغى العميل الطلب. أُعيدت الكميات إلى المخزون.',
      'order',
      new.id,
      new.pharmacy_id,
      case when new.pharmacy_id is null then 'platform' else 'pharmacy' end
    );
  end if;
  return new;
end;
$$;

create or replace function public.admin_notify_new_consultation()
returns trigger
language plpgsql
security definer
set search_path = public
as $$
begin
  insert into public.admin_notifications (
    kind, title, body, entity_type, entity_id, pharmacy_id, scope
  )
  values (
    'consultation',
    'استشارة جديدة #' || new.id,
    coalesce(nullif(new.topic, ''), 'استشارة صيدلانية جديدة'),
    'consultation',
    new.id,
    new.pharmacy_id,
    case when new.pharmacy_id is null then 'platform' else 'pharmacy' end
  );
  return new;
end;
$$;

create or replace function public.admin_notify_new_message()
returns trigger
language plpgsql
security definer
set search_path = public
as $$
declare
  v_kind text;
  v_title text;
  v_body text;
begin
  if new.sender <> 'user' then
    return new;
  end if;

  v_kind := case when new.kind = 'audio' then 'audio' else 'message' end;
  v_title := case when new.kind = 'audio' then 'تسجيل صوتي جديد' else 'رسالة جديدة من عميل' end;
  v_body := case
    when new.kind = 'audio' then 'وصل تسجيل صوتي جديد في المحادثة #' || new.consultation_id
    when new.kind = 'image' then 'وصلت صورة جديدة في المحادثة #' || new.consultation_id
    else left(coalesce(new.body, 'رسالة جديدة'), 160)
  end;

  insert into public.admin_notifications (
    kind, title, body, entity_type, entity_id, pharmacy_id, scope
  )
  values (
    v_kind, v_title, v_body, 'consultation', new.consultation_id,
    new.pharmacy_id,
    case when new.pharmacy_id is null then 'platform' else 'pharmacy' end
  );

  return new;
end;
$$;

create or replace function public.admin_notify_new_ticket()
returns trigger
language plpgsql
security definer
set search_path = public
as $$
begin
  insert into public.admin_notifications (
    kind, title, body, entity_type, entity_id, pharmacy_id, scope
  )
  values (
    'intervention',
    'تذكرة دعم جديدة #' || new.id,
    left(coalesce(new.subject, 'تذكرة دعم جديدة'), 160),
    'support',
    new.id,
    new.pharmacy_id,
    case when new.pharmacy_id is null then 'platform' else 'pharmacy' end
  );
  return new;
end;
$$;

create or replace function public.admin_notify_new_prescription()
returns trigger
language plpgsql
security definer
set search_path = public
as $$
begin
  insert into public.admin_notifications (
    kind, title, body, entity_type, entity_id, pharmacy_id, scope
  )
  values (
    'intervention',
    'وصفة طبية جديدة #' || new.id,
    coalesce(nullif(new.notes, ''), 'وصفة طبية بانتظار المراجعة'),
    'prescription',
    new.id,
    new.pharmacy_id,
    case when new.pharmacy_id is null then 'platform' else 'pharmacy' end
  );
  return new;
end;
$$;

-- The old chat summary trigger looked up a global admin role. It now
-- records the exact sender and pharmacy member, which is required for
-- tenant read receipts and assignment.
create or replace function public.touch_consultation_message_summary()
returns trigger
language plpgsql
security definer
set search_path = public
as $$
declare
  v_preview text;
  v_pharmacist bigint;
  v_member_id bigint;
begin
  v_preview := case new.kind
    when 'image' then '📷 صورة'
    when 'audio' then '🎤 رسالة صوتية'
    when 'file' then '📎 مرفق'
    else left(coalesce(new.body, ''), 160)
  end;

  if new.sender = 'pharmacist' then
    v_pharmacist := new.sender_profile_id;
    select pm.id into v_member_id
    from public.pharmacy_members pm
    where pm.pharmacy_id = new.pharmacy_id
      and pm.profile_id = new.sender_profile_id
      and pm.status = 'active'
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
    pharmacist_id = coalesce(v_pharmacist, pharmacist_id),
    assigned_member_id = coalesce(v_member_id, assigned_member_id),
    status = case
      when new.sender = 'pharmacist' and status = 'pending' then 'accepted'
      else status
    end,
    updated_at = now()
  where id = new.consultation_id;

  return new;
end;
$$;

create or replace function public.notify_chat_reply()
returns trigger
language plpgsql
security definer
set search_path = public
as $$
declare
  v_user bigint;
  v_pharmacy bigint;
  v_body text;
begin
  if new.sender <> 'pharmacist' then
    return new;
  end if;

  select user_id, pharmacy_id into v_user, v_pharmacy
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

  insert into public.notifications (
    user_id, pharmacy_id, type, title, body, data
  )
  values (
    v_user, v_pharmacy, 'chat', 'رد جديد من الصيدلاني', v_body,
    jsonb_build_object('consultation_id', new.consultation_id)
  );

  return new;
end;
$$;

-- Keep the order history tenant and reason complete.
create or replace function public.log_order_status_change()
returns trigger
language plpgsql
security definer
set search_path = public
as $$
begin
  if new.status is distinct from old.status then
    insert into public.order_status_history (
      order_id, pharmacy_id, old_status, new_status, changed_by, reason
    )
    values (
      new.id, new.pharmacy_id, old.status, new.status,
      public.current_profile_id(), coalesce(new.status_reason, '')
    );
  end if;
  return new;
end;
$$;

-- ------------------------------------------------------------
-- 3) Cart and checkout
-- ------------------------------------------------------------
create or replace function public.add_to_cart(
  p_product_id bigint,
  p_quantity integer default 1
)
returns void
language plpgsql
security definer
set search_path = public
as $$
declare
  v_user bigint := public.current_profile_id();
  v_stock integer;
  v_active boolean;
  v_pharmacy bigint;
  v_accepting boolean;
begin
  if v_user is null then
    raise exception 'AUTH_REQUIRED';
  end if;
  if p_quantity is null or p_quantity < 1 then
    raise exception 'INVALID_QUANTITY';
  end if;

  select p.stock, p.active, p.pharmacy_id
    into v_stock, v_active, v_pharmacy
    from public.products p
   where p.id = p_product_id;

  if not found or v_pharmacy is null then
    raise exception 'PRODUCT_NOT_FOUND';
  end if;
  if not v_active then
    raise exception 'PRODUCT_NOT_FOUND';
  end if;
  if not public.is_approved_pharmacy(v_pharmacy) then
    raise exception 'PHARMACY_NOT_AVAILABLE';
  end if;

  select ps.accepting_orders into v_accepting
  from public.pharmacy_settings ps
  where ps.pharmacy_id = v_pharmacy;
  if coalesce(v_accepting, true) = false then
    raise exception 'PHARMACY_NOT_ACCEPTING_ORDERS';
  end if;
  if v_stock < 1 then
    raise exception 'OUT_OF_STOCK';
  end if;

  if exists (
    select 1
    from public.cart_items ci
    where ci.user_id = v_user
      and ci.pharmacy_id is not null
      and ci.pharmacy_id <> v_pharmacy
  ) then
    raise exception 'CART_PHARMACY_MISMATCH';
  end if;

  insert into public.cart_items as ci (user_id, product_id, quantity, pharmacy_id)
  values (v_user, p_product_id, least(p_quantity, v_stock, 99), v_pharmacy)
  on conflict (user_id, product_id)
  do update set
    quantity = least(ci.quantity + excluded.quantity, v_stock, 99),
    pharmacy_id = excluded.pharmacy_id;

  if not found then
    raise exception 'OUT_OF_STOCK';
  end if;
end;
$$;

create or replace function public.checkout(
  p_address_id bigint,
  p_payment_method text,
  p_notes text,
  p_client_order_id text
)
returns bigint
language plpgsql
security definer
set search_path = public
as $$
declare
  v_user bigint := public.current_profile_id();
  v_order_id bigint;
  v_existing bigint;
  v_token text := nullif(btrim(coalesce(p_client_order_id, '')), '');
  v_address_text text;
  v_pharmacy_id bigint;
  v_pharmacy_count integer;
  v_pharmacy_status text;
  v_accepting boolean;
  v_subtotal numeric(12, 2) := 0;
  v_delivery_fee numeric(12, 2) := 1000;
  v_free_threshold numeric(12, 2) := 10000;
  v_min_total numeric(12, 2) := 0;
  v_delivery numeric(12, 2);
  v_total numeric(12, 2);
  v_item record;
  v_payment text := lower(coalesce(nullif(btrim(p_payment_method), ''), 'cash'));
begin
  if v_user is null then
    raise exception 'AUTH_REQUIRED';
  end if;
  if v_token is not null and length(v_token) > 128 then
    raise exception 'INVALID_IDEMPOTENCY_KEY';
  end if;

  -- Same key waits for the first attempt and then returns its order.
  if v_token is not null then
    perform pg_advisory_xact_lock(hashtextextended('checkout:' || v_token, 0));
    select o.id into v_existing
    from public.orders o
    where o.user_id = v_user
      and o.client_order_id = v_token
    limit 1;
    if v_existing is not null then
      return v_existing;
    end if;
  end if;

  if v_payment not in ('cash', 'card', 'wallet') then
    raise exception 'INVALID_PAYMENT_METHOD';
  end if;

  if not exists (
    select 1 from public.addresses a
    where a.id = p_address_id and a.user_id = v_user
  ) then
    raise exception 'INVALID_ADDRESS';
  end if;

  select concat_ws('، ', city, district, street, building)
    into v_address_text
    from public.addresses
   where id = p_address_id and user_id = v_user;

  if not exists (
    select 1 from public.cart_items ci where ci.user_id = v_user
  ) then
    raise exception 'EMPTY_CART';
  end if;

  select
    min(coalesce(ci.pharmacy_id, p.pharmacy_id)),
    count(distinct coalesce(ci.pharmacy_id, p.pharmacy_id))::integer
    into v_pharmacy_id, v_pharmacy_count
  from public.cart_items ci
  join public.products p on p.id = ci.product_id
  where ci.user_id = v_user;

  if v_pharmacy_id is null then
    raise exception 'CART_PHARMACY_MISSING';
  end if;
  if v_pharmacy_count <> 1 then
    raise exception 'CART_MULTIPLE_PHARMACIES';
  end if;

  select status into v_pharmacy_status
  from public.pharmacies where id = v_pharmacy_id;
  if v_pharmacy_status is distinct from 'approved' then
    raise exception 'PHARMACY_NOT_AVAILABLE';
  end if;

  select ps.accepting_orders, ps.delivery_fee,
         ps.free_delivery_threshold, ps.min_order_total
    into v_accepting, v_delivery_fee, v_free_threshold, v_min_total
    from public.pharmacy_settings ps
   where ps.pharmacy_id = v_pharmacy_id;

  v_accepting := coalesce(v_accepting, true);
  v_delivery_fee := greatest(coalesce(v_delivery_fee, 1000), 0);
  v_free_threshold := greatest(coalesce(v_free_threshold, 10000), 0);
  v_min_total := greatest(coalesce(v_min_total, 0), 0);

  if not v_accepting then
    raise exception 'PHARMACY_NOT_ACCEPTING_ORDERS';
  end if;

  -- Deterministic lock order prevents two checkouts from deadlocking.
  for v_item in
    select p.id, p.name, p.price, p.stock, ci.quantity, p.pharmacy_id
    from public.cart_items ci
    join public.products p on p.id = ci.product_id
    where ci.user_id = v_user
    order by p.id
    for update of p
  loop
    if v_item.pharmacy_id is null or v_item.pharmacy_id <> v_pharmacy_id then
      raise exception 'CART_PHARMACY_MISMATCH';
    end if;
    if v_item.quantity < 1 or v_item.quantity > v_item.stock then
      raise exception 'OUT_OF_STOCK:%', v_item.name;
    end if;
    v_subtotal := v_subtotal + (v_item.price * v_item.quantity);
  end loop;

  if v_subtotal < v_min_total then
    raise exception 'MIN_ORDER_TOTAL:%', v_min_total;
  end if;

  v_delivery := case
    when v_free_threshold > 0 and v_subtotal >= v_free_threshold then 0
    else v_delivery_fee
  end;
  v_total := v_subtotal + v_delivery;

  insert into public.orders (
    user_id, pharmacy_id, status, subtotal, delivery_fee, total,
    address_id, address_text, payment_method, notes, client_order_id
  )
  values (
    v_user, v_pharmacy_id, 'pending', v_subtotal, v_delivery, v_total,
    p_address_id, coalesce(v_address_text, ''), v_payment,
    coalesce(p_notes, ''), v_token
  )
  returning id into v_order_id;

  insert into public.order_items (
    order_id, pharmacy_id, product_id, name, price, quantity
  )
  select v_order_id, v_pharmacy_id, p.id, p.name, p.price, ci.quantity
  from public.cart_items ci
  join public.products p on p.id = ci.product_id
  where ci.user_id = v_user;

  update public.products p
     set stock = p.stock - ci.quantity,
         sold = p.sold + ci.quantity,
         updated_at = now()
    from public.cart_items ci
   where ci.user_id = v_user
     and p.id = ci.product_id
     and p.pharmacy_id = v_pharmacy_id;

  insert into public.inventory_movements (
    pharmacy_id, product_id, order_id, delta, reason,
    actor_profile_id, note
  )
  select v_pharmacy_id, p.id, v_order_id, -ci.quantity, 'order_created',
         v_user, 'Checkout #' || v_order_id
  from public.cart_items ci
  join public.products p on p.id = ci.product_id
  where ci.user_id = v_user;

  delete from public.cart_items where user_id = v_user;

  insert into public.notifications (
    user_id, pharmacy_id, type, title, body, data
  )
  values (
    v_user,
    v_pharmacy_id,
    'order',
    'تم استلام طلبك بنجاح ✅',
    'طلبك رقم #' || v_order_id || ' قيد التجهيز، وسنبلغك عند خروجه للتوصيل.',
    jsonb_build_object('order_id', v_order_id, 'pharmacy_id', v_pharmacy_id)
  );

  perform public.write_audit_log(
    v_pharmacy_id,
    'order.created',
    'order',
    v_order_id::text,
    null,
    jsonb_build_object(
      'status', 'pending',
      'subtotal', v_subtotal,
      'delivery_fee', v_delivery,
      'total', v_total,
      'payment_method', v_payment
    ),
    jsonb_build_object('customer_profile_id', v_user)
  );

  return v_order_id;
end;
$$;

-- Three-argument compatibility wrapper for the existing Flutter app.
create or replace function public.checkout(
  p_address_id bigint,
  p_payment_method text default 'cash',
  p_notes text default ''
)
returns bigint
language plpgsql
security definer
set search_path = public
as $$
begin
  return public.checkout(p_address_id, p_payment_method, p_notes, null);
end;
$$;

revoke all on function public.add_to_cart(bigint, integer) from public;
revoke all on function public.checkout(bigint, text, text, text) from public;
revoke all on function public.checkout(bigint, text, text) from public;
grant execute on function public.add_to_cart(bigint, integer) to authenticated;
grant execute on function public.checkout(bigint, text, text, text) to authenticated;
grant execute on function public.checkout(bigint, text, text) to authenticated;

-- ------------------------------------------------------------
-- 4) Order state machine
-- ------------------------------------------------------------
create or replace function public.set_order_status(
  p_order_id bigint,
  p_status text,
  p_reason text
)
returns void
language plpgsql
security definer
set search_path = public
as $$
declare
  v_actor bigint := public.current_profile_id();
  v_owner bigint;
  v_old text;
  v_pharmacy_id bigint;
  v_is_platform boolean := public.is_platform_admin();
  v_is_member boolean := false;
  v_actor_role text;
  v_reason text := nullif(btrim(coalesce(p_reason, '')), '');
  v_allowed text[];
begin
  if p_status not in (
    'pending', 'confirmed', 'preparing', 'shipped', 'delivered', 'cancelled'
  ) then
    raise exception 'INVALID_STATUS';
  end if;

  select o.user_id, o.status, o.pharmacy_id
    into v_owner, v_old, v_pharmacy_id
    from public.orders o
   where o.id = p_order_id
   for update;

  if not found then
    raise exception 'ORDER_NOT_FOUND';
  end if;
  if v_actor is null then
    raise exception 'AUTH_REQUIRED';
  end if;

  if v_pharmacy_id is not null then
    v_is_member := public.is_pharmacy_member(v_pharmacy_id);
  end if;

  if not v_is_platform and not v_is_member then
    -- A customer may cancel only their own order while it is pending.
    if v_owner <> v_actor then
      raise exception 'FORBIDDEN';
    end if;
    if p_status <> 'cancelled' then
      raise exception 'FORBIDDEN';
    end if;
    if v_old = 'cancelled' then
      raise exception 'ORDER_ALREADY_CANCELLED';
    end if;
    if v_old <> 'pending' then
      raise exception 'ORDER_ALREADY_CONFIRMED';
    end if;
  else
    if not v_is_platform then
      if p_status = 'cancelled' then
        if not public.has_pharmacy_permission(v_pharmacy_id, 'orders.cancel') then
          raise exception 'FORBIDDEN';
        end if;
      elsif not public.has_pharmacy_permission(v_pharmacy_id, 'orders.update') then
        raise exception 'FORBIDDEN';
      end if;
    end if;
  end if;

  if p_status = v_old then
    return;
  end if;

  v_allowed := case v_old
    when 'pending' then array['confirmed', 'cancelled']
    when 'confirmed' then array['preparing', 'cancelled']
    when 'preparing' then array['shipped', 'cancelled']
    when 'shipped' then array['delivered', 'cancelled']
    else array[]::text[]
  end;

  if not (p_status = any(v_allowed)) then
    raise exception 'INVALID_TRANSITION:%->%', v_old, p_status;
  end if;

  v_actor_role := case
    when v_is_platform then 'platform_admin'
    when v_is_member then (
      select pm.role from public.pharmacy_members pm
      where pm.pharmacy_id = v_pharmacy_id
        and pm.profile_id = v_actor
        and pm.status = 'active'
      limit 1
    )
    else 'customer'
  end;

  -- Restore stock exactly once, even if an operator retries.
  if p_status = 'cancelled' then
    if not exists (
      select 1 from public.inventory_movements
      where order_id = p_order_id and reason = 'order_cancelled'
    ) then
      update public.products p
         set stock = p.stock + oi.quantity,
             sold = greatest(p.sold - oi.quantity, 0),
             updated_at = now()
        from (
          select product_id, sum(quantity)::integer as quantity
          from public.order_items
          where order_id = p_order_id
          group by product_id
        ) oi
       where p.id = oi.product_id
         and (v_pharmacy_id is null or p.pharmacy_id = v_pharmacy_id);

      insert into public.inventory_movements (
        pharmacy_id, product_id, order_id, delta, reason,
        actor_profile_id, note
      )
      select coalesce(v_pharmacy_id, p.pharmacy_id), oi.product_id,
             p_order_id, oi.quantity, 'order_cancelled',
             v_actor, coalesce(v_reason, '')
      from (
        select product_id, sum(quantity)::integer as quantity
        from public.order_items
        where order_id = p_order_id
        group by product_id
      ) oi
      join public.products p on p.id = oi.product_id
      where coalesce(v_pharmacy_id, p.pharmacy_id) is not null;
    end if;
  end if;

  update public.orders
     set status = p_status,
         status_reason = coalesce(v_reason, ''),
         updated_at = now()
   where id = p_order_id;

  insert into public.notifications (
    user_id, pharmacy_id, type, title, body, data
  )
  values (
    v_owner,
    v_pharmacy_id,
    'order_status',
    case when p_status = 'cancelled' then 'تم إلغاء طلبك' else 'تحديث حالة الطلب' end,
    'طلبك رقم #' || p_order_id || ' أصبح: ' ||
    case p_status
      when 'pending' then 'بانتظار التأكيد'
      when 'confirmed' then 'تم التأكيد'
      when 'preparing' then 'قيد التجهيز'
      when 'shipped' then 'في الطريق'
      when 'delivered' then 'تم التسليم'
      when 'cancelled' then 'ملغي'
      else p_status
    end,
    jsonb_build_object(
      'order_id', p_order_id,
      'status', p_status,
      'reason', coalesce(v_reason, '')
    )
  );

  perform public.write_audit_log(
    v_pharmacy_id,
    'order.status_changed',
    'order',
    p_order_id::text,
    jsonb_build_object('status', v_old),
    jsonb_build_object('status', p_status, 'reason', coalesce(v_reason, '')),
    jsonb_build_object('actor_role', v_actor_role)
  );
end;
$$;

-- Two-argument compatibility wrapper for the existing admin web.
create or replace function public.set_order_status(
  p_order_id bigint,
  p_status text
)
returns void
language plpgsql
security definer
set search_path = public
as $$
begin
  perform public.set_order_status(p_order_id, p_status, '');
end;
$$;

revoke all on function public.set_order_status(bigint, text, text) from public;
revoke all on function public.set_order_status(bigint, text) from public;
grant execute on function public.set_order_status(bigint, text, text) to authenticated;
grant execute on function public.set_order_status(bigint, text) to authenticated;

-- ------------------------------------------------------------
-- 5) Chat read receipts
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
  v_owner bigint;
  v_pharmacy_id bigint;
begin
  if v_user is null then
    raise exception 'AUTH_REQUIRED';
  end if;

  select c.user_id, c.pharmacy_id into v_owner, v_pharmacy_id
  from public.consultations c
  where c.id = p_consultation_id;

  if not found then
    raise exception 'CONSULTATION_NOT_FOUND';
  end if;

  if p_as_pharmacist then
    if not public.is_platform_admin() then
      if v_pharmacy_id is null
         or not public.is_pharmacy_member(v_pharmacy_id)
         or not public.has_pharmacy_permission(v_pharmacy_id, 'chat.view') then
        raise exception 'FORBIDDEN';
      end if;
    end if;

    update public.consultation_messages
       set read_by_pharmacist_at = now()
     where consultation_id = p_consultation_id
       and sender = 'user'
       and read_by_pharmacist_at is null;

    update public.consultations
       set pharmacist_unread_count = 0,
           pharmacist_last_read_at = now(),
           updated_at = now()
     where id = p_consultation_id;

    return;
  end if;

  if v_owner <> v_user then
    raise exception 'FORBIDDEN';
  end if;

  update public.consultation_messages
     set read_by_user_at = now()
   where consultation_id = p_consultation_id
     and sender = 'pharmacist'
     and read_by_user_at is null;

  update public.consultations
     set user_unread_count = 0,
         user_last_read_at = now(),
         updated_at = now()
   where id = p_consultation_id and user_id = v_user;
end;
$$;

revoke all on function public.mark_consultation_read(bigint, boolean) from public;
grant execute on function public.mark_consultation_read(bigint, boolean) to authenticated;

-- ------------------------------------------------------------
-- 6) Admin notifications and dashboard counts
-- ------------------------------------------------------------
create or replace function public.mark_admin_notifications_read(
  p_ids bigint[] default null,
  p_kind text default null
)
returns void
language plpgsql
security definer
set search_path = public
as $$
declare
  v_user bigint := public.current_profile_id();
begin
  if v_user is null and not public.is_platform_admin() then
    raise exception 'AUTH_REQUIRED';
  end if;

  update public.admin_notifications
     set is_read = true
   where is_read = false
     and (p_ids is null or id = any(p_ids))
     and (p_kind is null or kind = p_kind)
     and (
       public.is_platform_admin()
       or recipient_profile_id = v_user
       or (
         pharmacy_id is not null
         and public.is_pharmacy_member(pharmacy_id)
       )
     );
end;
$$;

revoke all on function public.mark_admin_notifications_read(bigint[], text) from public;
grant execute on function public.mark_admin_notifications_read(bigint[], text) to authenticated;

create or replace function public.pharmacy_dashboard_counts(p_pharmacy_id bigint)
returns jsonb
language plpgsql
security definer
set search_path = public
as $$
declare
  v_user bigint := public.current_profile_id();
begin
  if p_pharmacy_id is null
     or not public.is_pharmacy_member(p_pharmacy_id)
     or not (
       public.has_pharmacy_permission(p_pharmacy_id, 'orders.view')
       or public.has_pharmacy_permission(p_pharmacy_id, 'reports.view')
     ) then
    raise exception 'FORBIDDEN';
  end if;

  return jsonb_build_object(
    'pending_orders',
      (select count(*) from public.orders
        where pharmacy_id = p_pharmacy_id and status = 'pending'),
    'active_orders',
      (select count(*) from public.orders
        where pharmacy_id = p_pharmacy_id
          and status in ('confirmed', 'preparing', 'shipped')),
    'today_orders',
      (select count(*) from public.orders
        where pharmacy_id = p_pharmacy_id
          and created_at >= date_trunc('day', now())),
    'today_revenue',
      (select coalesce(sum(total), 0) from public.orders
        where pharmacy_id = p_pharmacy_id
          and status <> 'cancelled'
          and created_at >= date_trunc('day', now())),
    'pending_consultations',
      (select count(*) from public.consultations
        where pharmacy_id = p_pharmacy_id and status = 'pending'),
    'unread_messages',
      (select coalesce(sum(pharmacist_unread_count), 0)
         from public.consultations
        where pharmacy_id = p_pharmacy_id
          and pharmacist_unread_count > 0),
    'open_tickets',
      (select count(*) from public.support_tickets
        where pharmacy_id = p_pharmacy_id and status <> 'closed'),
    'pending_prescriptions',
      (select count(*) from public.prescriptions
        where pharmacy_id = p_pharmacy_id and status in ('pending', 'reviewing')),
    'low_stock',
      (select count(*) from public.inventory
        where pharmacy_id = p_pharmacy_id
          and quantity_on_hand <= low_stock_threshold),
    'unread_notifications',
      (select count(*) from public.admin_notifications
        where pharmacy_id = p_pharmacy_id
          and is_read = false
          and (recipient_profile_id is null or recipient_profile_id = v_user))
  );
end;
$$;

revoke all on function public.pharmacy_dashboard_counts(bigint) from public;
grant execute on function public.pharmacy_dashboard_counts(bigint) to authenticated;

-- Compatibility name used by the old admin web. It resolves the
-- active pharmacy for a member, or returns platform totals for a
-- platform administrator.
drop function if exists public.admin_dashboard_counts();
create or replace function public.admin_dashboard_counts(
  p_pharmacy_id bigint default null
)
returns jsonb
language plpgsql
security definer
set search_path = public
as $$
declare
  v_user bigint := public.current_profile_id();
  v_pharmacy_id bigint := p_pharmacy_id;
begin
  if v_pharmacy_id is not null then
    return public.pharmacy_dashboard_counts(v_pharmacy_id);
  end if;

  if public.is_platform_admin() then
    return public.platform_dashboard_counts();
  end if;

  if v_user is null then
    raise exception 'AUTH_REQUIRED';
  end if;

  select pm.pharmacy_id into v_pharmacy_id
  from public.pharmacy_members pm
  where pm.profile_id = v_user
    and pm.status = 'active'
  order by pm.pharmacy_id
  limit 1;

  if v_pharmacy_id is null then
    raise exception 'FORBIDDEN';
  end if;

  return public.pharmacy_dashboard_counts(v_pharmacy_id);
end;
$$;

revoke all on function public.admin_dashboard_counts(bigint) from public;
grant execute on function public.admin_dashboard_counts(bigint) to authenticated;

create or replace function public.platform_dashboard_counts()
returns jsonb
language plpgsql
security definer
set search_path = public
as $$
begin
  if not public.is_platform_admin() then
    raise exception 'FORBIDDEN';
  end if;

  return jsonb_build_object(
    'pharmacies_total',
      (select count(*) from public.pharmacies),
    'pharmacies_approved',
      (select count(*) from public.pharmacies where status = 'approved'),
    'pharmacies_pending',
      (select count(*) from public.pharmacies where status = 'pending_review'),
    'pharmacies_suspended',
      (select count(*) from public.pharmacies where status = 'suspended'),
    'profiles_total',
      (select count(*) from public.profiles where account_status = 'active'),
    'orders_total',
      (select count(*) from public.orders),
    'orders_today',
      (select count(*) from public.orders where created_at >= date_trunc('day', now())),
    'gmv_total',
      (select coalesce(sum(total), 0) from public.orders where status <> 'cancelled'),
    'open_tickets',
      (select count(*) from public.support_tickets where status <> 'closed'),
    'pending_prescriptions',
      (select count(*) from public.prescriptions where status in ('pending', 'reviewing')),
    'unread_notifications',
      (select count(*) from public.admin_notifications
        where is_read = false and (scope = 'platform' or pharmacy_id is null))
  );
end;
$$;

revoke all on function public.platform_dashboard_counts() from public;
grant execute on function public.platform_dashboard_counts() to authenticated;

-- ------------------------------------------------------------
-- 7) Prescription review, support, inventory
-- ------------------------------------------------------------
create or replace function public.review_prescription(
  p_prescription_id bigint,
  p_status text,
  p_note text default ''
)
returns void
language plpgsql
security definer
set search_path = public
as $$
declare
  v_user bigint := public.current_profile_id();
  v_owner bigint;
  v_pharmacy_id bigint;
  v_old text;
  v_note text := coalesce(p_note, '');
begin
  if p_status not in ('pending', 'reviewing', 'approved', 'rejected', 'ready') then
    raise exception 'INVALID_STATUS';
  end if;

  select rx.user_id, rx.pharmacy_id, rx.status
    into v_owner, v_pharmacy_id, v_old
    from public.prescriptions rx
   where rx.id = p_prescription_id
   for update;

  if not found then
    raise exception 'PRESCRIPTION_NOT_FOUND';
  end if;

  if not public.is_platform_admin() then
    if v_pharmacy_id is null
       or not public.is_pharmacy_member(v_pharmacy_id)
       or not public.has_pharmacy_permission(v_pharmacy_id, 'prescriptions.review') then
      raise exception 'FORBIDDEN';
    end if;
  end if;

  if p_status = v_old then
    return;
  end if;

  update public.prescriptions
     set status = p_status,
         review_note = v_note,
         reviewed_by = v_user,
         reviewed_at = now(),
         updated_at = now()
   where id = p_prescription_id;

  insert into public.notifications (
    user_id, pharmacy_id, type, title, body, data
  )
  values (
    v_owner,
    v_pharmacy_id,
    'prescription',
    'تحديث الوصفة الطبية #' || p_prescription_id,
    case p_status
      when 'reviewing' then 'وصفتك قيد المراجعة من الصيدلية.'
      when 'approved' then 'تمت الموافقة على وصفتك.'
      when 'rejected' then 'لم نتمكن من اعتماد الوصفة. يرجى مراجعة الملاحظات.'
      when 'ready' then 'وصفتك جاهزة للاستلام أو التوصيل.'
      else 'تم تحديث حالة وصفتك.'
    end,
    jsonb_build_object('prescription_id', p_prescription_id, 'status', p_status)
  );

  perform public.write_audit_log(
    v_pharmacy_id,
    'prescription.status_changed',
    'prescription',
    p_prescription_id::text,
    jsonb_build_object('status', v_old),
    jsonb_build_object('status', p_status, 'review_note', v_note)
  );
end;
$$;

revoke all on function public.review_prescription(bigint, text, text) from public;
grant execute on function public.review_prescription(bigint, text, text) to authenticated;

create or replace function public.set_support_ticket_status(
  p_ticket_id bigint,
  p_status text,
  p_note text default ''
)
returns void
language plpgsql
security definer
set search_path = public
as $$
declare
  v_user bigint := public.current_profile_id();
  v_owner bigint;
  v_pharmacy_id bigint;
  v_old text;
begin
  if p_status not in ('open', 'in_progress', 'closed') then
    raise exception 'INVALID_STATUS';
  end if;

  select st.user_id, st.pharmacy_id, st.status
    into v_owner, v_pharmacy_id, v_old
    from public.support_tickets st
   where st.id = p_ticket_id
   for update;

  if not found then
    raise exception 'SUPPORT_TICKET_NOT_FOUND';
  end if;

  if not public.is_platform_admin() then
    if v_pharmacy_id is null
       or not public.is_pharmacy_member(v_pharmacy_id)
       or not public.has_pharmacy_permission(v_pharmacy_id, 'support.reply') then
      raise exception 'FORBIDDEN';
    end if;
  end if;

  if p_status = v_old then
    return;
  end if;

  update public.support_tickets
     set status = p_status,
         assigned_to = coalesce(assigned_to, v_user),
         updated_at = now()
   where id = p_ticket_id;

  insert into public.notifications (
    user_id, pharmacy_id, type, title, body, data
  )
  values (
    v_owner,
    v_pharmacy_id,
    'support',
    'تحديث تذكرة الدعم #' || p_ticket_id,
    case p_status
      when 'open' then 'أُعيد فتح تذكرة الدعم.'
      when 'in_progress' then 'تذكرة الدعم قيد المتابعة.'
      when 'closed' then 'تم إغلاق تذكرة الدعم.'
      else 'تم تحديث تذكرة الدعم.'
    end || case when coalesce(p_note, '') <> '' then ' ' || left(p_note, 300) else '' end,
    jsonb_build_object('ticket_id', p_ticket_id, 'status', p_status)
  );

  perform public.write_audit_log(
    v_pharmacy_id,
    'support.status_changed',
    'support_ticket',
    p_ticket_id::text,
    jsonb_build_object('status', v_old),
    jsonb_build_object('status', p_status, 'note', coalesce(p_note, ''))
  );
end;
$$;

revoke all on function public.set_support_ticket_status(bigint, text, text) from public;
grant execute on function public.set_support_ticket_status(bigint, text, text) to authenticated;

create or replace function public.adjust_inventory(
  p_pharmacy_id bigint,
  p_product_id bigint,
  p_delta integer,
  p_reason text,
  p_note text default ''
)
returns integer
language plpgsql
security definer
set search_path = public
as $$
declare
  v_user bigint := public.current_profile_id();
  v_stock integer;
  v_pharmacy_id bigint;
  v_new_stock integer;
begin
  if p_pharmacy_id is null
     or not public.is_pharmacy_member(p_pharmacy_id)
     or not public.has_pharmacy_permission(p_pharmacy_id, 'inventory.adjust') then
    raise exception 'FORBIDDEN';
  end if;
  if p_delta is null or p_delta = 0 then
    raise exception 'INVALID_QUANTITY';
  end if;
  if p_reason not in (
    'manual_adjustment', 'restock', 'correction', 'return'
  ) then
    raise exception 'INVALID_REASON';
  end if;

  select p.stock, p.pharmacy_id into v_stock, v_pharmacy_id
  from public.products p
  where p.id = p_product_id
  for update;

  if not found or v_pharmacy_id <> p_pharmacy_id then
    raise exception 'PRODUCT_NOT_FOUND';
  end if;

  v_new_stock := v_stock + p_delta;
  if v_new_stock < 0 then
    raise exception 'INSUFFICIENT_STOCK';
  end if;

  update public.products
     set stock = v_new_stock,
         updated_at = now()
   where id = p_product_id;

  insert into public.inventory_movements (
    pharmacy_id, product_id, delta, reason, actor_profile_id, note
  )
  values (
    p_pharmacy_id, p_product_id, p_delta, p_reason, v_user,
    coalesce(p_note, '')
  );

  perform public.write_audit_log(
    p_pharmacy_id,
    'inventory.adjusted',
    'product',
    p_product_id::text,
    jsonb_build_object('stock', v_stock),
    jsonb_build_object('stock', v_new_stock),
    jsonb_build_object('delta', p_delta, 'reason', p_reason)
  );

  return v_new_stock;
end;
$$;

revoke all on function public.adjust_inventory(bigint, bigint, integer, text, text) from public;
grant execute on function public.adjust_inventory(bigint, bigint, integer, text, text) to authenticated;

-- ------------------------------------------------------------
-- 8) Pharmacy profile / settings
-- ------------------------------------------------------------
create or replace function public.update_pharmacy_settings(
  p_pharmacy_id bigint,
  p_patch jsonb
)
returns void
language plpgsql
security definer
set search_path = public
as $$
declare
  v_old jsonb;
  v_new jsonb;
begin
  if p_pharmacy_id is null
     or not public.is_pharmacy_member(p_pharmacy_id)
     or not public.has_pharmacy_permission(p_pharmacy_id, 'pharmacy.settings.edit') then
    raise exception 'FORBIDDEN';
  end if;
  if p_patch is null or jsonb_typeof(p_patch) <> 'object' then
    raise exception 'INVALID_SETTINGS';
  end if;

  select to_jsonb(ps) into v_old
  from public.pharmacy_settings ps
  where ps.pharmacy_id = p_pharmacy_id;

  insert into public.pharmacy_settings (pharmacy_id)
  values (p_pharmacy_id)
  on conflict (pharmacy_id) do nothing;

  update public.pharmacy_settings
     set delivery_fee = case
           when p_patch ? 'delivery_fee'
             then greatest((p_patch ->> 'delivery_fee')::numeric, 0)
           else delivery_fee end,
         free_delivery_threshold = case
           when p_patch ? 'free_delivery_threshold'
             then greatest((p_patch ->> 'free_delivery_threshold')::numeric, 0)
           else free_delivery_threshold end,
         min_order_total = case
           when p_patch ? 'min_order_total'
             then greatest((p_patch ->> 'min_order_total')::numeric, 0)
           else min_order_total end,
         accepting_orders = case
           when p_patch ? 'accepting_orders'
             then coalesce((p_patch ->> 'accepting_orders')::boolean, accepting_orders)
           else accepting_orders end,
         auto_confirm_orders = case
           when p_patch ? 'auto_confirm_orders'
             then coalesce((p_patch ->> 'auto_confirm_orders')::boolean, auto_confirm_orders)
           else auto_confirm_orders end,
         support_phone = case
           when p_patch ? 'support_phone' then nullif(p_patch ->> 'support_phone', '')
           else support_phone end,
         support_hours = case
           when p_patch ? 'support_hours' then nullif(p_patch ->> 'support_hours', '')
           else support_hours end,
         opening_hours = case
           when p_patch ? 'opening_hours' then p_patch -> 'opening_hours'
           else opening_hours end,
         settings = case
           when p_patch ? 'settings' then p_patch -> 'settings'
           else settings end,
         updated_at = now()
   where pharmacy_id = p_pharmacy_id;

  select to_jsonb(ps) into v_new
  from public.pharmacy_settings ps
  where ps.pharmacy_id = p_pharmacy_id;

  perform public.write_audit_log(
    p_pharmacy_id,
    'pharmacy.settings_updated',
    'pharmacy_settings',
    p_pharmacy_id::text,
    v_old,
    v_new,
    jsonb_build_object('keys', (select coalesce(jsonb_agg(key), '[]'::jsonb) from jsonb_object_keys(p_patch) key))
  );
end;
$$;

revoke all on function public.update_pharmacy_settings(bigint, jsonb) from public;
grant execute on function public.update_pharmacy_settings(bigint, jsonb) to authenticated;

create or replace function public.update_pharmacy_profile(
  p_pharmacy_id bigint,
  p_patch jsonb
)
returns void
language plpgsql
security definer
set search_path = public
as $$
declare
  v_old jsonb;
  v_new jsonb;
begin
  if p_pharmacy_id is null
     or not public.is_pharmacy_member(p_pharmacy_id)
     or not public.has_pharmacy_permission(p_pharmacy_id, 'pharmacy.profile.edit') then
    raise exception 'FORBIDDEN';
  end if;
  if p_patch is null or jsonb_typeof(p_patch) <> 'object' then
    raise exception 'INVALID_PROFILE';
  end if;
  if p_patch ? 'name' and btrim(coalesce(p_patch ->> 'name', '')) = '' then
    raise exception 'INVALID_NAME';
  end if;

  select to_jsonb(ph) into v_old
  from public.pharmacies ph
  where ph.id = p_pharmacy_id;

  update public.pharmacies
     set name = case when p_patch ? 'name' then btrim(p_patch ->> 'name') else name end,
         description = case when p_patch ? 'description' then coalesce(p_patch ->> 'description', '') else description end,
         logo_url = case when p_patch ? 'logo_url' then nullif(p_patch ->> 'logo_url', '') else logo_url end,
         cover_url = case when p_patch ? 'cover_url' then nullif(p_patch ->> 'cover_url', '') else cover_url end,
         phone = case when p_patch ? 'phone' then nullif(p_patch ->> 'phone', '') else phone end,
         email = case when p_patch ? 'email' then nullif(p_patch ->> 'email', '') else email end,
         address_text = case when p_patch ? 'address_text' then nullif(p_patch ->> 'address_text', '') else address_text end,
         city_id = case when p_patch ? 'city_id' then nullif(p_patch ->> 'city_id', '')::bigint else city_id end,
         district_id = case when p_patch ? 'district_id' then nullif(p_patch ->> 'district_id', '')::bigint else district_id end,
         latitude = case when p_patch ? 'latitude' then nullif(p_patch ->> 'latitude', '')::numeric else latitude end,
         longitude = case when p_patch ? 'longitude' then nullif(p_patch ->> 'longitude', '')::numeric else longitude end,
         license_number = case when p_patch ? 'license_number' then nullif(p_patch ->> 'license_number', '') else license_number end,
         license_expiry = case when p_patch ? 'license_expiry' then nullif(p_patch ->> 'license_expiry', '')::date else license_expiry end,
         updated_at = now()
   where id = p_pharmacy_id;

  select to_jsonb(ph) into v_new
  from public.pharmacies ph
  where ph.id = p_pharmacy_id;

  perform public.write_audit_log(
    p_pharmacy_id,
    'pharmacy.profile_updated',
    'pharmacy',
    p_pharmacy_id::text,
    v_old,
    v_new,
    jsonb_build_object('keys', (select coalesce(jsonb_agg(key), '[]'::jsonb) from jsonb_object_keys(p_patch) key))
  );
end;
$$;

revoke all on function public.update_pharmacy_profile(bigint, jsonb) from public;
grant execute on function public.update_pharmacy_profile(bigint, jsonb) to authenticated;

-- ------------------------------------------------------------
-- 9) Pharmacy lifecycle and platform administration
-- ------------------------------------------------------------
create or replace function public.create_pharmacy(
  p_slug text,
  p_name text,
  p_owner_profile_id bigint,
  p_email text default null,
  p_phone text default null,
  p_address_text text default '',
  p_city_id bigint default null,
  p_district_id bigint default null
)
returns bigint
language plpgsql
security definer
set search_path = public
as $$
declare
  v_id bigint;
  v_slug text := lower(btrim(coalesce(p_slug, '')));
begin
  if not public.is_platform_admin('platform_admin') then
    raise exception 'FORBIDDEN';
  end if;
  if v_slug !~ '^[a-z0-9]+(?:-[a-z0-9]+)*$' then
    raise exception 'INVALID_SLUG';
  end if;
  if btrim(coalesce(p_name, '')) = '' then
    raise exception 'INVALID_NAME';
  end if;
  if not exists (
    select 1 from public.profiles
    where id = p_owner_profile_id and account_status = 'active'
  ) then
    raise exception 'INVALID_OWNER';
  end if;

  insert into public.pharmacies (
    slug, name, status, owner_profile_id, email, phone,
    address_text, city_id, district_id
  )
  values (
    v_slug, btrim(p_name), 'draft', p_owner_profile_id,
    nullif(p_email, ''), nullif(p_phone, ''),
    coalesce(p_address_text, ''), p_city_id, p_district_id
  )
  returning id into v_id;

  insert into public.pharmacy_settings (pharmacy_id)
  values (v_id)
  on conflict (pharmacy_id) do nothing;

  insert into public.pharmacy_members (
    pharmacy_id, profile_id, role, permissions, status,
    accepted_at
  )
  values (
    v_id, p_owner_profile_id, 'owner', '{}'::jsonb, 'active', now()
  );

  perform public.write_audit_log(
    v_id,
    'pharmacy.created',
    'pharmacy',
    v_id::text,
    null,
    jsonb_build_object(
      'slug', v_slug,
      'name', btrim(p_name),
      'owner_profile_id', p_owner_profile_id,
      'status', 'draft'
    )
  );

  return v_id;
end;
$$;

revoke all on function public.create_pharmacy(text, text, bigint, text, text, text, bigint, bigint) from public;
grant execute on function public.create_pharmacy(text, text, bigint, text, text, text, bigint, bigint) to authenticated;

create or replace function public.submit_pharmacy_for_review(p_pharmacy_id bigint)
returns void
language plpgsql
security definer
set search_path = public
as $$
declare
  v_old text;
begin
  if p_pharmacy_id is null
     or not public.is_pharmacy_member(p_pharmacy_id)
     or not public.has_pharmacy_permission(p_pharmacy_id, 'pharmacy.profile.edit') then
    raise exception 'FORBIDDEN';
  end if;

  select status into v_old from public.pharmacies where id = p_pharmacy_id;
  if v_old is null then
    raise exception 'PHARMACY_NOT_FOUND';
  end if;
  if v_old not in ('draft', 'rejected') then
    raise exception 'INVALID_PHARMACY_STATUS';
  end if;

  update public.pharmacies
     set status = 'pending_review',
         rejected_at = null,
         updated_at = now()
   where id = p_pharmacy_id;

  insert into public.admin_notifications (
    kind, title, body, entity_type, entity_id, pharmacy_id, scope
  )
  values (
    'notification',
    'طلب توثيق صيدلية',
    'قدمت الصيدلية #' || p_pharmacy_id || ' طلب مراجعة.',
    'pharmacy',
    p_pharmacy_id,
    p_pharmacy_id,
    'platform'
  );

  perform public.write_audit_log(
    p_pharmacy_id,
    'pharmacy.submitted',
    'pharmacy',
    p_pharmacy_id::text,
    jsonb_build_object('status', v_old),
    jsonb_build_object('status', 'pending_review')
  );
end;
$$;

revoke all on function public.submit_pharmacy_for_review(bigint) from public;
grant execute on function public.submit_pharmacy_for_review(bigint) to authenticated;

create or replace function public.review_pharmacy(
  p_pharmacy_id bigint,
  p_decision text,
  p_notes text default ''
)
returns void
language plpgsql
security definer
set search_path = public
as $$
declare
  v_old text;
  v_owner bigint;
  v_notes text := coalesce(p_notes, '');
begin
  if not public.is_platform_admin('platform_admin') then
    raise exception 'FORBIDDEN';
  end if;
  if p_decision not in ('approved', 'rejected') then
    raise exception 'INVALID_DECISION';
  end if;

  select status, owner_profile_id into v_old, v_owner
  from public.pharmacies
  where id = p_pharmacy_id
  for update;

  if not found then
    raise exception 'PHARMACY_NOT_FOUND';
  end if;
  if v_old <> 'pending_review' then
    raise exception 'INVALID_PHARMACY_STATUS';
  end if;

  if p_decision = 'approved' and not exists (
    select 1 from public.pharmacy_members
    where pharmacy_id = p_pharmacy_id
      and role = 'owner'
      and status = 'active'
  ) then
    raise exception 'OWNER_REQUIRED';
  end if;

  update public.pharmacies
     set status = p_decision,
         verification_notes = v_notes,
         approved_at = case when p_decision = 'approved' then now() else approved_at end,
         rejected_at = case when p_decision = 'rejected' then now() else null end,
         updated_at = now()
   where id = p_pharmacy_id;

  if v_owner is not null then
    insert into public.notifications (
      user_id, pharmacy_id, type, title, body, data
    )
    values (
      v_owner,
      p_pharmacy_id,
      'pharmacy_status',
      case when p_decision = 'approved' then 'تم اعتماد صيدليتك' else 'تم رفض طلب التوثيق' end,
      case when p_decision = 'approved'
        then 'صيدليتك أصبحت متاحة الآن على Pharmeasy.'
        else 'يرجى مراجعة ملاحظات التوثيق وإعادة التقديم.' end
        || case when v_notes <> '' then ' ' || left(v_notes, 300) else '' end,
      jsonb_build_object('pharmacy_id', p_pharmacy_id, 'status', p_decision)
    );
  end if;

  perform public.write_audit_log(
    p_pharmacy_id,
    'pharmacy.reviewed',
    'pharmacy',
    p_pharmacy_id::text,
    jsonb_build_object('status', v_old),
    jsonb_build_object('status', p_decision, 'notes', v_notes)
  );
end;
$$;

revoke all on function public.review_pharmacy(bigint, text, text) from public;
grant execute on function public.review_pharmacy(bigint, text, text) to authenticated;

create or replace function public.suspend_pharmacy(
  p_pharmacy_id bigint,
  p_reason text default ''
)
returns void
language plpgsql
security definer
set search_path = public
as $$
declare
  v_old text;
  v_owner bigint;
  v_reason text := coalesce(p_reason, '');
begin
  if not public.is_platform_admin('platform_admin') then
    raise exception 'FORBIDDEN';
  end if;

  select status, owner_profile_id into v_old, v_owner
  from public.pharmacies where id = p_pharmacy_id for update;

  if not found then
    raise exception 'PHARMACY_NOT_FOUND';
  end if;
  if v_old <> 'approved' then
    raise exception 'INVALID_PHARMACY_STATUS';
  end if;

  update public.pharmacies
     set status = 'suspended',
         verification_notes = v_reason,
         suspended_at = now(),
         updated_at = now()
   where id = p_pharmacy_id;

  if v_owner is not null then
    insert into public.notifications (
      user_id, pharmacy_id, type, title, body, data
    )
    values (
      v_owner, p_pharmacy_id, 'pharmacy_status', 'تم تعليق صيدليتك',
      'تم تعليق الصيدلية مؤقتاً.' ||
        case when v_reason <> '' then ' ' || left(v_reason, 300) else '' end,
      jsonb_build_object('pharmacy_id', p_pharmacy_id, 'status', 'suspended')
    );
  end if;

  perform public.write_audit_log(
    p_pharmacy_id, 'pharmacy.suspended', 'pharmacy', p_pharmacy_id::text,
    jsonb_build_object('status', v_old),
    jsonb_build_object('status', 'suspended', 'reason', v_reason)
  );
end;
$$;

revoke all on function public.suspend_pharmacy(bigint, text) from public;
grant execute on function public.suspend_pharmacy(bigint, text) to authenticated;

create or replace function public.reactivate_pharmacy(
  p_pharmacy_id bigint,
  p_notes text default ''
)
returns void
language plpgsql
security definer
set search_path = public
as $$
declare
  v_old text;
  v_owner bigint;
begin
  if not public.is_platform_admin('platform_admin') then
    raise exception 'FORBIDDEN';
  end if;

  select status, owner_profile_id into v_old, v_owner
  from public.pharmacies where id = p_pharmacy_id for update;

  if not found then
    raise exception 'PHARMACY_NOT_FOUND';
  end if;
  if v_old <> 'suspended' then
    raise exception 'INVALID_PHARMACY_STATUS';
  end if;

  update public.pharmacies
     set status = 'approved',
         verification_notes = coalesce(p_notes, ''),
         approved_at = now(),
         suspended_at = null,
         updated_at = now()
   where id = p_pharmacy_id;

  if v_owner is not null then
    insert into public.notifications (
      user_id, pharmacy_id, type, title, body, data
    )
    values (
      v_owner, p_pharmacy_id, 'pharmacy_status', 'تم إعادة تفعيل صيدليتك',
      'صيدليتك متاحة الآن من جديد على Pharmeasy.',
      jsonb_build_object('pharmacy_id', p_pharmacy_id, 'status', 'approved')
    );
  end if;

  perform public.write_audit_log(
    p_pharmacy_id, 'pharmacy.reactivated', 'pharmacy', p_pharmacy_id::text,
    jsonb_build_object('status', v_old),
    jsonb_build_object('status', 'approved')
  );
end;
$$;

revoke all on function public.reactivate_pharmacy(bigint, text) from public;
grant execute on function public.reactivate_pharmacy(bigint, text) to authenticated;

create or replace function public.archive_pharmacy(
  p_pharmacy_id bigint,
  p_reason text default ''
)
returns void
language plpgsql
security definer
set search_path = public
as $$
declare
  v_old text;
begin
  if not public.is_platform_admin('platform_admin') then
    raise exception 'FORBIDDEN';
  end if;

  select status into v_old from public.pharmacies where id = p_pharmacy_id for update;
  if not found then
    raise exception 'PHARMACY_NOT_FOUND';
  end if;
  if v_old = 'archived' then
    return;
  end if;

  update public.pharmacies
     set status = 'archived',
         verification_notes = coalesce(p_reason, ''),
         archived_at = now(),
         updated_at = now()
   where id = p_pharmacy_id;

  perform public.write_audit_log(
    p_pharmacy_id, 'pharmacy.archived', 'pharmacy', p_pharmacy_id::text,
    jsonb_build_object('status', v_old),
    jsonb_build_object('status', 'archived', 'reason', coalesce(p_reason, ''))
  );
end;
$$;

revoke all on function public.archive_pharmacy(bigint, text) from public;
grant execute on function public.archive_pharmacy(bigint, text) to authenticated;

-- ------------------------------------------------------------
-- 10) Membership administration
-- ------------------------------------------------------------
create or replace function public.update_pharmacy_member(
  p_pharmacy_id bigint,
  p_profile_id bigint,
  p_role text default null,
  p_permissions jsonb default null,
  p_status text default null
)
returns void
language plpgsql
security definer
set search_path = public
as $$
declare
  v_old jsonb;
  v_new jsonb;
  v_current_role text;
begin
  if p_pharmacy_id is null
     or not public.is_pharmacy_member(p_pharmacy_id)
     or not public.has_pharmacy_permission(p_pharmacy_id, 'members.manage') then
    raise exception 'FORBIDDEN';
  end if;
  if p_role is not null and p_role not in ('owner', 'manager', 'pharmacist', 'staff') then
    raise exception 'INVALID_ROLE';
  end if;
  if p_status is not null and p_status not in ('invited', 'active', 'suspended', 'removed') then
    raise exception 'INVALID_MEMBER_STATUS';
  end if;
  if p_permissions is not null and jsonb_typeof(p_permissions) <> 'object' then
    raise exception 'INVALID_PERMISSIONS';
  end if;

  select to_jsonb(pm), pm.role into v_old, v_current_role
  from public.pharmacy_members pm
  where pm.pharmacy_id = p_pharmacy_id
    and pm.profile_id = p_profile_id;

  if v_old is null then
    raise exception 'MEMBER_NOT_FOUND';
  end if;

  if v_current_role = 'owner' then
    if not public.is_pharmacy_owner(p_pharmacy_id) then
      raise exception 'FORBIDDEN';
    end if;
    if (p_role is not null and p_role <> 'owner')
       or (p_status is not null and p_status <> 'active') then
      raise exception 'USE_TRANSFER_OWNERSHIP';
    end if;
  end if;

  if p_role = 'owner' and p_profile_id <> public.current_profile_id() then
    raise exception 'USE_TRANSFER_OWNERSHIP';
  end if;

  update public.pharmacy_members
     set role = coalesce(p_role, role),
         permissions = coalesce(p_permissions, permissions),
         status = coalesce(p_status, status),
         accepted_at = case
           when coalesce(p_status, status) = 'active' then coalesce(accepted_at, now())
           else accepted_at
         end,
         updated_at = now()
   where pharmacy_id = p_pharmacy_id and profile_id = p_profile_id;

  select to_jsonb(pm) into v_new
  from public.pharmacy_members pm
  where pm.pharmacy_id = p_pharmacy_id
    and pm.profile_id = p_profile_id;

  perform public.write_audit_log(
    p_pharmacy_id,
    'member.updated',
    'pharmacy_member',
    p_profile_id::text,
    v_old,
    v_new
  );
end;
$$;

revoke all on function public.update_pharmacy_member(bigint, bigint, text, jsonb, text) from public;
grant execute on function public.update_pharmacy_member(bigint, bigint, text, jsonb, text) to authenticated;

create or replace function public.transfer_pharmacy_ownership(
  p_pharmacy_id bigint,
  p_new_owner_profile_id bigint
)
returns void
language plpgsql
security definer
set search_path = public
as $$
declare
  v_current_owner bigint := public.current_profile_id();
  v_target_role text;
begin
  if p_pharmacy_id is null or not public.is_pharmacy_owner(p_pharmacy_id) then
    raise exception 'FORBIDDEN';
  end if;
  if p_new_owner_profile_id = v_current_owner then
    return;
  end if;

  select role into v_target_role
  from public.pharmacy_members
  where pharmacy_id = p_pharmacy_id
    and profile_id = p_new_owner_profile_id
    and status = 'active';

  if v_target_role is null then
    raise exception 'MEMBER_NOT_FOUND';
  end if;

  -- Demote first, then promote, to satisfy the one-active-owner index.
  update public.pharmacy_members
     set role = 'manager', updated_at = now()
   where pharmacy_id = p_pharmacy_id
     and profile_id = v_current_owner
     and role = 'owner';

  update public.pharmacy_members
     set role = 'owner', accepted_at = coalesce(accepted_at, now()), updated_at = now()
   where pharmacy_id = p_pharmacy_id
     and profile_id = p_new_owner_profile_id;

  update public.pharmacies
     set owner_profile_id = p_new_owner_profile_id,
         updated_at = now()
   where id = p_pharmacy_id;

  perform public.write_audit_log(
    p_pharmacy_id,
    'member.ownership_transferred',
    'pharmacy_member',
    p_new_owner_profile_id::text,
    jsonb_build_object('owner_profile_id', v_current_owner),
    jsonb_build_object('owner_profile_id', p_new_owner_profile_id)
  );
end;
$$;

revoke all on function public.transfer_pharmacy_ownership(bigint, bigint) from public;
grant execute on function public.transfer_pharmacy_ownership(bigint, bigint) to authenticated;

-- ------------------------------------------------------------
-- 11) PostgREST cache refresh
-- ------------------------------------------------------------
notify pgrst, 'reload schema';
