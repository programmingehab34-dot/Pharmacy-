-- ============================================================
--  العلا فارما — المرحلة الرابعة (Phase 4)
--  شغّل هذا الملف مرة واحدة في Supabase SQL Editor.
--
--  ما يفعله:
--    1) يضيف مفتاح Idempotency لكل طلب حتى لا يتكرر الطلب
--       عند الضغط مرتين أو إعادة المحاولة بعد انقطاع الشبكة.
--    2) يضيف نسخة جديدة من دالة checkout تستقبل المفتاح،
--       مع إبقاء النسخة القديمة (3 معاملات) للتطبيقات القديمة.
--    3) يستخدم قفلاً استشارياً (advisory lock) لضمان أن محاولتين
--       متزامنتين بنفس المفتاح لا تنشئان طلبين.
--
--  آمن لإعادة التشغيل.
-- ============================================================

-- ------------------------------------------------------------
-- 1) عمود مفتاح الطلب + فهرس فريد
-- ------------------------------------------------------------
alter table public.orders
  add column if not exists client_order_id text;

create unique index if not exists orders_client_order_id_key
  on public.orders (client_order_id)
  where client_order_id is not null;

-- ------------------------------------------------------------
-- 2) نسخة checkout الجديدة (4 معاملات)
--    لا نضع قيماً افتراضية هنا حتى لا يحدث التباس مع النسخة القديمة.
-- ------------------------------------------------------------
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
  v_token text := nullif(trim(coalesce(p_client_order_id, '')), '');
begin
  if v_user is null then
    raise exception 'AUTH_REQUIRED';
  end if;

  if v_token is not null and length(v_token) > 128 then
    raise exception 'INVALID_IDEMPOTENCY_KEY';
  end if;

  if v_token is not null then
    -- نفس المفتاح ينتظر حتى تنتهي المحاولة الأولى، ثم يرى طلبها ويعيده.
    perform pg_advisory_xact_lock(hashtextextended(v_token, 0));

    select o.id
      into v_order_id
      from public.orders o
     where o.user_id = v_user
       and o.client_order_id = v_token
     limit 1;

    if v_order_id is not null then
      return v_order_id;
    end if;
  end if;

  -- كل قواعد السعر والمخزون والإشعارات تبقى في الدالة الأصلية.
  v_order_id := public.checkout(p_address_id, p_payment_method, p_notes);

  if v_token is not null then
    update public.orders
       set client_order_id = v_token
     where id = v_order_id
       and user_id = v_user;
  end if;

  return v_order_id;
end;
$$;

grant execute on function public.checkout(bigint, text, text, text) to authenticated;

-- تحديث ذاكرة PostgREST فوراً بعد إنشاء الدالة الجديدة.
notify pgrst, 'reload schema';

-- ------------------------------------------------------------
-- 3) تحقق سريع
-- ------------------------------------------------------------
select column_name, data_type
from information_schema.columns
where table_schema = 'public'
  and table_name = 'orders'
  and column_name = 'client_order_id';

select indexname
from pg_indexes
where schemaname = 'public'
  and tablename = 'orders'
  and indexname = 'orders_client_order_id_key';
