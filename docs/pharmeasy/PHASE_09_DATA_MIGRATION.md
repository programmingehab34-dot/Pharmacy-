# Phase 09 — AlOla as the first tenant

## Implemented

`supabase/phase8_pharmeasy_backfill.sql` creates the original pharmacy tenant from existing AlOla identity and backfills `pharmacy_id` into existing tenant-owned records. Original record IDs are preserved.

The original pharmacy identity is retained in its `pharmacies` row. The platform brand is Pharmeasy; the pharmacy brand belongs to the tenant profile.

Existing AlOla administrators received memberships in the original tenant. None were granted platform administrator privileges.

## PGlite evidence

The regression suite verifies:

- legacy rows without `pharmacy_id` are assigned to the original tenant;
- owner A cannot read tenant B's orders after migration and after a migration re-run;
- historical orders and ownership transfer remain consistent.

## Production migration checklist (not executed here)

1. Snapshot the database.
2. Apply phase 7, then phase 8.
3. Compare row counts by table before/after backfill.
4. Validate no null `pharmacy_id` remains on tenant-owned tables.
5. Validate historical orders, conversations, messages, media paths and prescriptions.
6. Apply phases 9–13.
7. Run `npm test` against a representative schema.
8. Smoke-test with one owner from each tenant.
