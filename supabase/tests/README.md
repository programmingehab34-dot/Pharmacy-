# Pharmeasy database tests

This folder contains an executable regression suite for the additive
Pharmeasy migrations. It uses PGlite, a real PostgreSQL build compiled to
WebAssembly, so it checks PostgreSQL syntax, triggers, RLS policies and RPCs
without needing a Supabase project.

## Run

```bash
cd supabase/tests
npm install
npm test
```

The suite applies, in order:

1. `supabase/schema.sql`
2. `supabase/phase2.sql` … `phase6_order_notifications_perf.sql`
3. `supabase/phase7_pharmeasy_foundation.sql`
4. `supabase/phase8_pharmeasy_backfill.sql`
5. `supabase/phase9_pharmeasy_security.sql`
6. `supabase/phase10_pharmeasy_rpcs.sql`

It then creates two tenants and three role domains, and verifies:

- legacy AlOla rows are backfilled into the original tenant;
- cross-tenant reads and writes are denied by RLS;
- customer role escalation and platform-admin elevation are denied;
- direct order updates are denied while RPC transitions are validated;
- checkout derives the pharmacy from the cart, locks stock and is idempotent;
- cancellation restores stock exactly once;
- Storage prescription/chat/document paths are isolated;
- chat receipts, prescription review, support, inventory and dashboards are
  tenant-aware;
- pharmacy lifecycle, membership transfer and audit rows work;
- the tenant migrations are idempotent.

## Important

PGlite is not a substitute for a real Supabase integration test. It uses a
small compatibility shim for `auth.uid()`, `auth.role()`, `storage.objects`
and `storage.foldername()`. Authenticated, Storage and Realtime behaviour must
still be verified against the deployed Supabase project before production.
