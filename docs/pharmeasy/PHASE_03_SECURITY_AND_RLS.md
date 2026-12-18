# Phase 03 — Security, RLS and tenant isolation

## Implemented

`supabase/phase9_pharmeasy_security.sql` replaces legacy broad policies with tenant-aware policies for profiles, pharmacies, memberships, settings, products, orders, order items, conversations, messages, prescriptions, notifications, support tickets, inventory, audit logs and admin notifications.

Storage policies scope object access by the numeric `pharmacy_id` folder in the object name and by relationship to conversations/prescriptions. Public product images remain readable; private chat media and prescriptions require authenticated relationships.

SECURITY DEFINER functions in phase 10 use `set search_path = public`, validate `auth.uid()`, membership/permissions and record ownership, and revoke `EXECUTE` from `public` before granting it to `authenticated` where appropriate.

## Automated isolation evidence

Command: `cd supabase/tests && npm test`

Result: `ALL TESTS PASSED`. Covered cases include:

- two-tenant RLS isolation for products, orders, inventory, prescriptions, consultations, tickets and dashboards;
- customer vs customer order isolation;
- cross-tenant order status update denial (`FORBIDDEN`);
- customer cannot confirm order (`FORBIDDEN`);
- confirmed-order cancellation lock (`ORDER_ALREADY_CONFIRMED`);
- platform self-approval denial (`FORBIDDEN`);
- non-owner membership update denial (`FORBIDDEN`);
- Storage object isolation;
- direct update denials where RPCs are authoritative;
- idempotency for checkout and chat.

## Important limitation

These tests use PGlite with shims for `auth.uid()`, `auth.role()`, `storage.objects` and `storage.foldername()`. They are strong SQL-level regression tests but **do not replace** real Supabase authenticated sessions, Storage authorization testing or Realtime subscription authorization testing. Those remain `awaiting external configuration`.
