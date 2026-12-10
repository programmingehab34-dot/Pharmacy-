import { useEffect, useRef, useState } from 'react';
import { useQueryClient } from '@tanstack/react-query';
import { useToast } from '../components/Toast';
import { supabase } from '../lib/supabase';

/**
 * Subscribes the dashboard to Supabase Realtime so new orders and customer
 * activity appear without a manual refresh.
 */
export function useAdminRealtime(enabled: boolean): boolean {
  const queryClient = useQueryClient();
  const toast = useToast();
  const toastRef = useRef(toast);
  const [connected, setConnected] = useState(false);

  useEffect(() => {
    toastRef.current = toast;
  }, [toast]);

  useEffect(() => {
    if (!enabled) {
      setConnected(false);
      return;
    }

    const invalidate = (keys: string[][]) => {
      for (const queryKey of keys) {
        void queryClient.invalidateQueries({ queryKey });
      }
    };

    const channel = supabase
      .channel('admin-live')
      .on(
        'postgres_changes',
        { event: '*', schema: 'public', table: 'orders' },
        (payload) => {
          invalidate([
            ['orders'],
            ['order'],
            ['dashboard'],
            ['reports'],
            ['customers'],
            ['customer'],
          ]);

          if (payload.eventType === 'INSERT') {
            const id = (payload.new as { id?: number }).id;
            toastRef.current.info(
              id ? `طلب جديد #${id} وصل الآن` : 'طلب جديد وصل الآن',
            );
          }
        },
      )
      .on(
        'postgres_changes',
        { event: '*', schema: 'public', table: 'products' },
        () => invalidate([['products'], ['dashboard']]),
      )
      .on(
        'postgres_changes',
        { event: '*', schema: 'public', table: 'consultations' },
        () => invalidate([['consultations'], ['dashboard']]),
      )
      .on(
        'postgres_changes',
        { event: '*', schema: 'public', table: 'consultation_messages' },
        () =>
          invalidate([['consultation-messages'], ['consultations']]),
      )
      .on(
        'postgres_changes',
        { event: '*', schema: 'public', table: 'prescriptions' },
        () => invalidate([['prescriptions'], ['dashboard']]),
      )
      .on(
        'postgres_changes',
        { event: '*', schema: 'public', table: 'support_tickets' },
        () => invalidate([['support-tickets'], ['dashboard']]),
      )
      .subscribe((status) => {
        setConnected(status === 'SUBSCRIBED');
      });

    return () => {
      setConnected(false);
      void supabase.removeChannel(channel);
    };
  }, [enabled, queryClient]);

  return connected;
}
