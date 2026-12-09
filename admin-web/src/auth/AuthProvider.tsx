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
import { fetchProfile } from '../lib/api';
import type { Profile } from '../lib/types';

interface AuthContextValue {
  session: Session | null;
  profile: Profile | null;
  loading: boolean;
  profileError: string | null;
  isAdmin: boolean;
  signIn: (email: string, password: string) => Promise<Profile>;
  signOut: () => Promise<void>;
  refreshProfile: () => Promise<void>;
}

const AuthContext = createContext<AuthContextValue | null>(null);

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
  const [profile, setProfile] = useState<Profile | null>(null);
  const [loading, setLoading] = useState(true);
  const [profileError, setProfileError] = useState<string | null>(null);
  const mounted = useRef(true);
  const profileRef = useRef<Profile | null>(null);

  useEffect(() => {
    profileRef.current = profile;
  }, [profile]);

  const loadProfile = useCallback(async (authId: string) => {
    setProfileError(null);
    try {
      const nextProfile = await fetchProfile(authId);
      if (!mounted.current) return nextProfile;
      setProfile(nextProfile);
      if (!nextProfile) {
        setProfileError(
          'لم يتم العثور على ملف شخصي مرتبط بهذا الحساب. تواصل مع مالك الصيدلية.',
        );
      }
      return nextProfile;
    } catch (error) {
      if (!mounted.current) return null;
      const message =
        error instanceof Error
          ? error.message
          : 'تعذّر تحميل بيانات الحساب.';
      setProfileError(message);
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
          void loadProfile(data.session.user.id).finally(() => {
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
          if (!profileRef.current) setLoading(true);
          void loadProfile(nextSession.user.id).finally(() => {
            if (mounted.current) setLoading(false);
          });
        } else {
          setProfile(null);
          setProfileError(null);
          setLoading(false);
        }
      },
    );

    return () => {
      mounted.current = false;
      listener.subscription.unsubscribe();
    };
  }, [loadProfile]);

  const signIn = useCallback(
    async (email: string, password: string) => {
      const { data, error } = await supabase.auth.signInWithPassword({
        email: email.trim(),
        password,
      });

      if (error) throw new Error(authErrorMessage(error.message));
      if (!data.user) throw new Error('تعذّر تسجيل الدخول. أعد المحاولة.');

      const nextProfile = await loadProfile(data.user.id);
      if (!nextProfile) {
        throw new Error(
          'تم تسجيل الدخول، لكن لا يوجد ملف شخصي لهذا الحساب. تواصل مع مالك الصيدلية.',
        );
      }
      setSession(data.session);
      return nextProfile;
    },
    [loadProfile],
  );

  const signOut = useCallback(async () => {
    await supabase.auth.signOut();
    setSession(null);
    setProfile(null);
    setProfileError(null);
  }, []);

  const refreshProfile = useCallback(async () => {
    const current = session?.user;
    if (!current) return;
    await loadProfile(current.id);
  }, [loadProfile, session?.user]);

  const value = useMemo<AuthContextValue>(
    () => ({
      session,
      profile,
      loading,
      profileError,
      isAdmin: profile?.role === 'admin',
      signIn,
      signOut,
      refreshProfile,
    }),
    [
      session,
      profile,
      loading,
      profileError,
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
