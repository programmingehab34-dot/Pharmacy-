# Phase 02 — Database migration foundation

## Status

Implemented in additive SQL files. **Not applied to the production Supabase project** because no database credentials or CLI access were available in this environment.

## Files

| File | Purpose |
| --- | --- |
| `supabase/phase7_pharmeasy_foundation.sql` | Adds tenant roots, memberships, platform roles, inventory, settings, lifecycle tables, subscriptions and audit log. |
| `supabase/phase8_pharmeasy_backfill.sql` | Creates the original AlOla tenant and backfills existing records while preserving original IDs. |
| `supabase/phase9_pharmeasy_security.sql` | Enables/replaces tenant-aware RLS and Storage policies. |
| `supabase/phase10_pharmeasy_rpcs.sql` | Adds checkout, order, chat, prescription, support, inventory, lifecycle and dashboard RPCs. |
| `supabase/phase11_pharmeasy_client_compat.sql` | Adds delivery-address read visibility and support reply RPC. |
| `supabase/phase12_pharmeasy_chat_rpc.sql` | Adds consultation status RPC after direct UPDATE access was removed. |
| `supabase/phase13_username_auth.sql` | Adds normalized unique usernames and server-only login rate-limit state. |

## Ordering rule

Apply in ascending phase order. Phase 7 adds nullable `pharmacy_id`, phase 8 backfills and validates, phase 9 enables tenant RLS, later phases add RPCs. No destructive reset or table drop is used.

## Validation performed

- SQL parse: `python3 -c "import pglast; pglast.parse_sql(open(path).read())"` — all `supabase/phase*.sql` files parsed successfully, including phase 13.
- PGlite regression suite: `cd supabase/tests && npm test` — `ALL TESTS PASSED`, including legacy backfill and re-run idempotency.

## Validation still required

- Apply files to a staging Supabase project with SQL Editor or `supabase db push`.
- Verify row counts before and after phase 8.
- Verify `pharmacy_id NOT NULL` constraints where the migration enforces them.
- Confirm production storage buckets and Realtime publication match the SQL assumptions.
