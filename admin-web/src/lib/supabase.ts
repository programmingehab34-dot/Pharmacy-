import { createClient } from '@supabase/supabase-js';

const supabaseUrl =
  import.meta.env.VITE_SUPABASE_URL ??
  'https://haytbsjzsnbjtdgnyxag.supabase.co';

// This is the publishable (anon) key. It is safe to ship in a browser app:
// every table is protected by Row Level Security. Never use service_role here.
const supabaseKey =
  import.meta.env.VITE_SUPABASE_ANON_KEY ??
  'sb_publishable_xhtXGB8JNfNVlT0DBiHkCg_JddClNsp';

export const supabase = createClient(supabaseUrl, supabaseKey, {
  auth: {
    persistSession: true,
    autoRefreshToken: true,
    detectSessionInUrl: true,
  },
});

export function isPermissionError(error: unknown): boolean {
  if (!error || typeof error !== 'object') return false;
  const e = error as { code?: string; message?: string; status?: number };
  return (
    e.code === '42501' ||
    e.status === 403 ||
    /permission denied|row-level security|violates row-level security/i.test(
      e.message ?? '',
    )
  );
}
