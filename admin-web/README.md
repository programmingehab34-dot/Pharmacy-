# لوحة تحكم Pharmeasy

واجهة إدارة حقيقية لصيدليات Pharmeasy، مبنية بـ React + Vite + TypeScript وتتصل
مباشرة بمشروع Supabase باستخدام مفتاح `publishable` وسياسات RLS فقط.

## التشغيل محلياً

```bash
cd admin-web
npm ci
npm run dev
```

القيم العامة لمشروع Supabase موجودة كاحتياطي داخل `src/lib/supabase.ts`،
ويمكن تجاوزها بملف `.env` محلي:

```env
VITE_SUPABASE_URL=https://haytbsjzsnbjtdgnyxag.supabase.co
VITE_SUPABASE_ANON_KEY=sb_publishable_...
```

لا تضع مفتاح `service_role` في هذا التطبيق أبداً.

## خطوة لازمة في Supabase

قبل استخدام زر حذف الطلب، نفّذ ملف:

```text
supabase/admin_web.sql
```

من: Supabase Dashboard → SQL Editor. الملف يضيف سياسة حذف الطلبات
الملغاة فقط، وسياسة إشعارات المدير.

## البناء والنشر

```bash
npm run build
```

ينشر مجلد `admin-web/dist` تلقائياً إلى GitHub Pages عبر:

```text
.github/workflows/admin-web.yml
```

الرابط: https://programmingehab34-dot.github.io/Pharmacy-/

## نطاق المرحلة الأولى

- تسجيل الدخول بحساب المدير.
- إحصائيات لوحة التحكم.
- إضافة وتعديل وحذف المنتجات وتعديل المخزون.
- عرض الطلبات، تغيير حالتها، وحذف الطلبات الملغاة نهائياً.
