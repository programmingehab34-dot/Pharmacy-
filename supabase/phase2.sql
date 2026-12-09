-- ============================================================
--  العلا فارما — المرحلة الثانية (Phase 2)
--  شغّل هذا الملف مرة واحدة في Supabase SQL Editor.
--
--  ما يفعله:
--    1) يجعل دالة checkout تقرأ رسوم التوصيل وحد التوصيل المجاني
--       من جدول app_settings بدلاً من قيم ثابتة.
--    2) يضمن سياسات RLS اللازمة لحذف الطلبات الملغاة، وحذف عناصرها،
--       وإنشاء إشعارات العملاء من لوحة التحكم.
--    3) يتحقق من الإعدادات والحساب الإداري.
--
--  آمن لإعادة التشغيل: كل الأوامر idempotent.
-- ============================================================

-- ------------------------------------------------------------
-- 1) دالة إنشاء الطلب مع إعدادات المتجر
--    - قراءة delivery_fee و free_delivery_threshold من app_settings
--    - تجاهل أي قيمة غير رقمية والعودة للقيم الافتراضية
-- ------------------------------------------------------------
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
declare
  v_user bigint := public.current_profile_id();
  v_order_id bigint;
  v_address_text text;
  v_subtotal numeric(12, 2) := 0;
  v_delivery numeric(12, 2);
  v_delivery_fee numeric(12, 2) := 1000;
  v_free_threshold numeric(12, 2) := 10000;
  v_total numeric(12, 2);
  v_item record;
begin
  if v_user is null then
    raise exception 'AUTH_REQUIRED';
  end if;

  if not exists (
    select 1 from public.addresses where id = p_address_id and user_id = v_user
  ) then
    raise exception 'INVALID_ADDRESS';
  end if;

  select concat_ws('، ', city, district, street, building)
    into v_address_text
    from public.addresses
   where id = p_address_id and user_id = v_user;

  if not exists (select 1 from public.cart_items where user_id = v_user) then
    raise exception 'EMPTY_CART';
  end if;

  -- رسوم التوصيل من إعدادات المتجر (قيمة رقمية فقط)
  select coalesce(
           (
             select case
                      when s.value #>> '{}' ~ '^[0-9]+(\.[0-9]+)?$'
                        then (s.value #>> '{}')::numeric
                      else null
                    end
               from public.app_settings s
              where s.key = 'delivery_fee'
           ),
           1000
         )
    into v_delivery_fee;

  -- حد التوصيل المجاني من إعدادات المتجر (قيمة رقمية فقط)
  select coalesce(
           (
             select case
                      when s.value #>> '{}' ~ '^[0-9]+(\.[0-9]+)?$'
                        then (s.value #>> '{}')::numeric
                      else null
                    end
               from public.app_settings s
              where s.key = 'free_delivery_threshold'
           ),
           10000
         )
    into v_free_threshold;

  v_delivery_fee := greatest(coalesce(v_delivery_fee, 1000), 0);
  v_free_threshold := greatest(coalesce(v_free_threshold, 10000), 0);

  for v_item in
    select p.id, p.name, p.price, p.stock, ci.quantity
      from public.cart_items ci
      join public.products p on p.id = ci.product_id
     where ci.user_id = v_user
     for update of p
  loop
    if v_item.quantity > v_item.stock then
      raise exception 'OUT_OF_STOCK:%', v_item.name;
    end if;
    v_subtotal := v_subtotal + (v_item.price * v_item.quantity);
  end loop;

  v_delivery := case
                  when v_free_threshold > 0 and v_subtotal >= v_free_threshold
                    then 0
                  else v_delivery_fee
                end;
  v_total := v_subtotal + v_delivery;

  insert into public.orders
    (user_id, status, subtotal, delivery_fee, total, address_id, address_text, payment_method, notes)
  values
    (v_user, 'pending', v_subtotal, v_delivery, v_total, p_address_id, v_address_text,
     coalesce(nullif(p_payment_method, ''), 'cash'), coalesce(p_notes, ''))
  returning id into v_order_id;

  insert into public.order_items (order_id, product_id, name, price, quantity)
  select v_order_id, p.id, p.name, p.price, ci.quantity
    from public.cart_items ci
    join public.products p on p.id = ci.product_id
   where ci.user_id = v_user;

  update public.products p
     set stock = p.stock - ci.quantity,
         sold = p.sold + ci.quantity,
         updated_at = now()
    from public.cart_items ci
   where ci.user_id = v_user and p.id = ci.product_id;

  delete from public.cart_items where user_id = v_user;

  insert into public.notifications (user_id, title, body)
  values (
    v_user,
    'تم استلام طلبك بنجاح ✅',
    'طلبك رقم #' || v_order_id || ' قيد التجهيز، وسنبلغك عند خروجه للتوصيل.'
  );

  return v_order_id;
end;
$$;

grant execute on function public.checkout(bigint, text, text) to authenticated;

-- ------------------------------------------------------------
-- 2) سياسات لوحة التحكم
--    حذف الطلب النهائي مسموح للمدير للطلبات الملغاة فقط.
-- ------------------------------------------------------------
drop policy if exists orders_admin_delete on public.orders;
create policy orders_admin_delete on public.orders
  for delete
  using (public.is_admin() and status = 'cancelled');

drop policy if exists order_items_admin_delete on public.order_items;
create policy order_items_admin_delete on public.order_items
  for delete
  using (public.is_admin());

-- يستطيع المدير قراءة/إنشاء إشعارات لأي عميل (ردود الدعم والوصفات).
drop policy if exists notifications_admin_all on public.notifications;
create policy notifications_admin_all on public.notifications
  for all
  using (public.is_admin())
  with check (public.is_admin());

-- ------------------------------------------------------------
-- 3) تحقق سريع
-- ------------------------------------------------------------
select key, value, updated_at
from public.app_settings
order by key;

select id, name, email, role
from public.profiles
where role = 'admin'
order by id;
