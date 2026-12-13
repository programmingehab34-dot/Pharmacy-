# تقرير المرحلة السادسة — العلا فارما

**التاريخ:** 2026-12-13  
**الفرع:** `main`  
**آخر التزام:** `b67c27a`  
**النطاق:** إصلاح الرسائل الصوتية في الاتجاهين، قفل إلغاء الطلب بعد تأكيد الصيدلية، إشعارات وعدادات لوحة المدير اللحظية، وتحسين الأداء.

---

## 1) ملخص تنفيذي

نُفّذت المرحلة السادسة على طبقتين:

- **تطبيق Flutter:** تسجيل صوتي WAV أحادي القناة عبر الميكروفون، مشغل كامل (تشغيل/إيقاف مؤقت/استكمال/سحب الشريط/مدة/خطأ/إعادة تحميل)، تحميل رسائل تدريجي، ومنع إرسال النص مرتين عند ضعف الشبكة.
- **لوحة المدير (React + Supabase):** مركز إشعارات لحظي، عدادات جانبية، نغمة قصيرة قابلة للكتم، انتقال مباشر إلى الطلب/المحادثة، وPagination لرسائل المحادثة.
- **قاعدة البيانات (Supabase فقط):** قفل إلغاء الطلب داخل RPC مع `FOR UPDATE`، سجل تدقيق، إشعارات إدارية، فهارس أداء، وتفعيل Realtime للجداول اللازمة.

لم يُستخدم Firebase، ولم يُوضع `service_role` في أي عميل. كل الوصول يمر عبر RLS وRPC.

---

## 2) الصوت في الاتجاهين

### التسجيل في تطبيق Flutter

- الانتقال إلى **WAV / PCM 16-bit** أحادي القناة بدل AAC، لتوافق أوسع مع مشغل أندرويد والمتصفحات:
  - `AudioEncoder.wav`
  - `sampleRate: 44100`
  - `numChannels: 1`
  - `AndroidAudioSource.mic`
  - `manageBluetooth: false`
- حد أقصى **120 ثانية** و**14MB**، مع إيقاف تلقائي.
- نسخة محلية من `record_android` 1.2.6 داخل `packages/record_android`، معدّلة لاحترام `audioSource` واستخدام `MIC` بدل `VOICE_COMMUNICATION` الثابت سابقاً. هذا كان السبب المرجّح للتسجيلات الصامتة على بعض الأجهزة.
- رفع الملف إلى Bucket خاص `chat-media` بمسار:
  `<ownerId>/<consultationId>/<timestamp>_<name>`
- تخزين `media_path` فقط في قاعدة البيانات، وليس رابطاً دائماً. يتم إنشاء **Signed URL** عند العرض لمدة **3600 ثانية**، ويُجدَّد عند الفشل أو بعد **50 دقيقة**.

### المشغل

- تشغيل/إيقاف مؤقت/استكمال.
- Slider قابل للسحب مع مدة الحالية/الكلية.
- مؤشر تحميل وحالة خطأ مع إعادة المحاولة.
- استخدام `duration_ms` المخزّن عند توفر مدة المشغل.
- تنظيف اشتراكات المشغل والموارد عند الخروج.
- على الويب: مشغل مخصص `ChatAudioPlayer` مع نفس الوظائف وإعادة تحميل الرابط عند الخطأ.

### ملاحظات فنية

- المتصفح قد يسجّل `audio/webm` أو `audio/mp4` حسب الجهاز؛ الـ Bucket يسمح بهذه الصيغ إضافة إلى WAV.
- الرسائل القديمة التي لا تحتوي `duration_ms` تعتمد على مدة المشغل الفعلية.

---

## 3) قفل إلغاء الطلب بعد التأكيد

### قاعدة البيانات (المصدر النهائي للحقيقة)

- تعديل RPC `set_order_status`:
  - `SELECT ... FOR UPDATE` على صف الطلب لمنع التزامن.
  - العميل يستطيع الإلغاء فقط عندما تكون الحالة `pending`.
  - بعد `confirmed` أو `preparing` أو `shipped` أو `delivered` يُرفض الإلغاء برمز:
    `ORDER_ALREADY_CONFIRMED`.
  - الطلب الملغي مسبقاً يُرفض برمز `ORDER_ALREADY_CANCELLED`.
  - التحقق من `v_actor is null` لمنع أي مستخدم بلا ملف تعريف من تمرير المقارنة.
  - إعادة الكميات إلى المخزون تتم مرة واحدة فقط عند الإلغاء الفعلي.
  - إنشاء إشعار للعميل عند كل تغيير حالة.
- RLS الحالية تمنع العميل من تحديث `orders` مباشرة؛ التحديث يمر عبر RPC فقط.
- جدول `order_status_history` يسجل:
  `order_id`, `old_status`, `new_status`, `changed_by`, `changed_at`.
- Trigger `orders_log_status_change` يعمل بعد كل تغيير حالة.

### التطبيق

- زر الإلغاء يظهر فقط للطلبات `pending`.
- بعد التأكيد يظهر زر مقفل/معطّل، وعند الضغط تظهر الرسالة الموحّدة:

> تم تأكيد طلبك من قبل الصيدلية، لذلك لا يمكن إلغاؤه الآن. يرجى التواصل مع الصيدلية للمساعدة.

- عند فشل الإلغاء تُجلب الطلبات من الخادم فوراً لتُقفل الواجهة حتى لو كانت الحالة قد تغيّرت من جهاز آخر.
- النص موحّد في `lib/core/order_messages.dart` بين شاشات تفاصيل الطلب والتتبع وقائمة طلباتي.

---

## 4) إشعارات وعدادات لوحة المدير

### جدول `admin_notifications`

أنواع مدعومة:

`order`, `consultation`, `message`, `audio`, `notification`, `intervention`

الحقول: `title`, `body`, `entity_type`, `entity_id`, `is_read`, `created_at`.

### Triggers المنشأة

| الحدث | النوع | الانتقال |
|---|---|---|
| طلب جديد | `order` | تفاصيل الطلب |
| إلغاء العميل لطلب | `intervention` | تفاصيل الطلب |
| استشارة جديدة | `consultation` | المحادثة |
| رسالة نصية من العميل | `message` | المحادثة |
| تسجيل صوتي من العميل | `audio` | المحادثة |
| تذكرة دعم جديدة | `intervention` | صفحة الدعم |
| وصفة جديدة | `intervention` | صفحة الوصفات |

- لا يُنشأ تنبيه عند إلغاء الإدارة للطلب.
- RLS: المدير فقط يقرأ/يعدّل، وTriggers تعمل `security definer`.

### الواجهة

- جرس إشعارات في الشريط العلوي مع شارة غير المقروء.
- قائمة بأحدث الإشعارات، نوع الحدث، والوقت النسبي.
- كتم النغمة محفوظ في `localStorage` بالمفتاح:
  `alola-admin-notifications-muted`.
- نغمة قصيرة عبر Web Audio، ولا تُشغّل لعناصر قديمة وصلت بعد إعادة الاتصال.
- تحديد الكل كمقروء، وتحديد إشعار واحد عند فتحه.
- انتقال مباشر عبر `navigate` مع Deep Link للمحادثة `?consultation=ID`.

### العدادات

- RPC واحد `admin_dashboard_counts()` يرجع:
  `pending_orders`, `pending_consultations`, `unread_messages`,
  `unread_notifications`, `open_tickets`, `pending_prescriptions`.
- إذا لم يُطبّق الترحيل بعد، تعمل الواجهة بـFallback عبر عدّ الجداول مباشرة، وتظهر رسائل Toast للطلبات الجديدة بدل مركز الإشعارات.
- اشتراك Realtime واحد فقط في `useAdminRealtime`، مع تنظيف عند الخروج وإعادة المزامنة بعد الانقطاع.
- لا يُضاف اشتراك `admin_notifications` إلا بعد التأكد من وجود الجدول، حتى لا يفشل الاشتراك كله على قاعدة بيانات قديمة.

---

## 5) الأداء

- فهارس:
  - `orders(status, created_at desc)` و`orders(created_at desc)`.
  - `consultations(status, last_message_at desc)` و`(created_at desc)`.
  - `consultations(pharmacist_id, pharmacist_unread_count) where > 0`.
  - `consultation_messages(consultation_id, created_at desc)`.
  - فهرس فريد `(consultation_id, client_id) where client_id is not null` لمنع التكرار.
  - `notifications(user_id, is_read, created_at desc)`.
  - `support_tickets(status, created_at desc)` و`prescriptions(status, created_at desc)`.
- تحديد أعمدة الرسائل في الويب بدل `select *`.
- Pagination:
  - الويب: أحدث 200 رسالة ثم `before=created_at` عبر `useInfiniteQuery` وزر «تحميل رسائل أقدم».
  - Flutter: أحدث 200 رسالة، ثم زر «تحميل رسائل أقدم» مع الحفاظ على موضع التمرير ودمج رسائل Realtime دون فقدان الأقدم.
- منع تكرار النص في Flutter عبر `client_id` ثابت يعاد استخدامه عند إعادة المحاولة، ومعالجة خطأ `23505` كنجاح (الرسالة وصلت والرد ضاع).
- تقليل الاستعلامات: RPC عدادات واحد، Realtime مُصفّى بقناة واحدة، وتنظيف الاشتراكات.
- الصور: ضغط/عرض مؤقت/`Lazy` عبر تحميل Signed URL عند الحاجة فقط.

---

## 6) خطوات الترحيل الإلزامية

> **مهم:** الصق **محتوى الملف كاملاً** في Supabase SQL Editor، وليس اسم الملف.

1. إن لم يكن `supabase/phase5_chat.sql` مطبّقاً، شغّله أولاً.
2. افتح Supabase Dashboard → SQL Editor.
3. انسخ محتوى:
   `supabase/phase6_order_notifications_perf.sql`
4. الصقه كاملاً ثم Run.
5. تحقق من ظهور نتيجة الاستعلام الأخير:
   `unread_admin_notifications`, `pending_orders`, `unread_messages`.
6. أعد تحميل لوحة المدير، وثبّت APK الجديد.

الملف idempotent، لا يحذف جداول أو أعمدة أو بيانات، ويوقف التنفيذ برسالة واضحة إذا لم تكن المرحلة الخامسة مطبّقة.

---

## 7) نتائج البناء والتحقق

| البند | النتيجة |
|---|---|
| `flutter analyze` | ✅ لا أخطاء |
| بناء APK (CI) | ✅ ناجح |
| بناء لوحة الويب | ✅ ناجح (`npm run build`) |
| نشر لوحة الويب | ✅ GitHub Pages |
| توقيع APK | ✅ بواسطة مفتاح المشروع عبر CI |
| فحص ZIP/المحتوى | ✅ `classes.dex` و`libapp.so` و`META-INF/ALOLA.RSA` موجودة |

### روابط

- بناء APK النهائي:
  https://github.com/programmingehab34-dot/Pharmacy-/actions/runs/49129660504
- تقرير التحليل:
  https://github.com/programmingehab34-dot/Pharmacy-/actions/runs/49129660361
- لوحة المدير:
  https://programmingehab34-dot.github.io/Pharmacy-/
- APK مباشر (arm64):
  https://github.com/programmingehab34-dot/Pharmacy-/releases/download/latest-build/app-arm64-v8a-release.apk
- نسخة CDN:
  https://raw.githubusercontent.com/programmingehab34-dot/Pharmacy-/downloads/AlOla-Pharmacy-arm64.apk

### بصمة APK النهائي

```
SHA-256: 459359bd927bf6705c62790f2dd5bf1046a49c0b5afbf5c72a527c999c8fdc66
الحجم: 22,823,852 بايت
```

---

## 8) اختبارات القبول المطلوبة على الأجهزة

لم تتوفر في بيئة التنفيذ جلسات حساب/جهاز حقيقية ولا صلاحية قاعدة بيانات مباشرة، لذلك يبقى التحقق الحسي النهائي على الجهاز:

1. **الصوت عميل ← مدير:** سجّل في التطبيق، افتح المحادثة في الويب، شغّل الصوت، اسحب الشريط، أوقف مؤقتاً ثم استكمل.
2. **الصوت مدير ← عميل:** سجّل من الويب، افتح التطبيق، كرر نفس الفحوص.
3. **الاستمرارية:** اقفل الشاشة/بدّل التطبيق ثم عد؛ يجب أن يعمل التشغيل أو يُعاد التحميل دون صمت.
4. **إلغاء طلب `pending`:** يجب أن ينجح وتعود الكميات.
5. **إلغاء طلب `confirmed`:** يجب أن يظهر الزر مقفلاً والرسالة المطلوبة. جرّب استدعاء RPC مباشرة للتأكد من رفض `ORDER_ALREADY_CONFIRMED`.
6. **التزامن:** أرسل تأكيداً من الويب وإلغاءً من التطبيق في نفس اللحظة؛ يجب أن يفوز أحدهما فقط.
7. **الإشعارات:** أنشئ طلباً، استشارة، رسالة، تسجيلاً صوتياً، تذكرة دعم، ووصفة؛ تحقق من النغمة والشارة والانتقال.
8. **الكتم:** فعّل الكتم، أعد إنشاء حدث، وتأكد من عدم وجود صوت مع استمرار الشارة.
9. **إعادة الاتصال:** افصل الشبكة ثم أعدها؛ يجب ألا تُنقر أحداث قديمة ولا تتضاعف العدادات.
10. **Pagination:** أنشئ أكثر من 200 رسالة، حمّل الأقدم، وتأكد من ثبات موضع التمرير ووصول رسالة جديدة دون فقدان الأقدم.
11. **ضعف الشبكة:** أرسل نصاً ثم افصل الشبكة قبل وصول الرد وأعد المحاولة؛ يجب ألا تتكرر الرسالة.
12. **RLS:** بحساب غير مدير، تأكد من تعذر قراءة `admin_notifications` و`order_status_history`.

---

## 9) الملفات الرئيسية

| الملف | الدور |
|---|---|
| `supabase/phase6_order_notifications_perf.sql` | القفل، التدقيق، الإشعارات، العدادات، الفهارس، Realtime، WAV |
| `lib/screens/pharmacist_chat_screen.dart` | تسجيل WAV، المشغل، Pagination، منع التكرار |
| `lib/data/supabase_repository.dart` | استعلام الرسائل، الرفع، `client_id` |
| `lib/state/app_state.dart` | تمرير `clientId`، أخطاء الإلغاء |
| `lib/core/order_messages.dart` | نص منع الإلغاء الموحّد |
| `lib/screens/order_detail_screen.dart` | زر/قفل الإلغاء |
| `lib/screens/order_tracking_screen.dart` | زر/قفل الإلغاء |
| `lib/screens/my_orders_screen.dart` | الإلغاء من القائمة |
| `packages/record_android` | نسخة 1.2.6 معدّلة لاستخدام `MIC` |
| `admin-web/src/hooks/useAdminRealtime.ts` | القناة الواحدة، العدادات، الإشعارات، الصوت |
| `admin-web/src/components/AdminNotificationsCenter.tsx` | مركز الإشعارات |
| `admin-web/src/components/ConsultationModal.tsx` | مشغل الويب، Pagination، التسجيل |
| `admin-web/src/components/AppLayout.tsx` | الشارات والمركز |
| `admin-web/src/lib/api.ts` | RPC العدادات والإشعارات والاستعلامات |
| `admin-web/src/styles/phase6.css` | تنسيقات الشارات والمركز والمشغل |

---

## 10) قيود معروفة

- التحقق الصوتي الحسي النهائي يحتاج جهازاً حقيقياً وجلسة مصرّح لها؛ لم يُجرَ داخل بيئة البناء.
- المتصفح يحدد صيغة تسجيل الويب تلقائياً (`webm`/`mp4`) حسب المنصة.
- روابط الوسائط موقّعة لمدة ساعة وتُجدَّد عند الحاجة؛ لا تُخزَّن كروابط دائمة.
- عند عدم تطبيق `phase6` تعمل الواجهة بـFallback جزئي، لكن قفل الإلغاء الجديد والإشعارات الدائمة يحتاجان الترحيل.
