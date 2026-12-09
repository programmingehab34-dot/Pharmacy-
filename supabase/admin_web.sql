-- ============================================================
--  العلا فارما — سياسات لوحة التحكم (Phase 1)
--  Run this once in the Supabase SQL Editor.
--
--  الشاشة الإدارية تستخدم مفتاح publishable فقط، لذلك كل عملية
--  تحتاج سياسة RLS صريحة. ملف schema.sql يغطي القراءة والتعديل،
--  وهذا الملف يضيف الحذف الآمن للطلبات وإشعارات المدير.
-- ============================================================

-- ------------------------------------------------------------
-- 1) حذف الطلبات: للمدير فقط
--    التطبيق يسمح بالحذف النهائي للطلبات الملغاة فقط،
--    والواجهة تتحقق من الحالة قبل الإرسال.
-- ------------------------------------------------------------
drop policy if exists orders_admin_delete on public.orders;
create policy orders_admin_delete on public.orders
  for delete
  using (public.is_admin() and status = 'cancelled');

-- عناصر الطلب تُحذف تلقائياً عبر ON DELETE CASCADE،
-- ونضيف سياسة مباشرة حتى لا تفشل بعض إعدادات PostgreSQL
-- التي تطبّق RLS على إجراءات المفاتيح الأجنبية.
drop policy if exists order_items_admin_delete on public.order_items;
create policy order_items_admin_delete on public.order_items
  for delete
  using (public.is_admin());

-- ------------------------------------------------------------
-- 2) إشعارات المدير (تُستخدم في المراحل القادمة)
--    يستطيع المدير إنشاء إشعار لأي عميل وقراءة الإشعارات.
-- ------------------------------------------------------------
drop policy if exists notifications_admin_all on public.notifications;
create policy notifications_admin_all on public.notifications
  for all
  using (public.is_admin())
  with check (public.is_admin());

-- ------------------------------------------------------------
-- 3) تحقق سريع من أن الحساب الإداري مفعّل
-- ------------------------------------------------------------
select id, full_name, email, role
from public.profiles
where role = 'admin'
order by id;
