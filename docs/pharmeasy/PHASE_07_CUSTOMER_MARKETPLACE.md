# Phase 07 — Customer marketplace

## Backend readiness

The database now supports the marketplace through:

- public read policies for approved pharmacies and active products (`phase9`);
- `pharmacy_id` on orders, order items, cart items, prescriptions and conversations;
- `checkout` RPC validating a single-pharmacy cart, approved pharmacy status, server-side totals, stock reservation, inventory movements and idempotency;
- cancellation lock and stock restoration in `set_order_status`;
- tenant-scoped conversations, chat media and prescriptions.

## Flutter client status

The Flutter client now includes a tenant-aware marketplace path:

- `lib/models/models.dart` adds `PharmacyListing` and `ProductOffer`.
- `lib/data/supabase_repository.dart` adds approved-pharmacy discovery, pharmacy detail, tenant-filtered product reads (`getMarketplaceProducts`), cross-tenant equivalent offers (`getProductOffers`) and explicit pharmacy selection state.
- Existing `checkout` already calls the canonical 4-argument RPC with a legacy 3-argument wrapper fallback; the database remains the single-cart authority.
- `lib/screens/marketplace_screen.dart` shows real approved pharmacies, their tenant-filtered catalog, price comparison grouped by product name, and add-to-cart actions. It is reachable from the home screen and `/pharmacies`.
- `lib/main.dart` is rebranded to Pharmeasy, and `lib/core/app_theme.dart` uses the royal blue/navy/emerald/light/gold palette.

All data comes from Supabase reads. No placeholder pharmacies, products, prices or offers were added.

## Verification status

Flutter analyze/build is **not available locally** because no Dart/Flutter toolchain is installed in this environment. It was verified through GitHub Actions after the marketplace work:

- `Analyze Report #54`: passed with `No issues found!` on commit `24b0522` (`https://github.com/programmingehab34-dot/Pharmacy-/actions/runs/50318610330`).
- `Build Al-Ola Pharmacy APK #53`: passed on commit `24b0522` (`https://github.com/programmingehab34-dot/Pharmacy-/actions/runs/50318610590`). The signed arm64 APK was downloaded and its SHA-256 matches the release notes: `b756bdf34185db80617c40272326fb942701454a97f6096f273a7cf025d952fc`.
- The stable direct APK link is `https://github.com/programmingehab34-dot/Pharmacy-/releases/download/latest-build/app-arm64-v8a-release.apk`.

The marketplace has **not** been exercised against live Supabase; that remains `awaiting external configuration` / `unverified`.

## Required follow-up

1. Run `flutter analyze` and widget/unit tests on CI.
2. Verify the new marketplace screen against a staging Supabase project with at least two approved tenants.
3. Confirm a mixed-pharmacy cart is rejected by `checkout` and that cancellation/stock restoration still work.
