// Pharmeasy secure username login + pharmacy owner provisioning.
//
// Deploy with:
//   supabase functions deploy pharmeasy-auth
//
// Required Edge Function secrets (never place these in Flutter/React apps):
//   SUPABASE_URL
//   SUPABASE_SERVICE_ROLE_KEY
//
// Apply supabase/phase13_username_auth.sql before deploying.

import { createClient, type SupabaseClient } from 'https://esm.sh/@supabase/supabase-js@2.47.10';

const corsHeaders = {
  'Access-Control-Allow-Origin': '*',
  'Access-Control-Allow-Headers':
    'authorization, x-client-info, apikey, content-type',
  'Access-Control-Allow-Methods': 'POST, OPTIONS',
};

const json = (body: unknown, status = 200): Response =>
  new Response(JSON.stringify(body), {
    status,
    headers: { ...corsHeaders, 'Content-Type': 'application/json' },
  });

const GENERIC_LOGIN_ERROR = 'بيانات الدخول غير صحيحة.';

function normalizeUsername(value: unknown): string | null {
  if (typeof value !== 'string') return null;
  const username = value.trim().toLowerCase();
  return /^[a-z0-9._-]{3,32}$/.test(username) ? username : null;
}

function safeString(value: unknown, max = 200): string | null {
  if (typeof value !== 'string') return null;
  const trimmed = value.trim();
  return trimmed.length > 0 && trimmed.length <= max ? trimmed : null;
}

function clientIp(req: Request): string {
  const forwarded = req.headers.get('x-forwarded-for');
  if (forwarded) return forwarded.split(',')[0].trim();
  return req.headers.get('x-real-ip') ?? 'unknown';
}

async function hashKey(value: string): Promise<string> {
  const bytes = new TextEncoder().encode(value);
  const digest = await crypto.subtle.digest('SHA-256', bytes);
  return Array.from(new Uint8Array(digest))
    .map((byte) => byte.toString(16).padStart(2, '0'))
    .join('');
}

function adminClient(): SupabaseClient {
  const url = Deno.env.get('SUPABASE_URL');
  const key = Deno.env.get('SUPABASE_SERVICE_ROLE_KEY');
  if (!url || !key) {
    throw new Error('SERVER_CONFIG_MISSING');
  }
  return createClient(url, key, {
    auth: { persistSession: false, autoRefreshToken: false },
  });
}

function callerClient(req: Request): SupabaseClient {
  const url = Deno.env.get('SUPABASE_URL');
  const anonKey = Deno.env.get('SUPABASE_ANON_KEY');
  const authorization = req.headers.get('Authorization');
  if (!url || !anonKey || !authorization) {
    throw new Error('AUTH_REQUIRED');
  }
  return createClient(url, anonKey, {
    global: { headers: { Authorization: authorization } },
    auth: { persistSession: false, autoRefreshToken: false },
  });
}

async function handleLogin(req: Request, supabase: SupabaseClient): Promise<Response> {
  const body = (await req.json().catch(() => null)) as Record<string, unknown> | null;
  const username = normalizeUsername(body?.username);
  const password = typeof body?.password === 'string' ? body.password : '';

  if (!username || password.length < 1) {
    return json({ error: GENERIC_LOGIN_ERROR }, 400);
  }

  const bucketKey = await hashKey(`login:${clientIp(req)}:${username}`);
  const { data: allowed, error: limitError } = await supabase.rpc(
    'reserve_username_login_attempt',
    {
      p_bucket_key: bucketKey,
      p_max_attempts: 8,
      p_window_seconds: 900,
    },
  );
  if (limitError || allowed !== true) {
    return json({ error: 'محاولات دخول كثيرة. حاول مرة أخرى لاحقاً.' }, 429);
  }

  const { data: profile, error: profileError } = await supabase
    .from('profiles')
    .select('id,auth_id,name,email,role,account_status,username,preferred_language')
    .eq('username', username)
    .maybeSingle();

  if (profileError || !profile || profile.account_status !== 'active') {
    return json({ error: GENERIC_LOGIN_ERROR }, 401);
  }

  const { data: authData, error: authError } =
    await supabase.auth.signInWithPassword({
      email: String(profile.email),
      password,
    });

  if (authError || !authData.session) {
    return json({ error: GENERIC_LOGIN_ERROR }, 401);
  }

  await supabase.rpc('clear_username_login_attempt', { p_bucket_key: bucketKey });

  // The email and auth user object are intentionally not returned.
  return json({
    access_token: authData.session.access_token,
    refresh_token: authData.session.refresh_token,
    expires_at: authData.session.expires_at,
    token_type: authData.session.token_type ?? 'bearer',
    profile: {
      id: profile.id,
      name: profile.name,
      role: profile.role,
      username: profile.username,
      preferred_language: profile.preferred_language ?? 'ar',
    },
  });
}

async function verifyPlatformAdmin(
  supabase: SupabaseClient,
  req: Request,
): Promise<{ ok: true; profileId: number } | { ok: false; status: number }> {
  let userClient: SupabaseClient;
  try {
    userClient = callerClient(req);
  } catch {
    return { ok: false, status: 401 };
  }

  const { data: userData, error: userError } = await userClient.auth.getUser();
  if (userError || !userData.user) return { ok: false, status: 401 };

  const { data: profile } = await supabase
    .from('profiles')
    .select('id')
    .eq('auth_id', userData.user.id)
    .maybeSingle();
  if (!profile) return { ok: false, status: 403 };

  const { data: adminRoles } = await supabase
    .from('platform_admins')
    .select('role')
    .eq('profile_id', profile.id)
    .eq('is_active', true);

  const allowed = (adminRoles ?? []).some(
    (row) => row.role === 'platform_admin' || row.role === 'super_admin',
  );
  return allowed
    ? { ok: true, profileId: profile.id }
    : { ok: false, status: 403 };
}

async function handleProvision(
  req: Request,
  supabase: SupabaseClient,
): Promise<Response> {
  const admin = await verifyPlatformAdmin(supabase, req);
  if (!admin.ok) {
    return json({ error: 'غير مصرح لك بتنفيذ هذا الإجراء.' }, admin.status);
  }

  const body = (await req.json().catch(() => null)) as Record<string, unknown> | null;
  const username = normalizeUsername(body?.username);
  const password = typeof body?.password === 'string' ? body.password : '';
  const fullName = safeString(body?.full_name, 120);
  const pharmacyName = safeString(body?.pharmacy_name, 160);
  const slug = safeString(body?.slug, 80)?.toLowerCase() ?? null;
  const phone = safeString(body?.phone, 40);
  const address = safeString(body?.address_text, 300) ?? '';
  const email = safeString(body?.email, 160);

  if (
    !username ||
    password.length < 12 ||
    !fullName ||
    !pharmacyName ||
    !slug ||
    !/^[a-z0-9]+(?:-[a-z0-9]+)*$/.test(slug)
  ) {
    return json(
      {
        error:
          'بيانات غير صالحة: اسم مستخدم 3-32 حرفاً، كلمة مرور 12 حرفاً على الأقل، واسم ومعرّف صيدلية صالحان.',
      },
      400,
    );
  }

  const { data: existing } = await supabase
    .from('profiles')
    .select('id')
    .eq('username', username)
    .maybeSingle();
  if (existing) {
    return json({ error: 'اسم المستخدم مستخدم بالفعل.' }, 409);
  }

  // Internal-only identity. It is never returned to clients.
  const internalEmail = `${username}@owner.pharmeasy.internal`;
  const { data: createdUser, error: createError } =
    await supabase.auth.admin.createUser({
      email: internalEmail,
      password,
      email_confirm: true,
      user_metadata: { pharmeasy_username: username, full_name: fullName },
    });
  if (createError || !createdUser.user) {
    return json({ error: 'تعذّر إنشاء حساب المالك.' }, 400);
  }

  const { data: ownerProfile, error: profileError } = await supabase
    .from('profiles')
    .insert({
      auth_id: createdUser.user.id,
      name: fullName,
      email: internalEmail,
      phone,
      role: 'admin',
      account_status: 'active',
      username,
    })
    .select('id')
    .single();

  if (profileError || !ownerProfile) {
    await supabase.auth.admin.deleteUser(createdUser.user.id);
    return json({ error: 'تعذّر إنشاء ملف المالك.' }, 400);
  }

  // The caller's JWT is used here so create_pharmacy() sees the real
  // platform administrator via auth.uid(). The service-role client is used
  // only for auth user provisioning and cleanup.
  let pharmacyId: number | null = null;
  try {
    const { data, error } = await callerClient(req).rpc('create_pharmacy', {
      p_slug: slug,
      p_name: pharmacyName,
      p_owner_profile_id: ownerProfile.id,
      p_email: email ?? null,
      p_phone: phone ?? null,
      p_address_text: address,
      p_city_id: null,
      p_district_id: null,
    });
    if (error || data == null) throw error ?? new Error('CREATE_PHARMACY_FAILED');
    pharmacyId = Number(data);
  } catch {
    await supabase.from('profiles').delete().eq('id', ownerProfile.id);
    await supabase.auth.admin.deleteUser(createdUser.user.id);
    return json({ error: 'تعذّر إنشاء الصيدلية. لم يتم إنشاء حسابات ناقصة.' }, 400);
  }

  // No email or temporary password in the response.
  return json(
    {
      pharmacy_id: pharmacyId,
      owner_profile_id: ownerProfile.id,
      username,
      requires_password_change: true,
    },
    201,
  );
}

Deno.serve(async (req) => {
  if (req.method === 'OPTIONS') {
    return new Response('ok', { headers: corsHeaders });
  }
  if (req.method !== 'POST') {
    return json({ error: 'METHOD_NOT_ALLOWED' }, 405);
  }

  let supabase: SupabaseClient;
  try {
    supabase = adminClient();
  } catch {
    return json({ error: 'SERVER_CONFIG_MISSING' }, 500);
  }

  const url = new URL(req.url);
  const action = url.pathname.split('/').filter(Boolean).pop();

  try {
    if (action === 'login') return await handleLogin(req, supabase);
    if (action === 'provision-owner') return await handleProvision(req, supabase);
    return json({ error: 'UNKNOWN_ACTION' }, 404);
  } catch (error) {
    // Do not leak database/auth internals to clients.
    console.error('[pharmeasy-auth]', error instanceof Error ? error.message : error);
    return json({ error: 'تعذّر إكمال الطلب.' }, 500);
  }
});
