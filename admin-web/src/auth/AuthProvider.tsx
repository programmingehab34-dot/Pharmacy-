import {
  createContext,
  useCallback,
  useContext,
  useEffect,
  useMemo,
  useRef,
  useState,
  type ReactNode,
} from 'react';
import type { Session } from '@supabase/supabase-js';
import { supabase } from '../lib/supabase';
import { fetchAccessContext } from '../lib/api';
import { setActivePharmacyId } from '../lib/tenant';
import { canPermission } from '../lib/permissions';
import type {
  AccessContext,
  Pharmacy,
  PharmacyMembership,
  PlatformAdminRecord,
  Profile,
} from '../lib/types';

interface AuthContextValue {
  session: Session | null;
  profile: Profile | null;
  loading: boolean;
  profileError: string | null;
  memberships: PharmacyMembership[];
  activePharmacyId: number | null;
  activePharmacy: Pharmacy | null;
  activeMembership: PharmacyMembership | null;
  platformRoles: PlatformAdminRecord[];
  isPlatformAdmin: boolean;
  platformRole: string | null;
  /** True when the signed-in user may open a pharmacy workspace. */
  isAdmin: boolean;
  can: (permission: string) => boolean;
  isMemberOf: (pharmacyId: number) => boolean;
  switchPharmacy: (pharmacyId: number) => void;
  signIn: (email: string, password: string) => Promise<Profile>;
  signOut: () => Promise<void>;
  refreshProfile: () => Promise<void>;
}

const AuthContext = createContext<AuthContextValue | null>(null);

function activeKey(profileId: number): string {
  return `pharmeasy-active-pharmacy-${profileId}`;
}

function chooseActivePharmacy(
  context: AccessContext,
): { id: number | null; membership: PharmacyMembership | null } {
  const memberships = context.memberships.filter(
    (item) => item.status === 'active' && item.pharmacy?.status !== 'archived',
  );
  if (memberships.length === 0) return { id: null, membership: null };

  const stored = context.profile
    ? window.localStorage.getItem(activeKey(context.profile.id))
    : null;
  const storedId = stored ? Number(stored) : null;
  const selected =
    memberships.find((item) => item.pharmacy_id === storedId) ??
    memberships.find((item) => item.role === 'owner') ??
    memberships[0];

  return { id: selected.pharmacy_id, membership: selected };
}

function authErrorMessage(message: string): string {
  const text = message.toLowerCase();
  if (text.includes('invalid login credentials')) {
    return 'البريد الإلكتروني أو كلمة المرور غير صحيحة.';
  }
  if (text.includes('email not confirmed')) {
    return 'لم يتم تأكيد البريد الإلكتروني بعد. أكّد الحساب ثم أعد المحاولة.';
  }
  if (text.includes('too many requests') || text.includes('rate limit')) {
    return 'محاولات كثيرة جداً. انتظر قليلاً ثم أعد المحاولة.';
  }
  if (text.includes('failed to fetch') || text.includes('network')) {
    return 'تعذّر الاتصال بالخادم. تحقق من اتصال الإنترنت ثم أعد المحاولة.';
  }
  return message || 'تعذّر تسجيل الدخول.';
}

export function AuthProvider({ children }: { children: ReactNode }) {
  const [session, setSession] = useState<Session | null>(null);
  const [access, setAccess] = useState<AccessContext>({
    profile: null,
    memberships: [],
    platformRoles: [],
    activePharmacyId: null,
  });
  const [loading, setLoading] = useState(true);
  const [profileError, setProfileError] = useState<string | null>(null);
  const mounted = useRef(true);
  const accessRef = useRef(access);

  useEffect(() => {
    accessRef.current = access;
  }, [access]);

  const loadAccess = useCallback(async (authId: string) => {
    setProfileError(null);
    try {
      const context = await fetchAccessContext(authId);
      if (!mounted.current) return context;

      const selected = chooseActivePharmacy(context);
      setActivePharmacyId(selected.id);
      setAccess({ ...context, activePharmacyId: selected.id });

      if (!context.profile) {
        setProfileError(
          'لم يتم العثور على ملف شخصي مرتبط بهذا الحساب. تواصل مع مالك الصيدلية.',
        );
      }
      return context;
    } catch (error) {
      if (!mounted.current) {
        return { profile: null, memberships: [], platformRoles: [], activePharmacyId: null };
      }
      setActivePharmacyId(null);
      setAccess({
        profile: null,
        memberships: [],
        platformRoles: [],
        activePharmacyId: null,
      });
      setProfileError(
        error instanceof Error ? error.message : 'تعذّر تحميل بيانات الحساب.',
      );
      return null;
    }
  }, []);

  useEffect(() => {
    mounted.current = true;

    supabase.auth
      .getSession()
      .then(({ data }) => {
        if (!mounted.current) return;
        setSession(data.session);
        if (data.session?.user) {
          void loadAccess(data.session.user.id).finally(() => {
            if (mounted.current) setLoading(false);
          });
        } else {
          setLoading(false);
        }
      })
      .catch(() => {
        if (mounted.current) setLoading(false);
      });

    const { data: listener } = supabase.auth.onAuthStateChange(
      (_event, nextSession) => {
        if (!mounted.current) return;
        setSession(nextSession);

        if (nextSession?.user) {
          // Do not flash the full-screen loader on token refreshes.
          if (!accessRef.current.profile) setLoading(true);
          void loadAccess(nextSession.user.id).finally(() => {
            if (mounted.current) setLoading(false);
          });
        } else {
          setActivePharmacyId(null);
          setAccess({
            profile: null,
            memberships: [],
            platformRoles: [],
            activePharmacyId: null,
          });
          setProfileError(null);
          setLoading(false);
        }
      },
    );

    return () => {
      mounted.current = false;
      listener.subscription.unsubscribe();
    };
  }, [loadAccess]);

  const signIn = useCallback(
    async (email: string, password: string) => {
      const { data, error } = await supabase.auth.signInWithPassword({
        email: email.trim(),
        password,
      });

      if (error) throw new Error(authErrorMessage(error.message));
      if (!data.user) throw new Error('تعذّر تسجيل الدخول. أعد المحاولة.');

      const context = await loadAccess(data.user.id);
      if (!context?.profile) {
        throw new Error(
          'تم تسجيل الدخول، لكن لا يوجد ملف شخصي لهذا الحساب. تواصل مع مالك الصيدلية.',
        );
      }
      setSession(data.session);
      return context.profile;
    },
    [loadAccess],
  );

  const signOut = useCallback(async () => {
    await supabase.auth.signOut();
    setSession(null);
    setActivePharmacyId(null);
    setAccess({
      profile: null,
      memberships: [],
      platformRoles: [],
      activePharmacyId: null,
    });
    setProfileError(null);
  }, []);

  const refreshProfile = useCallback(async () => {
    const current = session?.user;
    if (!current) return;
    await loadAccess(current.id);
  }, [loadAccess, session?.user]);

  const switchPharmacy = useCallback((pharmacyId: number) => {
    const context = accessRef.current;
    const membership = context.memberships.find(
      (item) => item.pharmacy_id === pharmacyId && item.status === 'active',
    );
    if (!membership) return;
    setActivePharmacyId(pharmacyId);
    setAccess((current) => ({ ...current, activePharmacyId: pharmacyId }));
    if (context.profile) {
      try {
        window.localStorage.setItem(activeKey(context.profile.id), String(pharmacyId));
      } catch {
        // Storage may be unavailable in private browsing; selection still works.
      }
    }
  }, []);

  const activeMembership = useMemo(
    () =>
      access.memberships.find(
        (item) =>
          item.pharmacy_id === access.activePharmacyId &&
          item.status === 'active',
      ) ?? null,
    [access.activePharmacyId, access.memberships],
  );

  const activePharmacy = activeMembership?.pharmacy ?? null;
  const platformRoles = access.platformRoles;
  const isPlatformAdmin = platformRoles.some(
    (role) => role.role === 'platform_admin' || role.role === 'super_admin',
  );
  const platformRole =
    platformRoles.find((role) => role.role === 'super_admin')?.role ??
    platformRoles.find((role) => role.role === 'platform_admin')?.role ??
    platformRoles[0]?.role ??
    null;

  const can = useCallback(
    (permission: string) => canPermission(activeMembership, permission),
    [activeMembership],
  );

  const isMemberOf = useCallback(
    (pharmacyId: number) =>
      access.memberships.some(
        (item) => item.pharmacy_id === pharmacyId && item.status === 'active',
      ),
    [access.memberships],
  );

  const value = useMemo<AuthContextValue>(
    () => ({
      session,
      profile: access.profile,
      loading,
      profileError,
      memberships: access.memberships,
      activePharmacyId: access.activePharmacyId,
      activePharmacy,
      activeMembership,
      platformRoles,
      isPlatformAdmin,
      platformRole,
      isAdmin: Boolean(activeMembership || isPlatformAdmin),
      can,
      isMemberOf,
      switchPharmacy,
      signIn,
      signOut,
      refreshProfile,
    }),
    [
      session,
      access.profile,
      access.memberships,
      access.activePharmacyId,
      loading,
      profileError,
      activePharmacy,
      activeMembership,
      platformRoles,
      isPlatformAdmin,
      platformRole,
      can,
      isMemberOf,
      switchPharmacy,
      signIn,
      signOut,
      refreshProfile,
    ],
  );

  return <AuthContext.Provider value={value}>{children}</AuthContext.Provider>;
}

export function useAuth(): AuthContextValue {
  const context = useContext(AuthContext);
  if (!context) {
    throw new Error('useAuth must be used inside AuthProvider');
  }
  return context;
}
