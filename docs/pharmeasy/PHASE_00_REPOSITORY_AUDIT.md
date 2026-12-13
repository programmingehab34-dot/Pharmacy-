# PHASE 00 — REPOSITORY AUDIT

**Project:** AlOla Pharmacy → Pharmeasy  
**Audit date:** 2026-12-13  
**Repository:** `/root/projects/AlOla_Extract/al_ola_pharmacy_flutter`  
**Branch:** `main`  
**Audited commit:** `89fd03f` (`Add phase 6 final engineering report`)  
**Working tree at start:** clean  
**Audit method:** static repository inspection (source, SQL, CI, configuration). No Supabase connection or local Flutter toolchain was available in this environment.

> This document describes what exists in the repository, not what is assumed to exist in the hosted Supabase project. A migration file being present does **not** prove it was applied to the production database. Phase 6 database application remains **unverified** until the project owner confirms it or authorized database access is provided.

---

## 1. Executive summary

The repository is a working single-pharmacy product composed of:

1. A Flutter customer/mobile application.
2. A React + TypeScript pharmacy administration web application.
3. A Supabase/PostgreSQL backend defined by a sequence of SQL files (`schema.sql`, `phase2.sql` … `phase6_order_notifications_perf.sql`).

The implemented product already covers authentication, product browsing, cart, orders, cancellation protection, order history, prescriptions, support tickets, consultations/chat with text, image and voice messages, read receipts, pagination, idempotency, in-app notifications, admin notifications, Realtime updates and Storage.

The repository is **not multi-tenant**. It has:

- One global product catalog.
- One global order stream.
- One global consultation/chat stream.
- One global settings record set.
- One global administrator notification stream.
- A single `profiles.role` value of `admin` that functions as the pharmacy administrator.
- No `pharmacies`, `pharmacy_members`, `platform_admins`, `inventory`, `audit_logs`, `subscriptions`, city/district tables, or `pharmacy_id` columns.

Therefore the transformation cannot be a cosmetic rebrand. The tenancy boundary must be added to the data model and enforced in PostgreSQL RLS, Storage policies, Realtime subscriptions and RPCs before the new marketplace/admin interfaces can be trusted.

The existing code also contains several single-tenant assumptions that become cross-tenant vulnerabilities if new UI is added without a database/security migration:

- `public.is_admin()` is a global boolean.
- Most admin read policies are `is_admin()` with no tenant filter.
- Chat and prescription Storage policies allow any admin to read every object.
- `set_order_status` allows any admin to set any order to any allowed status without a state machine.
- `orders` has a direct admin `UPDATE` policy that can change more than the status.
- `products_public_read` exposes inactive products to raw API callers.
- `profiles` has no account-status or membership model.
- `admin_dashboard_counts()` and `admin_notifications` are global.
- There is no platform administrator distinct from a pharmacy administrator.

---

## 2. Repository structure

```
al_ola_pharmacy_flutter/
├── android/                    Android host project
├── assets/                     Images and Arabic font assets
├── lib/                        Flutter application (57 Dart files)
│   ├── core/                   theme, IDs, Supabase config, order messages
│   ├── data/                   Supabase repository + legacy local SQLite helper
│   ├── models/                 domain/chat models
│   ├── screens/                customer, chat, legacy admin screens
│   ├── state/                  AppState ChangeNotifier
│   └── widgets/                shared UI
├── admin-web/                  React + TypeScript + Vite admin dashboard
│   ├── src/
│   │   ├── auth/               session/profile guard
│   │   ├── components/         layout, tables, modals, notifications
│   │   ├── hooks/              admin Realtime hook
│   │   ├── lib/                Supabase API, types, constants, formatting
│   │   ├── pages/              dashboard, orders, products, chat, reports…
│   │   └── styles/             design tokens and page styles
│   └── package.json
├── supabase/                   SQL migrations / manual SQL Editor scripts
│   ├── schema.sql              base schema, RPCs, triggers, RLS, seed
│   ├── admin_web.sql           admin delete/notification policies
│   ├── phase2.sql              settings-driven checkout, admin policies
│   ├── phase3.sql              product images bucket, Realtime
│   ├── phase4.sql              checkout idempotency
│   ├── phase5_chat.sql         chat/media/read receipts/Realtime
│   └── phase6_order_notifications_perf.sql
│                               cancel lock, audit history, admin notifications,
│                               counters, indexes, WAV support
├── docs/
│   └── phase6-final-report-ar.md
├── packages/record_android/    local patched Android recorder 1.2.6
├── .github/workflows/          APK build, analysis report, admin-web deploy
├── pubspec.yaml
└── pubspec.lock
```

There is no repository-level `test/` directory, no Dart unit/widget test suite, no React test framework, and no SQL test harness in the repository.

---

## 3. Actual technology stack

### Flutter

| Item | Value |
|---|---|
| Package name | `al_ola_pharmacy` |
| Version | `2.4.0+11` |
| Dart SDK constraint | `>=3.3.0 <4.0.0` |
| State management | `provider` + `ChangeNotifier` (`AppState`) |
| Backend client | `supabase_flutter 2.14.2` |
| Local storage | `shared_preferences 2.2.3`; a legacy `sqflite` helper exists |
| Media | `image_picker`, `record 5.1.2`, `audioplayers 6.0.0`, local patched `record_android 1.2.6` |
| Localization | `flutter_localizations`, Arabic locale, global RTL `Directionality` |
| Android | Flutter 3.19-era toolchain, Java 17 in CI, split-per-ABI release APK |

### React admin

| Item | Value |
|---|---|
| Package | `alola-admin-web` |
| Build | Vite 5 + TypeScript 5.6 (`tsc --noEmit && vite build`) |
| UI | React 18, React Router 6, TanStack Query 5, lucide-react, Recharts |
| Backend client | `@supabase/supabase-js ^2.47.10` |
| Auth | Supabase Auth email/password, profile loaded from `profiles` |
| Deployment | GitHub Pages via `.github/workflows/admin-web.yml` |

### Supabase

- PostgreSQL schema in `public`.
- Supabase Auth with `auth.users` and a `profiles` mirror table.
- Row Level Security on public tables.
- Three Storage buckets.
- Realtime publication `supabase_realtime`.
- Security-definer RPCs for checkout, status changes, cart, read receipts and admin counters.
- No Edge Functions in the repository.
- No `supabase/config.toml`, no local Supabase CLI project, no migration history table, no generated database types.

---

## 4. Current architecture

```
Flutter customer app ─┐
                      ├── Supabase Auth (email/password)
React admin web ──────┤── PostgREST tables + security-definer RPCs
                      ├── Storage: prescriptions / chat-media / product-images
                      └── Realtime: orders, products, notifications,
                          consultations, consultation_messages,
                          support_tickets, prescriptions, admin_notifications

Hosted Supabase project (URL fallback: https://haytbsjzsnbjtdgnyxag.supabase.co)
```

Both clients use the publishable/anon key only. No service-role key is present in client source in the audited files.

### Identity model today

```
auth.users (Supabase Auth)
   │ 1:1 (auth_id)
   ▼
public.profiles
   id bigint
   auth_id uuid
   name, email, phone
   role: 'customer' | 'admin'
```

`admin` is the only privileged role and is both the pharmacy administrator and the effective global administrator. There is no platform-level role and no membership table.

### Tenant model today

None. Every product, order, conversation and setting is global. Customer-owned rows use `user_id`; administrative rows use `is_admin()` as a global predicate.

---

## 5. Supabase schema inventory

### 5.1 Base tables (`schema.sql`)

| Table | Key columns | Purpose / notes |
|---|---|---|
| `profiles` | `id`, `auth_id`, `name`, `email`, `phone`, `role`, `created_at` | One row per auth user. `role` check is only `customer`/`admin`. Email unique. |
| `products` | `id`, `name`, `description`, `price`, `old_price`, `category` (text), `stock`, `requires_prescription`, `rating`, `sold`, `image_url`, `active`, timestamps | Global catalog; stock is stored directly on the product. No generic name, strength, dosage form, manufacturer or category FK. |
| `addresses` | `id`, `user_id`, label/address fields, `is_default` | Customer-owned. Single-default trigger. |
| `cart_items` | `id`, `user_id`, `product_id`, `quantity` | Unique `(user_id, product_id)`. No pharmacy constraint. |
| `orders` | `id`, `user_id`, `status`, monetary totals, `address_id`, `address_text`, `payment_method`, `notes`, timestamps | Status check: pending/confirmed/preparing/shipped/delivered/cancelled. No `pharmacy_id`. |
| `order_items` | `id`, `order_id`, `product_id`, `name`, `price`, `quantity` | Historical product name/price snapshots. `product_id` has no delete action. No `pharmacy_id`. |
| `reminders` | `id`, `user_id`, medicine/dosage/time/frequency, `active`, `last_taken` | Customer-owned. |
| `notifications` | `id`, `user_id`, `title`, `body`, `is_read`, `created_at` | Customer in-app notifications. No `type` or `pharmacy_id`. |
| `cards` | `id`, `user_id`, holder/last4/expiry/brand, `is_default` | No real card numbers are stored. UI payment is currently cash-only. |
| `prescriptions` | `id`, `user_id`, `notes`, `image_url`, `image_path`, `status`, `created_at` | Status: pending/reviewing/approved/rejected/ready. No `pharmacy_id`, no order FK. |
| `support_tickets` | `id`, `user_id`, `subject`, `message`, `status`, `created_at` | Status: open/in_progress/closed. No pharmacy/assignment model. |
| `favorites` | `user_id`, `product_id`, `created_at` | Global product favorites. |
| `consultations` | `id`, `user_id`, `pharmacist_name`, topic/notes, `scheduled_at`, `status`, `created_at` | Reused as the chat conversation table. |
| `consultation_messages` | `id`, `consultation_id`, `sender` (`user`/`pharmacist`), `body`, `created_at` | Reused as the chat message table. |
| `app_settings` | `key`, `value jsonb`, `updated_at` | Global delivery fee, free-delivery threshold, currency, pharmacy phone/address, support hours. |

### 5.2 Phase 5 chat extensions (columns only)

`consultations` additionally has:

- `pharmacist_id` → `profiles.id`
- `last_message_at`, `last_message_preview`, `last_message_sender`
- `user_unread_count`, `pharmacist_unread_count`
- `user_last_read_at`, `pharmacist_last_read_at`
- `updated_at`

`consultation_messages` additionally has:

- `kind` (`text`/`image`/`audio`/`file`/`system`)
- `media_path`, `media_mime`, `media_name`, `media_size`
- `duration_ms`, `width`, `height`
- `read_by_user_at`, `read_by_pharmacist_at`
- `delivered_at`
- `client_id`

### 5.3 Phase 6 tables

| Table | Purpose |
|---|---|
| `order_status_history` | Immutable status-change log: order, old/new status, changed_by, timestamp. |
| `admin_notifications` | Global persistent notification stream for the admin dashboard. No recipient or pharmacy scope. |

**Total public tables:** 17.

### 5.4 RPCs / database functions

| Function | Security | Current behavior |
|---|---|---|
| `current_profile_id()` | SECURITY DEFINER, `search_path=public`, stable | Returns current user's `profiles.id`. |
| `is_admin()` | SECURITY DEFINER | Returns true if current user's profile role is `admin`. Global. |
| `touch_updated_at()` | Trigger | Updates `updated_at`. |
| `handle_new_user()` | SECURITY DEFINER | Creates profile and welcome notification after auth signup. |
| `protect_profile_role()` | SECURITY DEFINER trigger | Blocks `auth_id` changes; allows role changes only when the caller is already `is_admin()` or service-side. |
| `enforce_single_default_address()` | Trigger | Ensures one default address per user. |
| `enforce_single_default_card()` | Trigger | Ensures one default card per user. |
| `add_to_cart(product_id, quantity)` | SECURITY DEFINER | Validates stock/active, clamps quantity, upserts cart row. No pharmacy check. |
| `set_default_address(id)` | SECURITY DEFINER | Verifies address ownership. |
| `checkout(address_id, payment_method, notes)` | SECURITY DEFINER | Locks product rows, validates stock, computes totals from `app_settings`, inserts order/items, decrements stock, clears cart, inserts notification. |
| `checkout(address_id, payment_method, notes, client_order_id)` | SECURITY DEFINER | Idempotent wrapper using advisory lock and unique `client_order_id`; delegates to the 3-argument function. |
| `set_order_status(order_id, status)` | SECURITY DEFINER | Customer may cancel only `pending`; admin may set any allowed status. Replenishes stock on cancel. Inserts customer notification. No tenant check. |
| `touch_consultation_message_summary()` | SECURITY DEFINER trigger | Updates conversation summary/unread counters; links pharmacist to admin profile. |
| `notify_chat_reply()` | SECURITY DEFINER trigger | Creates customer notification on pharmacist reply. |
| `mark_consultation_read(consultation_id, as_pharmacist)` | SECURITY DEFINER | Customer path verifies conversation ownership; pharmacist path only checks `is_admin()`, then updates any consultation. |
| `log_order_status_change()` | SECURITY DEFINER trigger | Writes `order_status_history`. |
| `admin_notify_*` triggers | SECURITY DEFINER | Create global `admin_notifications` for new order/alerts/messages/tickets/prescriptions. |
| `admin_dashboard_counts()` | SECURITY DEFINER | Global counts for orders/consultations/messages/notifications/tickets/prescriptions; checks `is_admin()`. |
| `mark_admin_notifications_read(ids, kind)` | SECURITY DEFINER | Marks global admin notifications read; checks `is_admin()`. |

`security definer` functions generally set `search_path = public`; this is good and should be preserved. Authorization is still single-tenant.

### 5.5 RLS inventory

RLS is enabled on all 17 tables. Current policy intent:

| Table | Read | Write |
|---|---|---|
| `profiles` | own profile or any admin | own profile, or any admin |
| `products` | **everyone (`using (true)`)** | admin all |
| `addresses`, `cart_items`, `reminders`, `cards`, `favorites` | owner | owner |
| `orders` | owner or admin | admin update; admin delete only when cancelled |
| `order_items` | owner of parent order or admin | admin delete |
| `notifications` | owner or admin | owner or admin |
| `prescriptions` | owner or admin | owner or admin |
| `support_tickets` | owner or admin | owner or admin |
| `consultations` | owner or admin | owner or admin |
| `consultation_messages` | conversation owner or admin | customer for own conversation; admin may insert as pharmacist anywhere |
| `app_settings` | everyone | admin |
| `order_status_history` | admin | no client write |
| `admin_notifications` | admin | admin |

Storage policies:

| Bucket | Public | Read | Write |
|---|---|---|---|
| `prescriptions` | no | folder `[1] = current profile id` or `is_admin()` | uploader folder = profile id |
| `chat-media` | no | path folder `[1] = current profile id` or `is_admin()` | same |
| `product-images` | yes | everyone | `is_admin()` |

Realtime publication includes `orders`, `order_items`, `products`, `notifications`, `prescriptions`, `support_tickets`, `consultations`, `consultation_messages` and (Phase 6) `admin_notifications`.

---

## 6. Flutter application audit

### 6.1 Entry point, routing, configuration

- `lib/main.dart` initializes Supabase only when both URL and publishable key are configured.
- `SUPABASE_URL` falls back to the hosted project URL.
- `SUPABASE_ANON_KEY` has no default and must be supplied at build time.
- The app is always Arabic/RTL; English is listed as a supported locale but the UI strings are Arabic-only.
- `home: MainShell`, with named routes for login, register, cart, profile, addresses, product/search/categories, orders, notifications, chat, prescriptions, support, and legacy admin screens.
- Root branding is `AlOlaPharmacyApp` and title `العلا فارما`.

### 6.2 State and data access

- `AppState` (`ChangeNotifier`) owns user, products, cart, addresses, orders, reminders, notifications, favorites and settings.
- `SupabaseRepository` centralizes data access.
- `_reloadUserData()` loads customer data in parallel.
- `_subscribeLive()` creates one Realtime channel for orders/notifications filtered by `user_id`, and unfiltered `products`; refreshes are debounced.
- `dispose()` unsubscribes the channel.
- Errors are mapped to Arabic messages, including `ORDER_ALREADY_CONFIRMED`, `ORDER_ALREADY_CANCELLED`, `OUT_OF_STOCK`, `FORBIDDEN`, etc.
- Checkout idempotency token is persisted in `SharedPreferences`, keyed by user and cart fingerprint.
- Chat text messages use a stable client-generated `client_id`; the repository treats unique violation `23505` as success when a client ID is present.

### 6.3 Implemented customer features

- Email/password registration and login.
- Session restore.
- Profile and password change for the logged-in user.
- Product listing and search (`name`/`description` ILIKE).
- Categories from a static list (`AppCategories`), not a database table.
- Product detail, favorites.
- Cart with stock clamping and optimistic quantity updates.
- Address management with single-default behavior.
- Cash-on-delivery checkout with server-side recalculation.
- Order list, current/past split, order detail, tracking display.
- Customer cancellation only while status is `pending` (server rule; UI also communicates the lock).
- In-app notifications and mark-read.
- Prescription upload (private Storage path `<profile_id>/<timestamp>_<file>`).
- Support tickets.
- Consultations/chat:
  - Text, image and audio messages.
  - Audio recording with WAV mono 44.1 kHz and `AndroidAudioSource.mic` through a local patched `record_android`.
  - Playback with signed URLs (3600 seconds).
  - Cursor-style “load older” using `created_at < before`, limit 200, reversed to chronological order.
  - Realtime message/conversation updates.
  - Read receipts via `mark_consultation_read`.
  - Client ID idempotency.
- Legacy Flutter admin screens: dashboard, orders, inventory/stock, consultations, reports, shifts. These are guarded by `state.isAdmin` and use the same global repository; they are not a separate tenant workspace.

### 6.4 Partial or legacy Flutter areas

| Area | Status | Notes |
|---|---|---|
| OTP verification screen | Legacy/unrouted | Contains the visible text `الرمز التجريبي: 1234`; not referenced by `main.dart` routes. Must not be presented as production authentication. |
| Local SQLite helper | Legacy/unused | `lib/data/database_helper.dart` seeds `demo@alola.com` and demo data. No references from `lib/` were found. Should be removed or quarantined after confirmation; do not expose as demo login. |
| Forgot password | Manual support dialog | Login screen tells the customer to contact the pharmacy; there is no Supabase password-reset email flow. |
| Reset password screen | Change password only | It edits the currently logged-in user's password; it is not a token-based reset flow. |
| AR demo screens (`ar_01`…`ar_03`) | Demo/design | Include demo labels and a TODO; not part of the customer journey. |
| Flutter admin | Single-tenant | Reads global data; will need tenant context or retirement from the primary management path. |
| Payments | Cash only | Cards table exists, but `placeOrder` hard-codes `cash`. No payment gateway integration. |
| Push notifications | Not implemented | Only in-app rows and Realtime updates exist. |

### 6.5 Flutter defects and risks observed statically

- `getProducts()` loads the full active catalog without pagination; a marketplace catalog will become unbounded.
- Product search only searches `name` and `description`; no generic name, active ingredient, manufacturer or pharmacy filters.
- `AppUser.role` is the only authorization signal in the client. Client-side `isAdmin` is not a security boundary.
- Legacy admin screens call global `fetchAllOrders()` / product queries; after tenancy this would be unsafe unless RLS scopes them to an active pharmacy.
- Realtime product subscription is global; one product change triggers a full catalog reload for every customer.
- Chat media upload derives the storage owner from the conversation's `user_id`; there is no pharmacy dimension.
- `sendChatMedia()` generates a timestamp-based `client_id` rather than a retry-stable token; retries could duplicate media messages after a lost response.
- `getPrescriptions({all})` ignores its `all` flag and always reads the RLS-visible set.
- `resetPassword()` in `AppState` ignores the identifier and changes the current user's password; keep it internal, not as a public reset flow.
- Legacy `DatabaseHelper` SQLite code is dead weight and a potential source of fake demo data if accidentally wired in.
- No tests exist for state transitions, idempotency, chat paging or tenant isolation.

---

## 7. React admin application audit

### 7.1 Routes

`admin-web/src/App.tsx` currently defines one protected area:

```
/login
/ (dashboard)
/orders
/products
/consultations
/prescriptions
/support
/customers
/reports
/settings
/404
```

There is no `/platform` area, no pharmacy selector, no pharmacy onboarding, no employee management, no city/category management and no audit-log page.

### 7.2 Authorization

- `AuthProvider` loads `profiles` by `auth_id`.
- `ProtectedRoute` requires a session, a profile, and `profile.role === 'admin'`.
- Login page also checks `profile.role === 'admin'`.
- All API calls use the publishable key and rely on RLS.
- The admin profile's role is displayed as “مدير النظام”; this conflates pharmacy administrator and platform administrator.
- There is no server-side active-pharmacy context. RLS is the only data boundary; today that boundary is global for admins.

### 7.3 Implemented admin features

- Dashboard: recent orders, today's orders/revenue, 7-day sales series, low-stock products, pending orders/consultations/tickets.
- Orders: list, detail modal, status update via `set_order_status`, delete cancelled order.
- Products: list, create, update, activate/deactivate, image upload to public `product-images`, stock edit, soft-delete when referenced by orders.
- Consultations: list, filters, chat modal with text/image/audio, signed URL playback, read markers, status updates.
- Prescriptions: list, signed image URL, status update, customer notification.
- Support: list, status update, reply notification.
- Customers: list, details, orders, addresses, spend stats.
- Reports: date-range orders, CSV export.
- Settings: `app_settings` delivery fee/threshold, currency, pharmacy phone/address, support hours.
- Admin Realtime: one channel, counts RPC, persistent admin notifications, chime/mute, notification center.

### 7.4 React defects and risks observed statically

- `fetchProducts`, `fetchOrders`, `fetchConsultations`, `fetchPrescriptions`, `fetchSupportTickets`, `fetchCustomers`, `fetchReportOrders` and `fetchDashboard` have **no pharmacy filter**. RLS currently returns all rows to an admin.
- Direct product writes (`create/update/delete`) do not supply `pharmacy_id` because the column does not exist.
- Product image upload path is not tenant-prefixed.
- `fetchCustomers()` reads every `profiles.role = 'customer'` row and every order; in a marketplace this is a cross-tenant customer leak.
- `notifyCustomer()` directly inserts into `notifications` for any `user_id`; after tenancy this must be scoped and authorized.
- `updatePrescriptionStatus` updates the row by ID and then inserts a notification; no tenant check in the client and no transactional RPC.
- `deleteOrder` deletes by ID; RLS is the only guard.
- `useAdminRealtime` subscribes to global tables without a pharmacy filter.
- `MUTE_KEY = 'alola-admin-notifications-muted'` and other storage keys are still AlOla-branded.
- No error boundary, no React tests, no ESLint configuration, no bundle/route-level code splitting.
- The deployed GitHub Pages build is a static SPA; it is not a security boundary.

---

## 8. Feature status matrix

Legend: **I** implemented, **P** partial, **U** unverified in this environment, **N** not present.

| Feature | Flutter | React | DB/RLS | Status |
|---|---|---|---|---|
| Customer email/password auth | I | n/a | I | Working in source; runtime unverified here |
| Pharmacy admin auth | I (legacy) | I | I | Single-tenant role only |
| Platform admin auth | N | N | N | Missing |
| Username login for pharmacy owners | N | N | N | Missing |
| Pharmacy directory / discovery | N | N | N | Missing |
| Multi-pharmacy product search | N | N | N | Missing |
| Price comparison | N | N | N | Missing |
| Per-pharmacy cart | N | n/a | N | Missing; cart has no pharmacy |
| Checkout + stock decrement | I | n/a | I | Single-tenant; concurrency/phase4 application unverified |
| Checkout idempotency | I | n/a | I (phase4) | Source present; Supabase application unverified |
| Order history | I | I | I | Single-tenant |
| Customer cancel before confirmation | I | n/a | I (phase6) | Source present; DB application unverified |
| Order status management | P (legacy) | I | I | No validated state machine |
| Chat text | I | I | I | Single-tenant |
| Chat image | I | I | I | Single-tenant storage |
| Chat voice record/playback | I | I | I | Device playback unverified |
| Chat pagination | I | P | I | Cursor by `created_at` |
| Chat idempotency | I (text) | P | I | Unique index source present; application unverified |
| Read receipts | I | I | I | Single-tenant |
| Customer notifications | I | I | I | No push |
| Admin notifications | I (legacy) | I | I | Global |
| Prescriptions | I | I | I | Single-tenant storage |
| Support tickets | I | I | I | Single-tenant |
| Employees/permissions | N | N | N | Missing |
| Inventory history | N | N | N | Missing |
| Audit logs | N | N | P (`order_status_history` only) | Partial |
| Pharmacy settings | P (global) | P (global) | P (`app_settings`) | Single-tenant |
| Platform settings | N | N | N | Missing |
| Subscriptions | N | N | N | Missing |
| Realtime | I | I | I | Global tables/filters |
| Storage isolation | P | P | P | Folder/admin based, not tenant based |
| Tests | N | N | N | No automated suite |

---

## 9. Security findings

Severity reflects the risk **after** the platform becomes multi-tenant if the current design is retained. Today some findings are lower impact because only one pharmacy exists.

### Critical

1. **No tenant identifier on tenant-owned records.**
   - `products`, `orders`, `order_items`, `consultations`, `consultation_messages`, `prescriptions`, `notifications`, `support_tickets` have no `pharmacy_id`.
   - Any future second pharmacy would share the same catalog/order/chat namespace.

2. **Platform administrator is conflated with pharmacy administrator.**
   - `profiles.role = 'admin'` is the only privileged role.
   - `is_admin()` is a global boolean.
   - The React login and ProtectedRoute accept any admin profile as a platform administrator.
   - `protect_profile_role()` allows an existing admin to change another profile's role; `profiles_update` also permits it.

3. **Admin policies are global.**
   - `products_admin_write`, `orders_admin_update`, `notifications_admin_all`, `prescriptions_own` (admin branch), `support_own` (admin branch), `consultations_own` (admin branch), `consultation_messages_*` (admin branch), `order_status_history_admin_read`, `admin_notifications_admin_all` all authorize the single admin role across all rows.

### High

4. **Storage isolation is admin-based, not tenant-based.**
   - Any `is_admin()` user can read/write every `chat-media` object and read every `prescriptions` object.
   - Paths are `<profile_id>/...`, not `<pharmacy_id>/...`.
   - A tenant employee with a pharmacy management role must not automatically read every pharmacy's media.

5. **Chat authorization is too broad.**
   - `consultation_messages_insert` lets any admin insert `sender='pharmacist'` into any conversation.
   - `mark_consultation_read(..., true)` lets any admin update any conversation's pharmacist read state.
   - `touch_consultation_message_summary()` links to any admin profile.

6. **Order updates bypass a state machine.**
   - `orders_admin_update` permits direct updates by any admin.
   - `set_order_status` accepts any of the six statuses for an admin, including invalid backwards transitions, and does not record a reason.
   - Customer cancellation is protected only in the Phase 6 version; if that file is not applied, the older RPC allows cancellation after `confirmed`.

7. **Customer data is globally readable by admins.**
   - `fetchCustomers()` reads all customer profiles and all orders.
   - `profiles_select` grants admins access to every profile.

### Medium

8. **Inactive products are publicly readable.**
   - `products_public_read` is `using (true)`. The Flutter client filters `active = true`, but a direct PostgREST request can read inactive rows. Public discovery should be restricted to active products of approved pharmacies.

9. **No validated tenant/owner on order mutations.**
   - `set_order_status` selects only `user_id` and `status`; after adding `pharmacy_id` it must verify membership, not only order ownership.

10. **No audit trail for administrative actions.**
    - Only order status changes are logged. Pharmacy approval, suspension, membership changes, product deletion, settings changes and role changes are not audited.

11. **No account-status model.**
    - `profiles` has no active/suspended/disabled state. A suspended pharmacy employee could retain access through Supabase Auth.

12. **No rate limiting or generic username/login resolution.**
    - Email login is handled by Supabase Auth, but there is no safe username-to-auth-identity design and no custom login Edge Function.

13. **Public product image bucket.**
    - Public read is acceptable for catalog images, but writes are still admin-global and paths are not tenant-prefixed.

14. **No explicit test suite.**
    - RLS, privilege escalation, Storage isolation and concurrency are not tested in CI.

### Low / operational

15. **Publishable key is hardcoded as a fallback in `admin-web/src/lib/supabase.ts`.**
    - Publishable keys are intended for client use, but deployment configuration should preferably come from build-time environment variables. Never add a service-role key.

16. **GitHub Pages deployment is a public static SPA.**
    - It must rely entirely on Supabase Auth/RLS.

17. **Local `record_android` package is a dependency override.**
    - It is intentional for Flutter 3.19/D8 compatibility, but it must remain reproducible and reviewed.

18. **No local Flutter toolchain in this environment.**
    - Flutter analysis/build evidence must come from GitHub Actions or an authorized machine.

---

## 10. Known bugs and maintenance items

| Item | Evidence | Impact |
|---|---|---|
| Phase 4/6 SQL application unconfirmed | Repository contains scripts; no DB access | Idempotency/cancel lock/admin notifications may be absent in production |
| `resetPassword` is not an email reset flow | `AppState.resetPassword` calls `changePassword` | “Forgot password” users are directed to manual support |
| `otp_verification_screen.dart` contains demo code 1234 | `lib/screens/otp_verification_screen.dart` | Must not be reachable as real auth |
| Legacy demo SQLite data | `lib/data/database_helper.dart` | Dead code risk / fake demo users |
| Product search loads whole catalog | `SupabaseRepository.getProducts` | Memory/latency issues at marketplace scale |
| Realtime product subscription is global | `AppState._subscribeLive` | Every customer reloads catalog on any product change |
| `sendChatMedia` timestamp client ID | `SupabaseRepository.sendChatMedia` | Retry may duplicate media messages |
| `getPrescriptions({all})` ignores `all` | `SupabaseRepository.getPrescriptions` | API contract is misleading |
| Admin web has no tenant filter | `admin-web/src/lib/api.ts` | Cross-tenant leak once >1 pharmacy exists |
| Admin web reads all customers | `fetchCustomers` | Privacy violation in a marketplace |
| No employee/inventory/audit UI | admin-web routes | Required features missing |
| No localization toggle | Flutter theme and strings | English locale listed but UI is Arabic-only |
| Legacy Flutter admin | `lib/screens/admin_*` | Duplicate management surface with no tenant context |
| No tests | repository | No regression/security evidence |

---

## 11. Module dependency map

```
main.dart
  └─ AppState
       ├─ SupabaseRepository ── Supabase Auth/PostgREST/Storage/Realtime
       ├─ models (AppUser, Product, Order, CartItem, …)
       ├─ SharedPreferences (checkout token, recent searches)
       └─ legacy DatabaseHelper (unused)

screens/* ── AppState / models / widgets / theme
pharmacist_chat_screen ── AppState chat APIs + record/audioplayers + signed URLs

admin-web/src/App.tsx
  └─ AuthProvider ── supabase.auth + fetchProfile
       └─ ProtectedRoute ── profile.role === 'admin'
            └─ AppLayout ── pages
                 └─ lib/api.ts ── Supabase tables/RPCs/Storage
                 └─ useAdminRealtime ── Realtime + admin counters/notifications
```

### Coupling risks

- `AppState` is a large application service; customer, chat and legacy admin concerns are mixed.
- The React API layer assumes global data and is used directly by pages; adding tenant context will touch almost every function.
- SQL policies and RPCs are duplicated across `schema.sql` and later phase files. The effective production state is the last applied version, which is not tracked in the repository.
- `order_items` snapshots duplicate product name/price but not pharmacy; after tenancy the historical tenant must be explicit.
- The app's `isAdmin` boolean is used by both legacy Flutter admin and chat pharmacist behavior; changing its meaning can accidentally grant or deny chat roles.

---

## 12. Potential breaking changes during transformation

1. **Changing `is_admin()` semantics.**
   - If it becomes platform-admin-only, existing pharmacy admins lose access until membership-aware UI/RPCs are deployed.
   - If it remains any-admin, tenant isolation fails.
   - Mitigation: introduce new functions and replace all policies/RPCs in one reviewed security migration; do not `create or replace is_admin()` in isolation.

2. **Adding `pharmacy_id NOT NULL` too early.**
   - Existing rows have no tenant. Backfill first, validate counts, then enforce.

3. **Overloaded `checkout` functions.**
   - PostgreSQL/PostgREST disambiguation between 3- and 4-argument versions must be preserved. A new 5-argument signature can create ambiguous calls.

4. **Storage path changes.**
   - Existing objects are at `<profile_id>/...`; new tenant paths will be `<pharmacy_id>/...`. A naive policy change makes historical media unreadable. Policies must continue to authorize legacy paths via database relationships during migration.

5. **React route split.**
   - Existing `/` pharmacy dashboard must remain reachable for pharmacy owners; `/platform` must be a distinct guard and layout, not a hidden menu.

6. **Realtime filters.**
   - Existing customer filters by `user_id` remain valid. Admin subscriptions must add `pharmacy_id` filters or be replaced with RLS-authorized private channels.

7. **Profiles visibility.**
   - Pharmacy staff need limited customer profile access for orders/chats. A broad new `profiles` read policy would leak customers across tenants. Use relationship-based policies (customer has an order/conversation/prescription with the staff member's pharmacy).

8. **Product public read.**
   - Restricting to active products of approved pharmacies may hide seeded products until the original pharmacy is approved/backfilled.

9. **Legacy Flutter admin.**
   - It may break once tenant-scoped RLS is enabled if it still calls global queries. It should either be adapted to an active pharmacy context or clearly marked as a legacy surface with limited availability.

---

## 13. Recommended migration strategy

### Guiding rules

- Additive and version-controlled.
- Preserve existing IDs, historical records and Storage objects.
- Create the first tenant before backfilling.
- Keep old columns during the transition; do not drop/rename in the first migration.
- Separate schema changes from policy/RPC hardening and from data backfill.
- Test against a representative copy, not production, before applying.
- Never use `service_role` in Flutter or React.
- Never disable RLS to make a feature work.

### Migration sequence

1. **Foundation (schema, additive)**
   - Create `pharmacies`, `pharmacy_members`, `platform_admins`, `pharmacy_settings`, `inventory`, `audit_logs`, `platform_settings`, `subscriptions`, `categories`, `cities`, `districts`, `pharmacy_documents` (as needed).
   - Add nullable `pharmacy_id` columns to tenant-owned tables.
   - Add `profiles.account_status`, nullable `profiles.username` unique.
   - Add product metadata columns (`generic_name`, `active_ingredient`, `strength`, `dosage_form`, `manufacturer`, `category_id`).
   - Add indexes and constraints that do not require a backfilled value yet.

2. **Original tenant creation and backfill**
   - Insert the original pharmacy (`slug = 'alola-pharmacy'`, display name preserving AlOla identity, status `approved`).
   - Backfill every existing tenant-owned row to that pharmacy.
   - Map existing `profiles.role = 'admin'` profiles to `pharmacy_members` (one owner, additional admins as managers) with explicit permissions.
   - Backfill order items from parent orders; conversations from `consultations`; messages from conversations; cart rows from product ownership.
   - Validate row counts and foreign keys; list any nulls before enforcing constraints.
   - Do not grant `platform_admins` automatically to existing pharmacy admins.

3. **Security foundation**
   - Add helpers: `is_platform_admin()`, `is_pharmacy_member(pharmacy_id)`, `has_pharmacy_permission(pharmacy_id, permission)`, `is_approved_pharmacy(pharmacy_id)`, `current_pharmacy_ids()`.
   - Replace every `is_admin()`-based policy with customer-ownership, membership, or platform-admin policies.
   - Add tenant-aware Storage policies using both path prefixes and database relationship checks for legacy objects.
   - Restrict inactive products; require approved pharmacy.
   - Add Realtime authorization (private channels/RLS) and tenant filters.
   - Add `search_path` and `EXECUTE` hardening to all SECURITY DEFINER functions.

4. **RPC migration**
   - Tenant-aware `add_to_cart`, `checkout` (one pharmacy per cart), `set_order_status` state machine, `mark_consultation_read`, `admin_dashboard_counts(pharmacy_id)`, `mark_admin_notifications_read`, prescription/support updates.
   - Add audit logging inside privileged RPCs.
   - Add platform provisioning/approval/suspension RPCs restricted to platform admins; auth-user creation remains a server-side Edge Function operation.
   - Keep old function signatures temporarily where clients need a bridge; delegate safely.

5. **Application migration**
   - Flutter: tenant-aware models/repository, pharmacy discovery, product search/comparison, pharmacy selection/cart enforcement, tenant-aware chat/prescriptions, rebrand.
   - React: `AuthProvider` loads memberships and platform role; active pharmacy selector; all API queries filter by pharmacy; separate `/platform` routes/layout; employee management; inventory; audit; onboarding.
   - Do not rely on the client filter as security; RLS remains authoritative.

6. **Enforce constraints**
   - After validation, set `pharmacy_id` NOT NULL on required tables and add composite FKs/checks.
   - Add unique constraints and partial indexes.
   - Add `updated_at` triggers where missing.

7. **Verification**
   - Seed automated test tenants A/B, owners, employees, customers and a platform admin.
   - Execute cross-tenant reads/writes, Storage, Realtime, role escalation and concurrency tests.
   - Run Flutter analysis/build, React typecheck/build, SQL/RLS tests.
   - Record evidence; do not mark unexecuted tests as passed.

8. **Production rollout**
   - Apply migrations in a transaction where possible, with a backup and rollback/recovery plan.
   - Deploy compatible clients after the DB security migration; keep old clients backward-compatible for a defined window.
   - Monitor errors and audit logs.

### Rollback / recovery

- Keep a database backup/snapshot before every migration.
- Keep additive columns nullable until validation; a failed policy migration can be rolled back by restoring the previous policy definitions (version-controlled in a rollback SQL file).
- Never rely on `DROP TABLE`/`DROP COLUMN` for rollback in production.
- Keep Storage objects in place; rollback policies rather than deleting media.

---

## 14. Files that must be modified

### New database files (recommended)

- `supabase/phase7_pharmeasy_foundation.sql` — schema, tenant/membership/platform tables, nullable tenant columns, indexes, original tenant/backfill hooks.
- `supabase/phase8_pharmeasy_security.sql` — helpers, RLS replacement, Storage policies, Realtime authorization.
- `supabase/phase9_pharmeasy_rpcs.sql` — tenant-aware checkout/orders/chat/admin RPCs and audit logging.
- `supabase/phase10_pharmeasy_validation.sql` — row-count/null/foreign-key validation and optional NOT NULL enforcement.
- `supabase/tests/…` — RLS/tenant isolation SQL tests (or a documented test harness).
- Rollback scripts for policy/security changes.

> The exact filenames should be finalized in Phase 2. Do not edit the historical phase files in place; add new migrations so the production history remains reproducible.

### Flutter

- `lib/models/models.dart` — tenant fields, memberships, pharmacy, platform role, product metadata.
- `lib/data/supabase_repository.dart` — tenant-aware queries, pagination, pharmacy context, secure RPC calls.
- `lib/state/app_state.dart` — memberships/active pharmacy, customer marketplace state, error mapping.
- `lib/main.dart` — Pharmeasy branding, routes, locale handling.
- `lib/core/supabase_config.dart` — build configuration notes (no secrets).
- New screens: pharmacy discovery/detail, product comparison, pharmacy-specific cart/checkout, prescription pharmacy selection.
- `lib/screens/home_screen.dart`, `search_results_screen.dart`, `product_detail_screen.dart`, `checkout_screen.dart`, `chat_inbox_screen.dart`, `pharmacist_chat_screen.dart`, `upload_prescription_screen.dart` — tenant-aware flows.
- `lib/screens/admin_*` — either adapt to active pharmacy context or mark as legacy/deprecated.
- `lib/core/app_theme.dart`, `lib/widgets/*`, assets — Pharmeasy identity and premium palette.
- `pubspec.yaml` — name/description/version only if required; do not upgrade dependencies without compatibility checks.

### React

- `admin-web/src/auth/AuthProvider.tsx` — session, profile, memberships, platform admin, active pharmacy.
- `admin-web/src/auth/ProtectedRoute.tsx` — split pharmacy vs platform guards.
- `admin-web/src/lib/api.ts` — every tenant-owned query/write filtered by active pharmacy; new platform APIs.
- `admin-web/src/lib/types.ts` — pharmacy, membership, platform admin, inventory, audit types.
- `admin-web/src/App.tsx` — `/platform` route tree with a separate layout/guard.
- `admin-web/src/components/AppLayout.tsx`, `Brand.tsx` — Pharmeasy brand, pharmacy switcher, platform nav.
- New pages: platform dashboard, pharmacies/onboarding, pharmacy details/approval, users, categories, cities, audit logs, platform settings; pharmacy employees, inventory/history, pharmacy settings.
- Existing pages — add pharmacy scope, loading/error/empty states, remove global assumptions.
- `admin-web/src/hooks/useAdminRealtime.ts` — tenant filters/private channel authorization.
- `admin-web/src/styles/*` — new palette and responsive premium healthcare UI.
- `admin-web/package.json` — test/lint scripts only if dependencies are compatible.

### CI / docs

- `.github/workflows/*` — add Flutter test, React typecheck/build, SQL/RLS test job where credentials are available.
- `docs/pharmeasy/PHASE_01_TARGET_ARCHITECTURE.md` … `PHARMEASY_FINAL_ENGINEERING_REPORT.md`.
- README / deployment instructions for migrations, environment variables and manual steps.

---

## 15. Risks and mitigations

| Risk | Likelihood | Impact | Mitigation |
|---|---|---|---|
| Cross-tenant data leak after adding second pharmacy | High if UI only | Critical | Replace all RLS/RPC/Storage policies before onboarding pharmacy B |
| Existing admin loses access during migration | Medium | High | Backfill memberships, deploy compatible UI, keep a transition window |
| Historical media becomes unreadable | Medium | High | Relationship-based Storage policies + legacy path support |
| Duplicate orders/stock corruption | Medium | High | Preserve Phase 4 idempotency; add deterministic row locks and tenant checks |
| Chat messages/duplicates after retry | Medium | Medium | Stable client IDs for all media; unique partial indexes |
| Phase 6 not applied in production | Unknown | High | Verify with SQL checks before relying on cancellation lock |
| Public bucket abuse | Low | Medium | Keep product bucket public; restrict writes and file types/size; monitor |
| Role escalation via direct profile update | High if unchanged | Critical | Remove client role-update path; platform-admin provisioning only via trusted server |
| Inactive product leakage | Medium | Medium | Public policy requires active and approved pharmacy |
| Admin Realtime cross-tenant events | High if unchanged | High | Tenant filters + RLS-backed private channels |
| No test evidence | High | High | Build automated RLS/concurrency/functional tests before release |
| Flutter build/toolchain divergence | Medium | Medium | Use existing CI and pinned dependencies; no opportunistic upgrades |

---

## 16. Evidence and limitations

### Verified by static inspection

- Repository structure, file inventory, routes, models, repository methods and SQL definitions listed above.
- Branding occurrence counts: 28 AlOla references in Flutter `lib/`, `pubspec.yaml`, Android; 19 in the React source/config inspected.
- Presence of 17 public tables, 3 Storage buckets, the RPC set and RLS policies described above.
- CI workflows for APK, analysis report and admin-web deployment.
- Absence of a test suite, Edge Functions, Supabase CLI config and generated types.

### Not verified in this environment

- Whether `schema.sql` and phases 2–6 have been applied to the hosted Supabase project.
- Actual RLS behavior against the hosted database.
- Actual Storage object paths and policy behavior.
- Actual Realtime authorization behavior.
- Flutter analysis/build in this session.
- React `npm ci`/build in this session.
- Real-device voice recording/playback.
- Concurrency behavior under real transactions.
- GitHub Actions results for the current commit.

### Required external access for full QA

- Authorized Supabase project access or a disposable test project.
- Test users for Pharmacy A, Pharmacy B, employees, customers and platform admin.
- A way to run SQL migrations/tests (Supabase CLI, SQL Editor, or CI secrets).
- Flutter SDK/Android toolchain or GitHub Actions.
- Node/npm for React build.

---

## 17. Phase 0 conclusion

The existing application is a coherent single-tenant pharmacy product with meaningful, real backend functionality. It must not be rebuilt from scratch.

The transformation should proceed by:

1. Freezing this audit as the baseline.
2. Producing the target architecture and domain/security model.
3. Adding the tenant/membership/platform schema additively.
4. Backfilling the original AlOla tenant without changing historical IDs/ownership.
5. Replacing global admin assumptions with membership/platform authorization in one reviewed security migration.
6. Adapting Flutter and React only after the database boundary is ready.
7. Executing real tenant-isolation, role-escalation, Storage, Realtime, concurrency and build tests, and documenting exactly what was and was not verified.

**No database or architectural modification has been performed by this audit.**
