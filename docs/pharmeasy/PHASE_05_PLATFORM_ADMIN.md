# Phase 05 — Central platform administration

## Implemented

Separate route tree under `/platform`, guarded by `PlatformRoute` and rendered by `admin-web/src/components/PlatformLayout.tsx`. It is not a hidden pharmacy menu and cannot be reached from a pharmacy membership alone.

Pages and their real data sources:

| Page | Data source |
| --- | --- |
| Dashboard | `platform_dashboard_counts()`, `pharmacies`, `audit_logs` |
| Pharmacies | `pharmacies`, `profiles`; actions via `create_pharmacy`, `review_pharmacy`, `suspend_pharmacy`, `reactivate_pharmacy`, `archive_pharmacy`, `transfer_pharmacy_ownership` |
| Users | `profiles` |
| Taxonomy | `categories`, `cities`, `districts` |
| Audit | `audit_logs` |
| Settings | `platform_settings` |

All lifecycle actions are server-authorized. The UI does not grant roles or modify `platform_admins` directly.

## Build evidence

Command: `npm run build --prefix admin-web`

Result: passed (`tsc --noEmit && vite build`, 2316 modules transformed).

## Not yet verified

No authenticated browser walkthrough was possible without test accounts and Supabase credentials. Platform write operations are therefore classified as implemented and build-verified, not manually verified.
