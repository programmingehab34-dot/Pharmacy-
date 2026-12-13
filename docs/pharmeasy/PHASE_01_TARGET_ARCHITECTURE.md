# PHASE 01 — TARGET ARCHITECTURE

**Project:** Pharmeasy (evolved from AlOla Pharmacy)  
**Document date:** 2026-12-13  
**Baseline:** `docs/pharmeasy/PHASE_00_REPOSITORY_AUDIT.md`, audited commit `89fd03f`  
**Status:** Design baseline. No production schema has been changed by this document.

---

## 1. Architecture goals

Pharmeasy is a multi-tenant pharmacy marketplace with three distinct product surfaces:

1. **Customer marketplace** — Flutter application.
   - Discover approved pharmacies.
   - Search/browse products across the marketplace.
   - Compare pharmacy offers.
   - Buy from one pharmacy per order.
   - Upload prescriptions, chat with a pharmacy, track orders.
2. **Pharmacy workspace** — React application under the pharmacy context.
   - Isolated to the active pharmacy.
   - Products, inventory, orders, prescriptions, chat, reports, employees, settings.
   - Owners, managers, pharmacists and staff with explicit permissions.
3. **Platform administration** — separate React route tree/context under `/platform`.
   - Pharmacy onboarding, review, approval, rejection, suspension, archive.
   - Platform users, categories, cities, settings, audit, subscriptions.
   - Never conflated with a pharmacy owner/manager.

Non-negotiable rules:

- Shared PostgreSQL database and shared schema, with explicit tenant keys.
- The server derives tenant identity from authenticated membership, never from a client-supplied `pharmacy_id` trusted as authority.
- PostgreSQL RLS is the final authority for table access.
- Storage and Realtime are tenant-isolated, not only filtered in UI.
- Platform administration is a separate privilege domain from pharmacy administration.
- No `service_role` credentials in Flutter or React.
- Existing IDs, historical records and working behavior are preserved unless a documented migration replaces them.
- All schema/security changes are additive and version-controlled.

---

## 2. System context

```text
┌─────────────────────────────┐
│ Flutter customer app        │
│ - marketplace               │
│ - cart / checkout           │
│ - orders / chat / Rx        │
└──────────────┬──────────────┘
               │ publishable key + user JWT
┌──────────────▼──────────────┐
│ Supabase                    │
│  Auth                       │
│  PostgREST + RPCs           │
│  Storage                    │
│  Realtime                   │
│  Edge Functions             │
│   - pharmacy-login          │
│   - provision-pharmacy      │
│   - reset-access            │
└──────────────▲──────────────┘
               │ publishable key + user JWT
┌──────────────┴──────────────┐        ┌──────────────────────────────┐
│ React pharmacy workspace    │        │ React platform administration│
│ - active pharmacy context   │        │ - /platform/*                │
│ - membership permissions    │        │ - platform_admins only       │
└─────────────────────────────┘        └──────────────────────────────┘
```

### Why keep Supabase

The existing product already uses Supabase Auth, PostgREST, Storage, Realtime and SQL RPCs. Replacing the backend would add risk without improving the required tenancy boundary. The correct move is to make the existing backend explicitly tenant-aware and auditable.

### Why add Edge Functions

Edge Functions are needed only for operations that cannot be safely performed by a browser/mobile client:

- Username-based pharmacy login without exposing the account email.
- Auth-user creation during pharmacy/owner provisioning.
- Privileged invitation/recovery workflows.
- Optional platform support actions that require service-role capabilities.

They are server-side, hold `service_role` only in the function environment, validate the caller, rate-limit, and write audit records. They never return secrets.

---

## 3. Domain model

### 3.1 Core entities

```text
auth.users
   │ 1:1
   ▼
profiles ────────────────< pharmacy_members >──────────── pharmacies
   │                                                     │
   │                                                     ├──< pharmacy_settings
   │                                                     ├──< pharmacy_documents
   │                                                     ├──< pharmacy_invitations
   │                                                     ├──< subscriptions
   │                                                     ├──< products >── categories
   │                                                     │       │
   │                                                     │       └──< inventory
   │                                                     │       └──< inventory_movements
   │                                                     ├──< orders >── order_items
   │                                                     │       └──< order_status_history
   │                                                     ├──< consultations >── consultation_messages
   │                                                     ├──< prescriptions
   │                                                     ├──< support_tickets
   │                                                     └──< notifications / admin_notifications
   │
   └──< platform_admins (separate privilege domain)
   └──< addresses / cards / reminders / favorites / cart_items
```

### 3.2 Entity responsibilities

| Entity | Ownership | Notes |
|---|---|---|
| `profiles` | Platform account | One per Supabase Auth user. Never stores a password or role authority beyond legacy compatibility. |
| `pharmacies` | Platform | Tenant root. Holds lifecycle status and public profile. |
| `pharmacy_members` | Pharmacy + platform | Explicit membership. A profile can belong to multiple pharmacies. |
| `platform_admins` | Platform | Separate privilege table. No automatic relationship to `pharmacy_members`. |
| `pharmacy_settings` | Pharmacy | Delivery, hours, order acceptance, support contact. |
| `products` | Pharmacy | Catalog item owned by exactly one pharmacy. |
| `inventory` | Pharmacy | Canonical stock per product. Mirrors legacy `products.stock` during transition. |
| `inventory_movements` | Pharmacy | Append-only stock ledger. |
| `orders` | Customer + pharmacy | Customer places; pharmacy fulfills. Both dimensions are explicit. |
| `order_items` | Order/pharmacy | Snapshot of product name/price plus tenant key. |
| `order_status_history` | Order/pharmacy | Immutable transition history. |
| `consultations` | Customer + pharmacy | Conversation header; replaces the single-tenant interpretation of the old table. |
| `consultation_messages` | Conversation/pharmacy | Text/image/audio/file messages with sender identity and idempotency key. |
| `prescriptions` | Customer + pharmacy | Private medical document. Can be unassigned only for a limited intake flow; existing rows backfill to AlOla. |
| `notifications` | Recipient profile | Customer or staff notification. Optional tenant scope. |
| `admin_notifications` | Pharmacy or platform | Operational alert stream. Scope is explicit. |
| `support_tickets` | Customer + optional pharmacy/platform | Platform can route a complaint to a pharmacy. |
| `audit_logs` | Platform/pharmacy | Who did what, when, to which tenant/entity. |
| `categories`, `cities`, `districts` | Platform | Reference data. |
| `subscriptions` | Pharmacy | Future billing entitlement; schema prepared now, no payment provider assumed. |

### 3.3 Primary keys and identifiers

- Keep existing `bigint generated by default as identity` primary keys for existing tables.
- New tables use `bigint generated by default as identity` unless a natural key is safer.
- Public pharmacy URLs use `slug` (`citext` or lower unique index), not sequential IDs.
- Tenant keys are `bigint` foreign keys for consistency with existing `profiles.id` and table IDs.
- Auth identity remains `auth.users.id` (`uuid`), mirrored by `profiles.auth_id`.
- Client retry keys (`client_order_id`, message `client_id`) remain client-generated but are unique within the correct scope.
- Do not expose internal emails in any marketplace payload.

---

## 4. Tenancy model

### 4.1 Shared database, shared schema

All tenants share one PostgreSQL schema. Isolation is enforced by:

1. `pharmacy_id` on every tenant-owned row.
2. Membership lookup functions based on `auth.uid()`.
3. RLS policies using those functions.
4. Tenant-aware RPCs that derive `pharmacy_id` from the row/conversation/cart, not from caller input.
5. Storage policies that validate the database relationship for the object path.
6. Realtime filters and, where needed, private channel authorization.

### 4.2 Server-side tenant derivation rules

| Operation | Tenant source |
|---|---|
| List pharmacy products | `pharmacy_id` route/context, but RLS verifies membership or public approved status |
| Add product to cart | Product's `pharmacy_id` |
| Checkout | Cart items; all must resolve to exactly one approved pharmacy |
| Update order status | Order's `pharmacy_id`; actor must be customer owner or authorized member |
| Send chat message | Conversation's `pharmacy_id`; actor must be customer or authorized member |
| Upload prescription | Selected pharmacy (or unassigned intake); RLS verifies |
| Read prescription media | Prescription's `pharmacy_id` + customer/authorized member |
| Pharmacy settings | Active pharmacy's ID; RLS verifies permission |
| Platform administration | Platform role; no tenant membership required for platform operations |

Never trust a client-supplied `pharmacy_id` alone. A caller may pass it for routing/display, but the server must verify the target row and actor relationship.

### 4.3 Public marketplace visibility

Public read (anon + authenticated) is allowed only for:

- `pharmacies` where `status = 'approved'`.
- `products` where `active = true` and parent pharmacy is approved.
- Public pharmacy profile/settings fields needed for ordering.
- Reference data (`categories`, `cities`, `districts`).

Public read is **not** allowed for:

- Inactive/archived pharmacy products.
- Orders, prescriptions, chats, support tickets, audit logs.
- Customer profiles beyond the caller's own profile.
- Pharmacy membership lists or internal notes.

---

## 5. Roles and permissions

### 5.1 Platform roles

Stored in `platform_admins.role`:

| Role | Capabilities |
|---|---|
| `super_admin` | All platform operations, including platform-admin management and destructive/lifecycle actions. |
| `platform_admin` | Pharmacy review/approval/suspension, platform catalog/reference data, audit read, support. |
| `support` | Read-only/support workflows; no pharmacy approval or destructive actions. |

Platform admins are **not** pharmacy owners automatically. They may also have pharmacy memberships, but the two contexts remain visually and logically separate.

### 5.2 Pharmacy roles

Stored in `pharmacy_members.role`:

| Role | Default intent |
|---|---|
| `owner` | Full control of the pharmacy; can manage members, settings, catalog, orders, payouts/subscription. Exactly one active owner per pharmacy. |
| `manager` | Operational management; may edit catalog, inventory, orders, members if granted; cannot transfer ownership. |
| `pharmacist` | Prescription review, chat, order fulfillment, inventory view/adjust as granted. |
| `staff` | Limited order/chat/inventory operations; no financial/security settings. |

### 5.3 Permissions

Membership also carries an explicit `permissions jsonb` map. Roles provide defaults; the map is authoritative for fine-grained checks. Permission keys:

```text
pharmacy.profile.view        pharmacy.profile.edit
pharmacy.settings.view       pharmacy.settings.edit
members.view                 members.manage
products.view                products.manage
inventory.view               inventory.adjust
orders.view                  orders.update
orders.cancel                prescriptions.view
prescriptions.review         chat.view
chat.reply                   reports.view
audit.view                   subscription.view
subscription.manage
```

Rules:

- Owner always has all permissions and cannot be removed without transferring ownership first.
- A manager cannot grant more permissions than they hold.
- A member cannot change their own role/permissions.
- Suspended memberships deny all tenant access.
- Platform admin actions are checked against `platform_admins`, not membership permissions.
- Frontend permission checks are UX only. RLS/RPC checks are authoritative.

### 5.4 Account status

`profiles.account_status`: `active`, `invited`, `suspended`, `disabled`.

- Suspended/disabled auth users should be denied privileged RPCs even if their JWT is still valid.
- Membership status is independent: `invited`, `active`, `suspended`, `removed`.
- On membership suspension, existing sessions remain valid for other pharmacies but cannot access that pharmacy.

---

## 6. Pharmacy lifecycle

```text
draft
  │ submit
  ▼
pending_review ── reject ──► rejected
  │ approve                  │ resubmit
  ▼                          └──► pending_review
approved ── suspend ──► suspended
  │                        │ reactivate
  │                        └──► approved
  └── archive ──► archived
```

Allowed statuses: `draft`, `pending_review`, `approved`, `rejected`, `suspended`, `archived`.

Rules:

- Only `approved` pharmacies are visible in the public marketplace.
- `suspended`/`archived` pharmacies cannot accept new orders or publish products.
- Existing orders/history remain readable to authorized parties after suspension/archival.
- Lifecycle transitions are platform-admin-only and audited.
- A rejected pharmacy can edit its application and resubmit.
- Archival is a terminal state for normal operations; reactivation requires a platform-admin restore action with audit.
- Onboarding requires legal name, license number/expiry, contact, address, and at least one owner account.
- A pharmacy cannot be approved without an active owner membership and required documents.

---

## 7. Data model and schema plan

### 7.1 New platform/reference tables

#### `pharmacies`

```text
id                  bigint PK
slug                text unique not null
name                text not null
legal_name          text
description         text not null default ''
logo_url            text
cover_url           text
phone               text
email               text
address_text        text
city_id             bigint FK cities
district_id         bigint FK districts
latitude            numeric(9,6)
longitude           numeric(9,6)
status              text check (draft,pending_review,approved,rejected,suspended,archived)
verification_notes  text
owner_profile_id    bigint FK profiles
license_number      text
license_expiry      date
commission_rate     numeric(5,2) not null default 0
approved_at         timestamptz
rejected_at         timestamptz
suspended_at        timestamptz
archived_at         timestamptz
created_at          timestamptz
updated_at          timestamptz
```

#### `pharmacy_members`

```text
id              bigint PK
pharmacy_id     bigint FK pharmacies on delete cascade
profile_id      bigint FK profiles on delete cascade
role            text check (owner,manager,pharmacist,staff)
permissions     jsonb not null default '{}'
status          text check (invited,active,suspended,removed)
invited_by      bigint FK profiles
invited_at      timestamptz
accepted_at     timestamptz
created_at      timestamptz
updated_at      timestamptz
unique (pharmacy_id, profile_id)
partial unique index: one active owner per pharmacy
```

#### `platform_admins`

```text
profile_id      bigint PK FK profiles on delete cascade
role            text check (super_admin,platform_admin,support)
is_active       boolean not null default true
created_by      bigint FK profiles
created_at      timestamptz
last_seen_at    timestamptz
```

No client INSERT/UPDATE/DELETE policy. Bootstrap and changes happen via trusted server/service role, with audit.

#### Reference data

- `categories`: hierarchical, bilingual names, slug, icon, sort order, active.
- `cities`: bilingual names, active.
- `districts`: city FK, bilingual names, active.
- `platform_settings`: key/value JSONB with public/private classification.

#### Supporting tables

- `pharmacy_settings`
- `pharmacy_documents`
- `pharmacy_invitations`
- `subscriptions`
- `audit_logs`
- `inventory`
- `inventory_movements`

### 7.2 Existing table extensions

All `ADD COLUMN IF NOT EXISTS`; no rename/drop in the first migration.

| Table | Added columns | Backfill source |
|---|---|---|
| `profiles` | `username` (nullable, lower unique), `account_status`, `preferred_language`, `avatar_url`, `updated_at` | defaults; username set only when explicitly provisioned |
| `products` | `pharmacy_id`, `category_id`, `generic_name`, `active_ingredient`, `strength`, `dosage_form`, `manufacturer`, `barcode`, `updated_at` | original pharmacy; text category matched to category rows where possible |
| `cart_items` | `pharmacy_id` | product's pharmacy |
| `orders` | `pharmacy_id`, `status_reason`, maybe `fulfillment_type` | original pharmacy |
| `order_items` | `pharmacy_id` | parent order |
| `order_status_history` | `pharmacy_id`, `reason` | parent order |
| `consultations` | `pharmacy_id`, `assigned_member_id` | original pharmacy |
| `consultation_messages` | `pharmacy_id`, `sender_profile_id` | conversation |
| `prescriptions` | `pharmacy_id`, `order_id`, `reviewed_by` | original pharmacy for existing rows |
| `notifications` | `pharmacy_id`, `type`, `data` | null/default; existing customer notifications stay user-owned |
| `admin_notifications` | `pharmacy_id`, `recipient_profile_id`, `scope` (`pharmacy`/`platform`) | original pharmacy for existing admin alerts |
| `support_tickets` | `pharmacy_id`, `assigned_to` | original pharmacy |
| `addresses` | `city_id`, `district_id` (optional) | null |
| `favorites` | no tenant column required; product relationship is authoritative | n/a |

`orders.user_id` remains the customer owner. `pharmacy_id` is the fulfilling tenant. Both are required after enforcement.

### 7.3 Inventory model

`products.stock` already exists and is used by the current clients. The target introduces:

- `inventory` — canonical per-product stock:
  - `product_id` unique FK products
  - `pharmacy_id` FK pharmacies
  - `quantity_on_hand`
  - `reserved_quantity` (future; default 0)
  - `low_stock_threshold`
  - `updated_at`
- `inventory_movements` — append-only ledger:
  - product, pharmacy, order (nullable), delta, reason, actor, note, created_at.

Transitional synchronization:

- Backfill `inventory` from `products.stock`.
- Keep `products.stock` synchronized so existing clients continue to work.
- Use one canonical write path (RPC) plus controlled triggers to avoid double-applying deltas.
- Checkout locks product rows in deterministic product-ID order, validates stock, updates inventory through the RPC, and writes a movement.
- Cancel/return writes a compensating movement; never silently edits history.
- Admin manual adjustments require `inventory.adjust` and are audited.
- No negative stock. The RPC raises `OUT_OF_STOCK`; concurrent checkouts serialize on the same rows.

### 7.4 Prescription model

- `prescriptions.user_id` is the customer.
- `pharmacy_id` is the selected pharmacy. Existing rows backfill to AlOla.
- For a new marketplace intake, the customer must select a pharmacy before a pharmacy can see the prescription. A temporary unassigned state may be allowed for the customer/platform only.
- `prescription_storage_path` uses a tenant-aware path and RLS validates both path and database relationship.
- Prescription review is a pharmacy operation requiring `prescriptions.review`; platform support access is audited.
- Prescription images are private. Signed URLs are short-lived (existing 3600s chat convention; prescriptions should use a similarly bounded duration).

### 7.5 Chat/conversation model

The existing `consultations`/`consultation_messages` tables are retained to preserve data and code, with tenant-aware semantics:

- `consultations.pharmacy_id` is derived from the selected pharmacy.
- `consultations.user_id` is the customer.
- `assigned_member_id` is an optional active pharmacy member.
- `consultation_messages.pharmacy_id` mirrors the conversation.
- `sender` remains `user`/`pharmacist`/`system` for client compatibility.
- `sender_profile_id` records the actual profile when known.
- Insert policy requires the actor to be the conversation customer or an active member of the conversation pharmacy with `chat.reply`.
- A pharmacist cannot post into another pharmacy's conversation.
- Read receipts are scoped to the conversation and actor role.
- `client_id` uniqueness is scoped to `(consultation_id, client_id)`.
- Media paths and Storage policies are tenant-aware; legacy paths remain readable through relationship checks.

---

## 8. Authorization model

### 8.1 Helper functions

All are `security definer`, `stable`, `set search_path = public`, with `EXECUTE` granted only where required.

```sql
current_profile_id() -> bigint
current_account_status() -> text
is_platform_admin(required_role text default null) -> boolean
is_pharmacy_member(p_pharmacy_id bigint) -> boolean
has_pharmacy_permission(p_pharmacy_id bigint, p_permission text) -> boolean
is_pharmacy_owner(p_pharmacy_id bigint) -> boolean
is_approved_pharmacy(p_pharmacy_id bigint) -> boolean
can_access_order(p_order_id bigint) -> boolean
can_access_consultation(p_consultation_id bigint) -> boolean
can_access_prescription(p_prescription_id bigint) -> boolean
```

Design notes:

- `is_platform_admin()` checks `platform_admins.is_active` and `profiles.account_status = 'active'`.
- `is_pharmacy_member()` checks active membership and active account; optionally requires an operational pharmacy status for writes.
- `has_pharmacy_permission()` returns true for an active owner; otherwise checks role defaults + explicit permission map.
- Avoid no-argument `is_admin()` in new policies. Keep it only as a deprecated compatibility function, or redefine it narrowly after clients migrate. Existing policies must be replaced, not merely shadowed.
- Cache-sensitive lookups must remain stable and indexed.

### 8.2 RLS policy matrix

| Table | SELECT | INSERT | UPDATE | DELETE |
|---|---|---|---|---|
| `pharmacies` | approved public; members own; platform admin all | platform admin/service only | platform admin; owner limited profile fields via RPC | platform admin archive only |
| `pharmacy_members` | own memberships; owner/manager with `members.view`; platform admin all | owner/manager/service invite | owner/manager/service with rules | owner/manager/service remove (soft) |
| `platform_admins` | own row; platform admin all | service role only | service role only | service role only |
| `pharmacy_settings` | approved public fields; members; platform admin | owner/service | owner/manager with permission | owner/service |
| `products` | active + approved pharmacy; members; platform admin | member with `products.manage` | member with `products.manage` | member with `products.manage` (soft-delete preferred) |
| `inventory` | member with `inventory.view`; platform admin | via RPC/backfill | member with `inventory.adjust` via RPC | no direct delete |
| `inventory_movements` | member with `inventory.view`; platform admin | RPC/service only | no | no |
| `orders` | customer owner; pharmacy member with `orders.view`; platform admin | checkout RPC only | status RPC only; no direct client update | platform admin only, cancelled + audited |
| `order_items` | visible parent order; pharmacy member; platform admin | checkout RPC only | no direct | cascade/platform only |
| `order_status_history` | customer owner; pharmacy member; platform admin | trigger/RPC only | no | no |
| `consultations` | customer owner; pharmacy member with `chat.view`; platform admin | customer for approved pharmacy; RPC | participants/RPC only | platform admin only/audited |
| `consultation_messages` | conversation participants; platform admin | participant with correct sender role | read receipts via RPC only | no client delete |
| `prescriptions` | customer owner; pharmacy member with `prescriptions.view`; platform admin | customer/RPC | pharmacy review via RPC; customer cancel limited | platform admin/audited |
| `notifications` | recipient; platform admin | RPC/service only | recipient mark-read; service | recipient/audited |
| `admin_notifications` | scoped recipient; pharmacy members; platform admin | trigger/RPC only | scoped mark-read | platform admin/audited |
| `support_tickets` | customer owner; assigned pharmacy members; platform admin | customer/RPC | scoped staff/platform RPC | platform admin/audited |
| `audit_logs` | platform admin; pharmacy owner/manager with `audit.view` own pharmacy | trigger/RPC only | no | no |
| `subscriptions` | pharmacy owner/manager with permission; platform admin | platform/service | platform/service | platform/service |
| `categories`/`cities`/`districts` | public active; platform admin all | platform admin | platform admin | platform admin |
| `profiles` | own; platform admin; pharmacy staff only for customers with a relationship to their pharmacy | auth trigger/service | own limited fields; no client role changes | service only |
| Customer-owned tables (`addresses`, `cart_items`, `reminders`, `cards`, `favorites`) | owner | owner, with cart/product tenant validation | owner | owner |

Relationship-based `profiles` policy:

```sql
-- Concept only; implemented with EXISTS subqueries and indexes.
platform admin
OR profile.id = current_profile_id()
OR EXISTS (
  SELECT 1 FROM orders o
  JOIN pharmacy_members pm ON pm.pharmacy_id = o.pharmacy_id
  WHERE o.user_id = profiles.id
    AND pm.profile_id = current_profile_id()
    AND pm.status = 'active'
    AND has_pharmacy_permission(o.pharmacy_id, 'orders.view')
)
OR EXISTS (/* conversation relationship */)
OR EXISTS (/* prescription relationship */)
```

This prevents a pharmacy from reading unrelated customers while allowing it to serve its own orders/chats/prescriptions.

### 8.3 RPC authorization

Every privileged RPC must:

- Be `security definer` with `set search_path = public`.
- Resolve the actor via `current_profile_id()`, not caller-supplied actor IDs.
- Derive `pharmacy_id` from the target row or cart, then verify membership/permission.
- Reject suspended/disabled accounts.
- Validate status transitions and quantities server-side.
- Use row locks for stock/order transitions.
- Insert an audit record for administrative/lifecycle actions.
- Avoid dynamic SQL and avoid trusting JSON fields for authorization.
- Grant `EXECUTE` only to `authenticated` (and `anon` only for truly public reads; preferably no RPCs to anon).

---

## 9. Order lifecycle and state machine

Statuses remain compatible with existing clients:

```text
pending ──confirm──► confirmed ──prepare──► preparing ──ship──► shipped ──deliver──► delivered
   │                    │                       │                    │
   └──cancel────────────┘                       └──cancel?───────────┘
customer only       pharmacy/platform          pharmacy/platform with reason
```

Rules:

- Customer may cancel only `pending`.
- Pharmacy members with `orders.update` may move forward through `confirmed → preparing → shipped → delivered`.
- Pharmacy members with `orders.cancel` may cancel before `delivered`, with a reason; stock is restored once.
- Platform admin may intervene with an audited override; it still records a reason.
- `delivered` and `cancelled` are terminal for normal operations.
- No backward transitions.
- A cancellation after confirmation returns `ORDER_ALREADY_CONFIRMED` to the customer, preserving the Phase 6 behavior.
- Status changes are idempotent: repeating the current status does not duplicate history, notifications or stock changes.
- Stock is decremented exactly once at successful checkout and restored exactly once at cancellation. Use order status + ledger checks to prevent double restoration.
- `order_status_history` captures old/new status, actor, optional reason and tenant.
- Notifications are emitted for customer and pharmacy operations after commit semantics (trigger or RPC transaction).

---

## 10. Authentication and session architecture

### 10.1 Customer auth

- Supabase Auth email/password (existing).
- Registration creates `profiles` via `handle_new_user`.
- Customer has no tenant membership and no platform role.
- Customer can optionally add `username` later, but marketplace customers are not required to have one.

### 10.2 Pharmacy owner/staff auth

- Login accepts a **username** or email through the `pharmacy-login` Edge Function.
- `profiles.username` is unique case-insensitively and is never used as the auth password.
- The function:
  1. Normalizes the identifier.
  2. Rate-limits by IP + identifier.
  3. Looks up the profile with service role.
  4. Verifies `account_status = 'active'`.
  5. Verifies at least one `pharmacy_members` row with `status = 'active'` and an allowed pharmacy status (or platform admin).
  6. Resolves the internal auth email.
  7. Calls Supabase Auth password grant with the anon key.
  8. Returns only session/JWT data and a safe account summary; never returns the email.
- Wrong username/password produce one generic error.
- A user with no active pharmacy membership is denied for the pharmacy workspace; platform admins are checked separately.
- The client never receives service-role credentials.

### 10.3 Platform admin auth

- Email/password (or username) plus `platform_admins.is_active`.
- Platform context is loaded separately from pharmacy memberships.
- A platform admin who is also a pharmacy member sees both contexts, but `/platform` requires the platform guard.

### 10.4 Provisioning and invitations

```text
Platform admin creates pharmacy (draft)
        │
        ▼
Platform admin provisions owner (Edge Function)
        │  creates auth user + profile
        │  sets username
        │  creates pharmacy_members(owner, invited/active)
        │  writes audit_log
        ▼
Owner signs in with username/password
        │
        ▼
Owner completes pharmacy profile / documents
        │
        ▼
Platform admin reviews → approved / rejected
```

- Auth-user creation requires a trusted server; it is not a client RPC.
- Invitations use one-time tokens with expiry, stored hashed.
- Owners can invite staff; the invitation is scoped to their pharmacy and role.
- No public sign-up path can create a pharmacy member or platform admin.
- Changing `profiles.role` from the client is disabled. Legacy `role` is retained only for compatibility and is not authorization for new features.

### 10.5 Password recovery

- Customers use Supabase email reset.
- Pharmacy users can use email reset if configured, or an owner/admin-initiated recovery flow through a trusted function.
- Do not build a “reset” screen that only changes the currently logged-in password and present it as account recovery.

---

## 11. API boundaries

### 11.1 Flutter → Supabase

Use direct PostgREST/RPC for normal customer operations with RLS, plus Storage and Realtime. Planned repository boundaries:

```text
MarketplaceRepository
  listApprovedPharmacies(...)
  getPharmacyBySlug(slug)
  searchProducts(query, filters, cursor)
  getProduct(productId)
  compareProducts(productIds)

CartRepository
  getCart()
  addToCart(productId, quantity)
  setQuantity(cartItemId, quantity)
  removeItem(cartItemId)
  clearCart()

OrderRepository
  checkout(addressId, paymentMethod, notes, clientOrderId)
  getOrders(cursor)
  getOrder(id)
  cancelOrder(id)

CareRepository
  getConversations(cursor)
  getMessages(conversationId, before, limit)
  sendText(conversationId, body, clientId)
  uploadMedia(...)
  markRead(...)
  uploadPrescription(pharmacyId, file)
```

The repository never sends a trusted actor ID or role. It sends tenant IDs only for routing, and the server validates.

### 11.2 React pharmacy workspace → Supabase

- Every query includes `.eq('pharmacy_id', activePharmacyId)` for defense in depth.
- RLS verifies the caller's membership on every request.
- Mutations use RPCs for orders, inventory, members, settings and reviews.
- Direct writes are allowed only for low-risk fields with explicit policies (for example, draft product metadata by a permitted member).
- The active pharmacy ID is persisted locally but is not an authorization claim.

### 11.3 React platform admin → Supabase/Edge

- Platform routes use a distinct API module and guard.
- Lifecycle actions call platform-only RPCs or Edge Functions.
- Platform API responses include tenant summaries, not sensitive PHI unless required and audited.
- No pharmacy workspace component is reused with a hidden admin flag; platform pages have their own layout and navigation.

### 11.4 RPC catalog (target)

Customer/tenant operations:

- `add_to_cart(p_product_id, p_quantity)`
- `set_cart_quantity(p_cart_item_id, p_quantity)`
- `checkout(p_address_id, p_payment_method, p_notes, p_client_order_id)`
- `set_order_status(p_order_id, p_status, p_reason default '')`
- `create_consultation(p_pharmacy_id, p_topic, p_notes)`
- `send_consultation_message(p_consultation_id, p_body, p_kind, p_client_id, ...)`
- `mark_consultation_read(p_consultation_id, p_as_pharmacist)`
- `submit_prescription(p_pharmacy_id, p_storage_path, p_notes)`
- `review_prescription(p_prescription_id, p_status, p_note)`
- `create_support_ticket(p_pharmacy_id, p_subject, p_message)`
- `mark_notifications_read(p_ids)`

Pharmacy operations:

- `upsert_product(...)` / `set_product_active(...)` / `adjust_inventory(...)`
- `invite_pharmacy_member(...)` / `update_member_role(...)` / `set_member_status(...)`
- `update_pharmacy_profile(...)` / `update_pharmacy_settings(...)`
- `pharmacy_dashboard_counts(p_pharmacy_id)`
- `pharmacy_reports(p_pharmacy_id, p_from, p_to)`

Platform operations:

- `platform_dashboard_counts()`
- `provision_pharmacy(...)` (Edge Function for auth user creation)
- `submit_pharmacy_for_review(p_pharmacy_id)`
- `review_pharmacy(p_pharmacy_id, p_decision, p_notes)`
- `suspend_pharmacy(p_pharmacy_id, p_reason)`
- `reactivate_pharmacy(p_pharmacy_id)`
- `archive_pharmacy(p_pharmacy_id, p_reason)`
- `upsert_category(...)`, `upsert_city(...)`, `upsert_district(...)`
- `platform_audit_search(...)`
- `grant_platform_admin(...)` (super_admin only, audited)

Function overloads must be used carefully. Keep the existing 3-argument `checkout` as a compatibility wrapper, and keep the 4-argument signature as the canonical client call; do not add an ambiguous signature that PostgREST cannot resolve.

---

## 12. Storage architecture

### 12.1 Buckets

| Bucket | Public | Path scheme | Access |
|---|---|---|---|
| `product-images` | yes | `pharmacy/<pharmacy_id>/products/<product_id>/<file>` | Public read; write only active member with `products.manage` for that pharmacy |
| `prescriptions` | no | `pharmacy/<pharmacy_id>/customer/<customer_id>/<prescription_id>/<file>` | Customer owner, authorized pharmacy members, platform support with audit |
| `chat-media` | no | `pharmacy/<pharmacy_id>/consultation/<consultation_id>/<file>` | Conversation customer, authorized pharmacy members, platform support with audit |
| `pharmacy-documents` | no | `pharmacy/<pharmacy_id>/documents/<file>` | Owner/manager, platform reviewer |

Legacy paths (`<profile_id>/<file>`) remain readable during the transition through policy checks against the owning row. New uploads must use the tenant-aware prefix.

### 12.2 Policy strategy

Storage policies must not rely only on the first path segment. For private media:

1. Verify the object path matches the expected tenant/conversation/prescription prefix.
2. Verify the authenticated profile is the customer owner or an active member with the relevant permission.
3. For legacy paths, verify the referenced row by `image_path`/`media_path`, then apply the same relationship check.
4. Product image writes validate the pharmacy prefix and membership.
5. No `is_admin()`-wide read path.

Signed URL lifetime: keep chat at 3600 seconds or shorten; prescriptions should use a short lifetime (for example 300–900 seconds) and never be exposed in public buckets.

### 12.3 Upload validation

- MIME allowlists per bucket.
- File size limits per bucket.
- Image/audio metadata stored in DB.
- Server-generated object paths; clients may not choose arbitrary prefixes.
- Orphan cleanup is a periodic maintenance task; do not delete referenced objects blindly.

---

## 13. Realtime architecture

### 13.1 Customer

- One channel per authenticated customer, filtered by `user_id` for orders/notifications.
- Product updates: subscribe to a public channel for the selected pharmacy or use a marketplace feed; do not reload the entire global catalog on every change.
- Chat: subscribe to the conversation with a filter on `consultation_id`; RLS/authorization prevents cross-tenant events.
- Debounce refreshes as the current app does.

### 13.2 Pharmacy workspace

- Channel scoped to `pharmacy_id` and the active membership.
- Orders, conversations, prescriptions, admin notifications filtered by `pharmacy_id`.
- Presence channel must be private and authorized per pharmacy (for example `pharmacy:<id>:presence`), not a global `pharmacy-presence`.
- Counts are fetched through tenant-aware RPCs.
- Mark-read operations are tenant-scoped.

### 13.3 Platform

- Separate channel for platform alerts (`scope = 'platform'`).
- Platform admins do not join pharmacy presence channels unless explicitly opening that pharmacy context; such access is audited.

### 13.4 Authorization

- For Postgres Changes, enable RLS and verify the hosted Realtime configuration actually enforces row authorization for the selected publication.
- For Broadcast/Presence, use Realtime Authorization (`realtime.messages` policies) and private channels.
- Never treat a client-side `.filter()` as security.

---

## 14. Security model and threat model

### 14.1 Trust boundaries

| Boundary | Trusted? | Enforcement |
|---|---|---|
| Flutter/React UI | No | RLS, RPC validation |
| Client-supplied `pharmacy_id` | No | Derived/verified server-side |
| Client-supplied actor/role | No | `current_profile_id()` + membership/platform table |
| Publishable key | Public | RLS |
| User JWT | Authenticated but not authoritative for tenant | DB lookup by `auth.uid()` |
| Edge Function/service role | Trusted server | Caller validation, least privilege, audit |
| Database RLS/RPC | Yes | Final authority |

### 14.2 Main threats and controls

| Threat | Control |
|---|---|
| Pharmacy A reads Pharmacy B orders | `pharmacy_id` + membership RLS; relationship-based profiles policy |
| Pharmacy A writes B products | Membership + permission checks on every write; composite tenant FK |
| Customer reads another customer's data | Ownership policies + RLS tests |
| Pharmacy admin becomes platform admin | Separate `platform_admins`; no client role update; service-only provisioning; audit |
| Staff escalates own permissions | RPC prevents self-role/permission changes; owner/manager approval; audit |
| Direct table update bypasses state machine | Remove direct `orders` update policy; status RPC only |
| Cross-tenant chat/media leak | Conversation tenant + participant checks; Storage relationship policies |
| Prescription leak | Private bucket + short signed URLs + tenant relationship |
| Realtime leak | RLS-backed changes; private scoped channels |
| Inactive products visible | Public policy requires active + approved pharmacy |
| Duplicate order/stock corruption | Idempotency key + deterministic locks + transaction |
| Replay of admin action | Audit logs + idempotent transitions + optional request IDs |
| Username enumeration | Generic login errors + rate limiting |
| Service-role leak | No service key in clients; Edge Function secrets; CI secret scanning |

### 14.3 Audit events

At minimum:

- Pharmacy created, submitted, approved, rejected, suspended, reactivated, archived.
- Membership invited, accepted, role/permission changed, suspended, removed.
- Product created/updated/deactivated/deleted by staff.
- Inventory adjustment (delta, reason, actor).
- Order status transition and cancellation.
- Prescription review and access to prescription media by platform support.
- Platform settings/reference-data changes.
- Platform-admin grant/revoke.
- Login failures/rate-limit events (server-side, privacy-preserving).

Audit rows are append-only and must not contain passwords, tokens, full prescription contents or service keys.

---

## 15. Migration strategy

### 15.1 Principles

- Additive first; enforce later.
- One logical migration per file, idempotent where practical.
- Never edit historical applied SQL files in place; add new versioned files.
- Backfill before `NOT NULL`.
- Validate counts and nulls before constraints.
- Keep old columns and clients working during the transition.
- Apply to a disposable clone first; production only after verification.

### 15.2 Planned files

```text
supabase/phase7_pharmeasy_foundation.sql
  - reference/pharmacy/member/platform/settings/inventory/audit/subscription tables
  - nullable tenant columns and product metadata
  - indexes that do not require backfill
  - original pharmacy row and optional membership bootstrap helpers

supabase/phase8_pharmeasy_backfill.sql
  - create/find original AlOla pharmacy
  - backfill all tenant-owned rows
  - map existing admins to memberships (one owner, additional managers)
  - backfill inventory and cart pharmacy keys
  - validation queries and counts

supabase/phase9_pharmeasy_security.sql
  - helper functions
  - replacement RLS policies
  - Storage policies
  - Realtime authorization/private channel policies
  - disable client role changes
  - remove/neutralize global admin policy paths

supabase/phase10_pharmeasy_rpcs.sql
  - tenant-aware cart/checkout/order/chat/prescription/support RPCs
  - platform lifecycle/provisioning RPC boundaries
  - audit triggers

supabase/phase11_pharmeasy_enforce.sql
  - NOT NULL/composite constraints after validation
  - final indexes and checks
```

Exact numbering may be adjusted, but historical files must not be rewritten.

### 15.3 Original AlOla tenant

- Create exactly one original pharmacy with a stable slug (`alola-pharmacy`) and a display name that preserves the original identity (for example, “صيدلية العلا” / “AlOla Pharmacy”).
- Set lifecycle `approved` only after the original admins are mapped and the data is validated. If production policy requires review, use `pending_review` and document the manual approval.
- Backfill all existing tenant records to that ID.
- Do not change historical `user_id`, product IDs, order IDs, item snapshots, message IDs or timestamps.
- Existing `profiles.role = 'admin'`: map to `pharmacy_members`:
  - first/lowest-ID admin → `owner`;
  - additional admins → `manager` with operational permissions;
  - no existing admin → no membership; document the bootstrap requirement.
- Do **not** grant any existing admin `platform_admins`.
- Platform-admin bootstrap is a separate, explicit, audited action using trusted server access.

### 15.4 Rollout sequence

1. Backup/snapshot.
2. Apply foundation (additive) and backfill.
3. Validate: no missing tenant IDs; counts match; FKs valid; memberships correct; inventory parity.
4. Apply security policies and RPCs to a clone; run isolation tests.
5. Deploy compatible React/Flutter clients.
6. Apply security to production.
7. Monitor errors and audit logs.
8. Apply NOT NULL/composite enforcement after the observation window.
9. Retire legacy global admin paths only after clients are migrated.

### 15.5 Compatibility bridges

- Keep 3-argument `checkout` as a wrapper.
- Keep existing table/column names.
- Accept legacy Storage paths through relationship checks.
- Keep `profiles.role` readable but stop using it as authorization.
- Keep old admin web deploy available until the new tenant-aware build is verified, but do not onboard a second pharmacy while global policies remain.
- Old clients may continue to read/write customer-owned rows; pharmacy admin features may require the new client.

---

## 16. Client architecture changes

### 16.1 Flutter

New/changed modules:

- `AppUser` gains:
  - `accountStatus`
  - optional `username`
  - `platformRole`
  - `memberships`
  - `activePharmacyId` (customer selection or staff context)
- New `Pharmacy` and `PharmacyMembership` models.
- `Product` gains pharmacy summary, generic/strength/dosage/manufacturer/category.
- Repository split into marketplace/cart/order/care concerns (internally, without a risky rewrite of every screen).
- New screens:
  - pharmacy discovery/list/map;
  - pharmacy detail with products;
  - marketplace search with pharmacy/price filters;
  - product comparison;
  - prescription pharmacy selection;
  - account/role-aware workspace entry if mobile management is retained.
- Cart:
  - one pharmacy per cart;
  - clear/replace prompt on mismatch;
  - display pharmacy identity and delivery terms.
- Checkout:
  - server-derived pharmacy;
  - pharmacy delivery settings;
  - no client-calculated authority.
- Chat/prescriptions:
  - pharmacy context;
  - tenant-aware upload paths;
  - no pharmacist/admin assumptions.
- Legacy Flutter admin:
  - adapt to active pharmacy + permissions, or mark as a legacy surface and route users to the React workspace. Do not leave global queries active.
- Branding:
  - Pharmeasy name/logo/colors;
  - preserve “AlOla” only in the original tenant profile/history where appropriate.
- Localization:
  - Arabic default RTL;
  - English RTL/LTR switch with real translations for new marketplace strings.

### 16.2 React pharmacy workspace

- `AuthProvider` loads:
  - session;
  - profile;
  - memberships;
  - platform role;
  - active pharmacy (persisted, validated against memberships).
- Guards:
  - `RequirePharmacySession`
  - `RequirePharmacyPermission`
  - `RequirePlatformAdmin`
- Layout:
  - pharmacy switcher (single membership → locked; multiple → selectable);
  - tenant name/logo;
  - navigation filtered by permissions (UX only).
- API:
  - every tenant query filters by active pharmacy;
  - RPCs for mutations;
  - no global customer/order queries.
- New pages:
  - employees/members;
  - inventory and movement history;
  - pharmacy settings/profile;
  - pharmacy audit (if permitted);
  - subscription placeholder only if backed by real data (otherwise omit or label clearly as unavailable).
- Existing pages adapted:
  - dashboard counts scoped;
  - orders, products, prescriptions, chats, support, customers, reports, settings.
- Realtime:
  - tenant-filtered channel;
  - no global presence;
  - scoped notifications.

### 16.3 React platform administration

- Separate `/platform` route tree and layout.
- Pages:
  - platform dashboard (real aggregates);
  - pharmacies list with lifecycle/filter/search;
  - pharmacy application detail and review;
  - pharmacy documents review;
  - pharmacy members/support view;
  - platform admins;
  - categories;
  - cities/districts;
  - subscriptions (only with real data);
  - audit log search;
  - platform settings.
- No pharmacy operational actions are hidden inside the pharmacy layout; platform actions live in the platform context.
- Platform mutations are audited and permission-checked server-side.

---

## 17. Non-functional requirements

### 17.1 Performance

- Indexes:
  - `products (pharmacy_id, active, category_id)`;
  - `products` trigram/ILIKE indexes for name/generic name if search volume requires;
  - `orders (pharmacy_id, status, created_at desc)`, `orders (user_id, created_at desc)`;
  - `order_items (order_id)`, `(pharmacy_id, product_id)`;
  - `consultations (pharmacy_id, last_message_at desc)`, `(user_id, last_message_at desc)`;
  - `consultation_messages (consultation_id, created_at desc)`, unique `(consultation_id, client_id)`;
  - `prescriptions (pharmacy_id, status, created_at desc)`, `(user_id, created_at desc)`;
  - `notifications (user_id, is_read, created_at desc)`;
  - `admin_notifications (pharmacy_id, scope, is_read, created_at desc)`;
  - `pharmacy_members (profile_id, status)`, `(pharmacy_id, status)`;
  - `audit_logs (pharmacy_id, created_at desc)`, `(actor_profile_id, created_at desc)`.
- Cursor pagination for marketplace, orders, chats, prescriptions, audit.
- Avoid N+1 queries in React; select joined pharmacy summaries where needed.
- Realtime refresh debouncing and targeted query invalidation.

### 17.2 Reliability and concurrency

- Checkout in one transaction with deterministic row locks.
- Idempotency for orders and messages.
- No stock restoration unless transition is from a non-cancelled state and no prior restoration movement exists.
- Order status transitions idempotent.
- Retry-safe Storage uploads and DB writes.
- Error codes stable and mapped in clients.

### 17.3 Privacy and compliance

- Minimum necessary customer data exposed to pharmacy staff.
- Prescription media private and short-lived.
- Audit access to sensitive records.
- No secrets in client bundles.
- No real card data stored; payment gateway remains out of scope unless implemented.
- Data retention/export/deletion policy documented before launch.

### 17.4 Observability

- Structured server/Edge logs without secrets.
- Audit log for privileged actions.
- Metrics for checkout failures, stock conflicts, RLS denials, Realtime disconnects, Storage errors.
- Alerting for repeated authorization failures and migration drift.
- Migration version/checksum record in docs/CI where possible.

---

## 18. Testing strategy

### 18.1 Required automated tests

1. **Tenant isolation**
   - Pharmacy A owner/employee cannot select/update/delete B products, inventory, orders, chats, prescriptions, settings, members, audit.
   - Customer A cannot read B orders/prescriptions/messages.
2. **Privilege escalation**
   - Customer cannot insert/update `pharmacy_members`, `platform_admins`, `profiles.role`.
   - Pharmacy owner cannot grant platform admin.
   - Manager cannot grant permissions beyond their own.
   - Staff cannot change their own role.
   - Suspended member loses access.
3. **Storage isolation**
   - A member cannot read/write B chat media or prescriptions.
   - Customer cannot read another customer’s prescription.
   - Legacy paths remain readable only to authorized relationships.
4. **Realtime isolation**
   - A pharmacy does not receive B order/chat events.
   - Private channel authorization rejects unauthorized joins.
5. **Concurrency**
   - Two checkouts for last unit: one succeeds, one fails `OUT_OF_STOCK`.
   - Duplicate `client_order_id` creates one order.
   - Concurrent cancel/confirm produces one consistent terminal state.
   - Inventory never negative and ledger matches stock.
6. **Functional workflows**
   - Register/login, browse, cart single-pharmacy rule, checkout, status transitions, cancel lock, history, chat text/image/audio, read receipts, pagination, prescriptions, support, notifications.
7. **Client builds**
   - `flutter analyze`, Flutter tests, Android build.
   - React typecheck/build, unit/component tests, route guards.
8. **SQL validation**
   - Migration idempotency on a clone.
   - RLS policy coverage (no tenant table without RLS).
   - `security definer` `search_path` audit.
   - Constraint/FK validation.

### 18.2 Test data

Create disposable tenants:

- Pharmacy A: owner, manager, pharmacist, staff, product, inventory, order, conversation, prescription.
- Pharmacy B: same shape, isolated.
- Platform: super_admin, platform_admin, support.
- Customers: customer A, customer B with own orders/chats.
- Use Storage test objects under controlled prefixes.

### 18.3 Evidence rules

Classify every result as one of:

- implemented;
- locally tested;
- automated-tested;
- manually verified;
- awaiting external configuration;
- unverified.

Never mark a test passed without an execution artifact. If Supabase/Flutter/Node access is unavailable, say so explicitly.

---

## 19. Deployment architecture

### 19.1 Environments

- Local/test Supabase project for migrations and RLS tests.
- Staging/production Supabase project with backups.
- Separate build-time environment variables for Flutter and React; publishable key only in clients.
- Edge Function secrets stored in Supabase project settings, never in the repository.

### 19.2 CI

Add jobs (only if credentials/toolchain are available):

- Flutter: `flutter pub get`, `flutter analyze`, `flutter test`, optional APK.
- React: `npm ci`, `npm run typecheck`, `npm run test`, `npm run build`.
- SQL: apply migrations to a disposable database; run tenant/RLS/concurrency tests.
- Secret scan: reject service-role/JWT secrets in client source.
- Deployment: admin web only after typecheck/build; APK only after analysis/tests.

### 19.3 Feature flags / staged rollout

- Gate marketplace discovery and platform onboarding until security migration is verified.
- Keep the original tenant operational during the transition.
- Onboard a second test pharmacy only in staging until isolation evidence exists.
- Production second-tenant onboarding requires explicit approval.

---

## 20. Open decisions and assumptions

These must be confirmed before implementation locks them in:

1. **Original tenant status**: start `approved` to preserve current behavior, or `pending_review` with a manual approval step. The migration should default to preserving current access and document the decision.
2. **Multiple existing admins**: whether all become managers, or one owner plus managers. Proposed: lowest-ID admin becomes owner; others managers with full operational permissions.
3. **Customer prescription assignment**: require pharmacy selection at upload, or allow an unassigned intake visible only to the customer/platform until routed. Proposed: allow unassigned intake, but no pharmacy visibility until assigned.
4. **Platform admin PHI access**: broad support access vs. explicit break-glass with audit. Proposed: metadata read for support; prescription media requires an audited support action.
5. **Payment/subscription provider**: out of scope until selected; schema is provider-neutral.
6. **Mobile pharmacy management**: adapt legacy Flutter admin or make React the only management surface. Proposed: React is the primary workspace; Flutter admin is adapted only for essential order/chat actions or clearly deprecated.
7. **English localization depth**: full bilingual UI vs. Arabic-first with English scaffolding. Proposed: full for new marketplace/platform strings; existing Arabic screens translated incrementally.
8. **Legacy `profiles.role`**: freeze as read-only compatibility field and use memberships/platform tables for authorization.
9. **Product image bucket**: keep public for catalog images; tenant-prefix writes. Proposed: yes.
10. **Username format**: global unique case-insensitive username vs. per-pharmacy. Proposed: global unique username for login, with pharmacy context resolved after authentication; staff can belong to multiple pharmacies.

---

## 21. Architecture decision records (initial)

### ADR-001 — Shared database, shared schema

Accepted. It preserves the existing Supabase investment and allows RLS-based isolation with explicit `pharmacy_id`.

### ADR-002 — Tenant ID is never trusted from the client

Accepted. The server derives or verifies tenant identity from the authenticated profile’s memberships and the target row.

### ADR-003 — Platform admin is a separate privilege domain

Accepted. `platform_admins` is distinct from `profiles.role` and pharmacy memberships. No automatic elevation.

### ADR-004 — Preserve existing IDs and history

Accepted. Additive columns, backfill, no destructive rewrite. Historical ownership must remain intact.

### ADR-005 — RLS is the final authority

Accepted. UI permission checks are UX only. Storage and Realtime must also be authorized server-side.

### ADR-006 — Username login is server-mediated

Accepted. An Edge Function resolves username → auth email, verifies membership/status, and performs the password grant. Emails are never returned to the client.

### ADR-007 — One pharmacy per order/cart

Accepted. The marketplace may show offers from many pharmacies, but checkout requires a single fulfilling pharmacy.

### ADR-008 — Audit privileged actions

Accepted. Lifecycle, membership, inventory, order and platform-admin actions are auditable and append-only.

### ADR-009 — No direct admin order updates

Accepted. Replace `orders_admin_update` with a state-machine RPC. Direct client updates to orders are denied.

### ADR-010 — Legacy compatibility with explicit expiry

Accepted. Old signatures/paths/clients are bridged temporarily, documented, and removed only after migration evidence.

---

## 22. Phase 1 conclusion

The target architecture is a shared-schema, RLS-enforced marketplace with three distinct privilege contexts:

- customer ownership;
- pharmacy membership + permissions;
- platform administration.

The existing AlOla data becomes the first tenant without changing IDs or history. Existing functionality is preserved through additive columns, compatibility wrappers and legacy-path policies. The security migration is the critical path: no second pharmacy may be onboarded, and no platform admin UI may be exposed, until tenant-aware RLS, Storage, Realtime and RPCs are implemented and tested.

**Status of this document:** design only. No schema, policy, client or production change has been executed by Phase 1.
