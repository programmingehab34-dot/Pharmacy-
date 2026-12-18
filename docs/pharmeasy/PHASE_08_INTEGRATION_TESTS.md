# Phase 08 — Integration and QA

## Executed

| Check | Environment | Command | Result |
| --- | --- | --- | --- |
| SQL syntax | local Python + `pglast` | parse all `supabase/phase*.sql` | passed, including phase 13 |
| RLS/RPC regression | PGlite 0.6.3 | `cd supabase/tests && npm test` | `ALL TESTS PASSED` |
| React typecheck + production build | local Node | `npm run build --prefix admin-web` | passed |
| Flutter analyze | GitHub Actions (Phase 6 evidence) | `flutter analyze` | passed in run `49129660361` |
| Flutter Android APK | GitHub Actions (Phase 6 evidence) | `flutter build apk` | passed in run `49129660504` |

## PGlite coverage highlights

Legacy backfill, two-tenant RLS isolation, customer isolation, platform access, privilege-escalation denial, direct-update denial, Storage isolation, public marketplace reads, checkout/stock/movements/idempotency, cancellation lock and stock restoration, lifecycle, ownership transfer, migration re-run idempotency, address visibility, support reply and consultation status RPC.

## Not executed here

- Real Supabase authenticated session tests.
- Real Storage signed URL/authorization tests.
- Real Realtime subscription authorization tests.
- Concurrent two-user checkout against a live database.
- Real-device microphone recording and playback.
- Flutter analyze/build after the current uncommitted React/SQL work (the Flutter code was not changed in this session).

These are classified as `awaiting external configuration` or `unverified`, not passed.
