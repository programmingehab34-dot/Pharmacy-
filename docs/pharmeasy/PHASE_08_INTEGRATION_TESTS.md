# Phase 08 — Integration and QA

## Executed

| Check | Environment | Command | Result |
| --- | --- | --- | --- |
| SQL syntax | local Python + `pglast` | parse all `supabase/phase*.sql` | passed, including phase 13 |
| RLS/RPC regression | PGlite 0.6.3 | `cd supabase/tests && npm test` | `ALL TESTS PASSED` |
| React typecheck + production build | local Node | `npm run build --prefix admin-web` | passed |
| Flutter analyze | GitHub Actions (current code) | `flutter analyze` | passed with `No issues found!` in run `50318610330` (Analyze Report #54, commit `24b0522`) |
| Flutter Android APK | GitHub Actions (current code) | `flutter build apk` | passed in run `50318610590` (Build APK #53, commit `24b0522`); signed arm64 SHA-256 `b756bdf34185db80617c40272326fb942701454a97f6096f273a7cf025d952fc` |

## PGlite coverage highlights

Legacy backfill, two-tenant RLS isolation, customer isolation, platform access, privilege-escalation denial, direct-update denial, Storage isolation, public marketplace reads, checkout/stock/movements/idempotency, cancellation lock and stock restoration, lifecycle, ownership transfer, migration re-run idempotency, address visibility, support reply and consultation status RPC.

## Not executed here

- Real Supabase authenticated session tests.
- Real Storage signed URL/authorization tests.
- Real Realtime subscription authorization tests.
- Concurrent two-user checkout against a live database.
- Real-device microphone recording and playback.
- Flutter marketplace behavior against a live Supabase project.

These are classified as `awaiting external configuration` or `unverified`, not passed. GitHub Actions analysis/build results above are `automated-tested`; they do not replace live Supabase or real-device verification.
