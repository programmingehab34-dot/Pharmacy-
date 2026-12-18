# Phase 04 — Authentication and provisioning

## React workspace

`admin-web/src/auth/AuthProvider.tsx` now loads one access context:

1. profile (`profiles` row for the Supabase auth user);
2. active pharmacy memberships (`pharmacy_members`, status `active`);
3. platform roles (`platform_admins`, `is_active = true`).

The active pharmacy is selected from persisted local state, validated against the user's memberships, and written to `admin-web/src/lib/tenant.ts`. Every tenant-scoped API call reads that value via `requireActivePharmacyId()`. React Query keys include the active pharmacy so switching tenants cannot show stale data.

Guards are split:

- `PharmacyRoute` requires an active membership;
- `PlatformRoute` requires an active platform-admin role.

`profile.role === 'admin'` is no longer used as an authorization source. It remains a legacy profile field only.

## Username login and owner provisioning

Implemented (code only, not deployed) in `supabase/functions/pharmeasy-auth/index.ts`:

- `POST /login`: resolves a normalized username to an internal email, verifies the password through Supabase Auth, applies hashed-IP+username rate limiting via `reserve_username_login_attempt`, and returns sanitized session tokens plus a profile without email.
- `POST /provision-owner`: verifies the caller's JWT and platform-admin role, creates an auth user with a server-generated internal email, creates the owner profile, then calls `create_pharmacy` with the caller's JWT so the database sees the real platform administrator. Cleanup is attempted if pharmacy creation fails.

Required server-only secrets: `SUPABASE_URL`, `SUPABASE_SERVICE_ROLE_KEY`, `SUPABASE_ANON_KEY`. These are **not** present in Flutter or React source.

## Status

- Implemented: yes.
- Deployed: no.
- Tested: no. Requires Edge Function deployment and Supabase Auth configuration.
- Email delivery of credentials: not implemented; document as external configuration. Returning a temporary password to the platform admin is not performed by the function.
