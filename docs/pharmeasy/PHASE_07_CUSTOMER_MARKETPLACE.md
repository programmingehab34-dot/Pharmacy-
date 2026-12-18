# Phase 07 — Customer marketplace

## Backend readiness

The database now supports the marketplace through:

- public read policies for approved pharmacies and active products (`phase9`);
- `pharmacy_id` on orders, order items, cart items, prescriptions and conversations;
- `checkout` RPC validating a single-pharmacy cart, approved pharmacy status, server-side totals, stock reservation, inventory movements and idempotency;
- cancellation lock and stock restoration in `set_order_status`;
- tenant-scoped conversations, chat media and prescriptions.

## Flutter client status

The existing Flutter client is preserved and still uses its legacy single-store repository by default. A tenant-aware marketplace UI (pharmacy discovery, cross-pharmacy search, price comparison, pharmacy selection and single-pharmacy cart UI) is **not yet implemented**.

This is recorded explicitly as incomplete. No placeholder screens or fake marketplace data were added.

## Required follow-up

1. Add repository methods for approved pharmacy listing, pharmacy detail, tenant-filtered product search and equivalent-product offers.
2. Add a pharmacy selection state and enforce single-pharmacy cart server-side via the existing 4-argument `checkout` RPC.
3. Wire discovery/search/compare/detail screens to real Supabase data.
4. Run `flutter analyze`, widget tests where available, and the existing GitHub Actions Android build.
