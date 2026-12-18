import { useCallback, useEffect, useRef, useState } from 'react';
import { useQueryClient } from '@tanstack/react-query';
import { useToast } from '../components/Toast';
import {
  fetchAdminCounts,
  fetchAdminNotifications,
  markAdminNotificationRead,
  markAdminNotificationsRead,
} from '../lib/api';
import { useAuth } from '../auth/AuthProvider';
import { supabase } from '../lib/supabase';
import {
  EMPTY_ADMIN_COUNTS,
  type AdminCounts,
  type AdminNotification,
} from '../lib/types';

const MUTE_KEY = 'pharmeasy-admin-notifications-muted-v2';
const MAX_NOTIFICATIONS = 40;

export interface AdminLiveState {
  connected: boolean;
  counts: AdminCounts;
  notifications: AdminNotification[];
  unreadNotifications: number;
  muted: boolean;
  toggleMuted: () => void;
  markAllRead: () => Promise<void>;
  markRead: (id: number) => Promise<void>;
  refresh: () => Promise<void>;
}

/**
 * اشتراك واحد للوحة كاملة:
 * - يبقي استعلامات React Query محدثة (طلبات، استشارات، رسائل…).
 * - يجلب عدادات RPC مرة واحدة ويحدّثها عند كل حدث.
 * - يستقبل admin_notifications ويعرضها في المركز مع صوت هادئ.
 *
 * لا يكرر الاشتراك: الصفحات لا تنشئ قنوات Realtime خاصة بها.
 */
export function useAdminRealtime(
  enabled: boolean,
  mode: 'pharmacy' | 'platform' = 'pharmacy',
): AdminLiveState {
  const queryClient = useQueryClient();
  const { activePharmacyId } = useAuth();
  const toast = useToast();
  const toastRef = useRef(toast);
  const [connected, setConnected] = useState(false);
  const [counts, setCounts] = useState<AdminCounts>(EMPTY_ADMIN_COUNTS);
  const [notifications, setNotifications] = useState<AdminNotification[]>([]);
  const [notificationsSupported, setNotificationsSupported] = useState(false);
  const [muted, setMuted] = useState(() => {
    try {
      return window.localStorage.getItem(MUTE_KEY) === '1';
    } catch {
      return false;
    }
  });

  const notificationsRef = useRef<AdminNotification[]>([]);
  const mutedRef = useRef(muted);
  const seenRef = useRef<Set<number>>(new Set());
  const notificationsReadyRef = useRef(false);
  const subscribedAtRef = useRef(0);
  const countsTimerRef = useRef<number | null>(null);
  const audioContextRef = useRef<AudioContext | null>(null);

  useEffect(() => {
    toastRef.current = toast;
  }, [toast]);

  useEffect(() => {
    notificationsRef.current = notifications;
  }, [notifications]);

  useEffect(() => {
    mutedRef.current = muted;
    try {
      window.localStorage.setItem(MUTE_KEY, muted ? '1' : '0');
    } catch {
      // المتصفح قد يمنع التخزين في الوضع الخاص؛ لا نعطّل الإشعارات.
    }
  }, [muted]);

  const mountedRef = useRef(true);
  useEffect(() => {
    mountedRef.current = true;
    return () => {
      mountedRef.current = false;
    };
  }, []);

  const refreshCounts = useCallback(async () => {
    if (mode !== 'pharmacy' || !activePharmacyId) return;
    try {
      const next = await fetchAdminCounts(activePharmacyId);
      if (mountedRef.current) setCounts(next);
    } catch {
      // لا نعطل الواجهة إذا لم يُشغّل ترحيل العدادات بعد.
    }
  }, [activePharmacyId, mode]);

  const scheduleCounts = useCallback(() => {
    if (countsTimerRef.current) window.clearTimeout(countsTimerRef.current);
    countsTimerRef.current = window.setTimeout(() => {
      countsTimerRef.current = null;
      void refreshCounts();
    }, 350);
  }, [refreshCounts]);

  const loadNotifications = useCallback(async () => {
    try {
      const rows = await fetchAdminNotifications(MAX_NOTIFICATIONS, mode);
      notificationsReadyRef.current = true;
      setNotificationsSupported(true);
      for (const row of rows) seenRef.current.add(row.id);
      setNotifications((current) => {
        const byId = new Map<number, AdminNotification>();
        for (const row of rows) byId.set(row.id, row);
        for (const row of current) {
          if (!byId.has(row.id)) byId.set(row.id, row);
        }
        return Array.from(byId.values())
          .sort(
            (a, b) =>
              new Date(b.created_at).getTime() -
              new Date(a.created_at).getTime(),
          )
          .slice(0, MAX_NOTIFICATIONS);
      });
    } catch {
      // الجدول غير موجود بعد: نعتمد على أحداث الطلبات والعدادات فقط.
      notificationsReadyRef.current = false;
      setNotificationsSupported(false);
    }
  }, [mode]);

  const unlockAudio = useCallback(() => {
    try {
      if (audioContextRef.current) {
        void audioContextRef.current.resume();
        return;
      }
      const Ctor =
        window.AudioContext ||
        (window as unknown as { webkitAudioContext?: typeof AudioContext })
          .webkitAudioContext;
      if (!Ctor) return;
      audioContextRef.current = new Ctor();
    } catch {
      // الصوت اختياري؛ الكتم لا يمنع بقية الإشعارات.
    }
  }, []);

  useEffect(() => {
    const handler = () => unlockAudio();
    window.addEventListener('pointerdown', handler, { once: true });
    window.addEventListener('keydown', handler, { once: true });
    return () => {
      window.removeEventListener('pointerdown', handler);
      window.removeEventListener('keydown', handler);
    };
  }, [unlockAudio]);

  /** نغمة قصيرة هادئة (نوتتان) بلا ملفات صوتية خارجية. */
  const playChime = useCallback(() => {
    if (mutedRef.current) return;
    const context = audioContextRef.current;
    if (!context) return;
    if (document.visibilityState !== 'visible') return;
    void context.resume();
    const start = context.currentTime;
    [880, 1174.66].forEach((frequency, index) => {
      const oscillator = context.createOscillator();
      const gain = context.createGain();
      oscillator.type = 'sine';
      oscillator.frequency.value = frequency;
      const at = start + index * 0.14;
      gain.gain.setValueAtTime(0.0001, at);
      gain.gain.exponentialRampToValueAtTime(0.06, at + 0.025);
      gain.gain.exponentialRampToValueAtTime(0.0001, at + 0.42);
      oscillator.connect(gain);
      gain.connect(context.destination);
      oscillator.start(at);
      oscillator.stop(at + 0.45);
    });
  }, []);

  const toggleMuted = useCallback(() => {
    setMuted((value) => {
      const next = !value;
      if (!next) unlockAudio();
      return next;
    });
  }, [unlockAudio]);

  const markAllRead = useCallback(async () => {
    setNotifications((current) => {
      const next = current.map((row) =>
        row.is_read ? row : { ...row, is_read: true },
      );
      notificationsRef.current = next;
      return next;
    });
    setCounts((current) => ({ ...current, unread_notifications: 0 }));
    try {
      await markAdminNotificationsRead(undefined, mode);
    } catch (error) {
      toastRef.current.error(
        error instanceof Error
          ? error.message
          : 'تعذّر تعليم الإشعارات كمقروءة.',
      );
    }
    void refreshCounts();
  }, [mode, refreshCounts]);

  const markRead = useCallback(
    async (id: number) => {
      const target = notificationsRef.current.find((row) => row.id === id);
      if (target && !target.is_read) {
        setCounts((current) => ({
          ...current,
          unread_notifications: Math.max(
            0,
            current.unread_notifications - 1,
          ),
        }));
      }
      setNotifications((current) => {
        const next = current.map((row) =>
          row.id === id ? { ...row, is_read: true } : row,
        );
        notificationsRef.current = next;
        return next;
      });
      try {
        await markAdminNotificationRead(id, mode);
      } catch {
        // نعيد المزامنة من الخادم عند فشل التحديث المتفائل.
      }
      void refreshCounts();
    },
    [mode, refreshCounts],
  );

  useEffect(() => {
    seenRef.current.clear();
    notificationsRef.current = [];
    setNotifications([]);
    notificationsReadyRef.current = false;
  }, [activePharmacyId, mode]);

  useEffect(() => {
    if (!enabled) {
      setNotificationsSupported(false);
      return;
    }
    // تحميل أولي لمعرفة إن كان جدول admin_notifications متاحاً.
    void loadNotifications();
  }, [enabled, loadNotifications]);

  useEffect(() => {
    if (!enabled) {
      setConnected(false);
      setCounts(EMPTY_ADMIN_COUNTS);
      setNotifications([]);
      notificationsRef.current = [];
      seenRef.current.clear();
      notificationsReadyRef.current = false;
      return;
    }

    void refreshCounts();

    const countsInterval = window.setInterval(() => {
      void refreshCounts();
    }, 60_000);

    const invalidate = (keys: string[][]) => {
      for (const queryKey of keys) {
        void queryClient.invalidateQueries({ queryKey });
      }
    };

    const tenantFilter =
      mode === 'pharmacy' && activePharmacyId
        ? { filter: `pharmacy_id=eq.${activePharmacyId}` }
        : {};
    const scoped = (table: string) => ({
      event: '*' as const,
      schema: 'public',
      table,
      ...tenantFilter,
    });

    const channel = supabase
      .channel(`admin-live-${mode}-${activePharmacyId ?? 'all'}`)
      .on(
        'postgres_changes',
        scoped('orders'),
        (payload) => {
          invalidate([
            ['orders'],
            ['order'],
            ['dashboard'],
            ['reports'],
            ['customers'],
            ['customer'],
          ]);
          scheduleCounts();
          if (
            payload.eventType === 'INSERT' &&
            !notificationsReadyRef.current
          ) {
            // رجوع لطيف عندما لم يُشغّل ملف المرحلة السادسة بعد.
            const id = (payload.new as { id?: number }).id;
            toastRef.current.info(
              id ? `طلب جديد #${id} وصل الآن` : 'طلب جديد وصل الآن',
            );
          }
        },
      )
      .on(
        'postgres_changes',
        scoped('products'),
        () => {
          invalidate([['products'], ['dashboard']]);
          scheduleCounts();
        },
      )
      .on(
        'postgres_changes',
        scoped('consultations'),
        () => {
          invalidate([['consultations'], ['dashboard'], ['reports']]);
          scheduleCounts();
        },
      )
      .on(
        'postgres_changes',
        scoped('consultation_messages'),
        () => {
          invalidate([
            ['consultation-messages'],
            ['consultations'],
            ['dashboard'],
          ]);
          scheduleCounts();
        },
      )
      .on(
        'postgres_changes',
        scoped('prescriptions'),
        () => {
          invalidate([['prescriptions'], ['dashboard']]);
          scheduleCounts();
        },
      )
      .on(
        'postgres_changes',
        scoped('support_tickets'),
        () => {
          invalidate([['support-tickets'], ['dashboard']]);
          scheduleCounts();
        },
      );

    // لا نضيف اشتراك admin_notifications قبل التأكد من وجود الجدول،
    // حتى لا يفشل الاشتراك كله على قاعدة بيانات لم تُطبّق phase6 بعد.
    if (notificationsSupported) {
      channel.on(
        'postgres_changes',
        {
          event: 'INSERT',
          schema: 'public',
          table: 'admin_notifications',
          ...(mode === 'pharmacy' && activePharmacyId
            ? { filter: `pharmacy_id=eq.${activePharmacyId}` }
            : {}),
        },
        (payload) => {
          const row = payload.new as AdminNotification;
          if (!row || typeof row.id !== 'number') return;
          if (seenRef.current.has(row.id)) return;
          if ((row.scope ?? 'pharmacy') !== mode) return;
          if (
            mode === 'pharmacy' &&
            activePharmacyId &&
            row.pharmacy_id !== activePharmacyId
          ) {
            return;
          }
          seenRef.current.add(row.id);
          notificationsRef.current = [
            row,
            ...notificationsRef.current.filter((item) => item.id !== row.id),
          ].slice(0, MAX_NOTIFICATIONS);
          setNotifications(notificationsRef.current);
          setCounts((current) => ({
            ...current,
            unread_notifications: current.unread_notifications + 1,
          }));
          invalidate([
            ['orders'],
            ['order'],
            ['consultations'],
            ['consultation-messages'],
            ['prescriptions'],
            ['support-tickets'],
            ['dashboard'],
            ['reports'],
          ]);
          scheduleCounts();

          // لا صوت/توست لعناصر قديمة وصلت بعد إعادة اتصال.
          const created = new Date(row.created_at).getTime();
          const fresh =
            Number.isFinite(created) &&
            created >= subscribedAtRef.current - 5_000;
          if (fresh) {
            playChime();
            toastRef.current.info(row.title);
          }
        },
      );
    }

    channel.subscribe((status) => {
      const online = status === 'SUBSCRIBED';
      setConnected(online);
      if (online) {
        subscribedAtRef.current = Date.now();
        // إعادة المزامنة بعد انقطاع الشبكة دون نغمات للعناصر القديمة.
        void loadNotifications();
        void refreshCounts();
      }
    });

    return () => {
      window.clearInterval(countsInterval);
      if (countsTimerRef.current) {
        window.clearTimeout(countsTimerRef.current);
        countsTimerRef.current = null;
      }
      setConnected(false);
      void supabase.removeChannel(channel);
    };
  }, [
    enabled,
    activePharmacyId,
    mode,
    loadNotifications,
    notificationsSupported,
    playChime,
    queryClient,
    refreshCounts,
    scheduleCounts,
  ]);

  const unreadFromList = notifications.filter((row) => !row.is_read).length;

  return {
    connected,
    counts,
    notifications,
    unreadNotifications: Math.max(
      counts.unread_notifications,
      unreadFromList,
    ),
    muted,
    toggleMuted,
    markAllRead,
    markRead,
    refresh: refreshCounts,
  };
}
