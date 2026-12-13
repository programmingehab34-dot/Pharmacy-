import { useEffect, useRef, useState } from 'react';
import { useNavigate } from 'react-router-dom';
import {
  AlertTriangle,
  Bell,
  CheckCheck,
  FileText,
  Headphones,
  MessageSquare,
  Mic,
  ShoppingBag,
  Volume2,
  VolumeX,
  Stethoscope,
} from 'lucide-react';
import { formatRelative } from '../lib/format';
import type { AdminNotification } from '../lib/types';
import type { AdminLiveState } from '../hooks/useAdminRealtime';

const KIND_ICONS = {
  order: ShoppingBag,
  consultation: Stethoscope,
  message: MessageSquare,
  audio: Mic,
  notification: FileText,
  intervention: AlertTriangle,
} as const;

function targetFor(notification: AdminNotification): string | null {
  if (notification.entity_type === 'order' && notification.entity_id) {
    return `/orders?order=${notification.entity_id}`;
  }
  if (
    notification.entity_type === 'consultation' &&
    notification.entity_id
  ) {
    return `/consultations?consultation=${notification.entity_id}`;
  }
  if (notification.entity_type === 'support') return '/support';
  if (notification.entity_type === 'prescription') return '/prescriptions';
  return null;
}

export function AdminNotificationsCenter({
  live,
}: {
  live: AdminLiveState;
}) {
  const navigate = useNavigate();
  const [open, setOpen] = useState(false);
  const wrapRef = useRef<HTMLDivElement>(null);

  useEffect(() => {
    if (!open) return;
    const onPointerDown = (event: MouseEvent | TouchEvent) => {
      if (!wrapRef.current?.contains(event.target as Node)) setOpen(false);
    };
    const onKeyDown = (event: KeyboardEvent) => {
      if (event.key === 'Escape') setOpen(false);
    };
    document.addEventListener('mousedown', onPointerDown);
    document.addEventListener('touchstart', onPointerDown);
    document.addEventListener('keydown', onKeyDown);
    return () => {
      document.removeEventListener('mousedown', onPointerDown);
      document.removeEventListener('touchstart', onPointerDown);
      document.removeEventListener('keydown', onKeyDown);
    };
  }, [open]);

  const select = async (notification: AdminNotification) => {
    if (!notification.is_read) await live.markRead(notification.id);
    const target = targetFor(notification);
    setOpen(false);
    if (target) navigate(target);
  };

  const unread = live.unreadNotifications;

  return (
    <div className="notification-center" ref={wrapRef}>
      <button
        type="button"
        className={`icon-button ghost notification-trigger${unread > 0 ? ' has-unread' : ''}`}
        title="مركز الإشعارات"
        aria-label={`مركز الإشعارات${unread > 0 ? ` — ${unread} غير مقروء` : ''}`}
        aria-expanded={open}
        onClick={() => setOpen((value) => !value)}
      >
        <Bell size={19} />
        {unread > 0 ? (
          <span className="notification-badge" aria-hidden="true">
            {unread > 99 ? '99+' : unread}
          </span>
        ) : null}
      </button>

      {open ? (
        <div className="notification-panel" role="dialog" aria-label="الإشعارات">
          <header className="notification-panel-head">
            <div>
              <strong>الإشعارات</strong>
              <small>
                {unread > 0
                  ? `${unread} إشعار غير مقروء`
                  : 'كل الإشعارات مقروءة'}
              </small>
            </div>
            <div className="notification-panel-actions">
              <button
                type="button"
                className="icon-button ghost"
                onClick={live.toggleMuted}
                title={live.muted ? 'تشغيل صوت الإشعارات' : 'كتم صوت الإشعارات'}
                aria-label={
                  live.muted ? 'تشغيل صوت الإشعارات' : 'كتم صوت الإشعارات'
                }
              >
                {live.muted ? <VolumeX size={17} /> : <Volume2 size={17} />}
              </button>
              {unread > 0 ? (
                <button
                  type="button"
                  className="btn btn-ghost btn-sm"
                  onClick={() => void live.markAllRead()}
                >
                  <CheckCheck size={15} />
                  تحديد الكل
                </button>
              ) : null}
            </div>
          </header>

          <div className="notification-list">
            {live.notifications.length === 0 ? (
              <div className="notification-empty">
                <Bell size={22} />
                <p>لا توجد إشعارات بعد.</p>
                <small>
                  ستظهر هنا الطلبات والاستشارات والرسائل الجديدة فور وصولها.
                </small>
              </div>
            ) : (
              live.notifications.map((notification) => {
                const Icon =
                  KIND_ICONS[notification.kind] ?? AlertTriangle;
                return (
                  <button
                    key={notification.id}
                    type="button"
                    className={`notification-item${notification.is_read ? '' : ' unread'}`}
                    onClick={() => void select(notification)}
                  >
                    <span className="notification-icon">
                      <Icon size={17} />
                    </span>
                    <span className="notification-body">
                      <strong>{notification.title}</strong>
                      {notification.body ? (
                        <span>{notification.body}</span>
                      ) : null}
                      <small>
                        {formatRelative(notification.created_at)}
                      </small>
                    </span>
                    {!notification.is_read ? (
                      <span className="notification-dot" aria-hidden="true" />
                    ) : null}
                  </button>
                );
              })
            )}
          </div>

          <footer className="notification-panel-foot">
            <Headphones size={14} />
            <span>
              صوت هادئ للإشعارات الجديدة · يمكنك كتمه من زر الصوت.
            </span>
          </footer>
        </div>
      ) : null}
    </div>
  );
}
