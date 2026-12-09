import { useEffect, useRef, useState } from 'react';
import { useMutation, useQuery, useQueryClient } from '@tanstack/react-query';
import {
  CalendarClock,
  CheckCircle2,
  Loader2,
  MessageSquare,
  Send,
  XCircle,
} from 'lucide-react';
import { Modal } from './Modal';
import { StatusPill } from './StatusPill';
import { ContactActions } from './ContactActions';
import { useToast } from './Toast';
import {
  fetchConsultationMessages,
  sendConsultationMessage,
  updateConsultationStatus,
} from '../lib/api';
import {
  CONSULTATION_STATUS_META,
  type PillTone,
} from '../lib/constants';
import { formatDate, formatRelative, initials } from '../lib/format';
import type { Consultation, ConsultationStatus } from '../lib/types';

const QUICK_REPLIES = [
  'أهلاً بك، تم استلام استشارتك وسأراجع التفاصيل الآن.',
  'هل يمكنك توضيح الجرعة الحالية أو الأدوية التي تستخدمها؟',
  'أنصحك بمراجعة أقرب فرع مع إحضار الوصفة الطبية.',
  'تمت متابعة حالتك، ونتمنى لك الشفاء العاجل.',
];

interface ConsultationModalProps {
  consultation: Consultation | null;
  onClose: () => void;
}

export function ConsultationModal({
  consultation,
  onClose,
}: ConsultationModalProps) {
  const toast = useToast();
  const queryClient = useQueryClient();
  const [draft, setDraft] = useState('');
  const endRef = useRef<HTMLDivElement>(null);
  const open = consultation !== null;
  const consultationId = consultation?.id ?? 0;

  const messagesQuery = useQuery({
    queryKey: ['consultation-messages', consultationId],
    queryFn: () => fetchConsultationMessages(consultationId),
    enabled: open,
    refetchInterval: open ? 15_000 : false,
  });

  const messages = messagesQuery.data ?? [];

  useEffect(() => {
    setDraft('');
  }, [consultationId]);

  useEffect(() => {
    if (!open) return;
    endRef.current?.scrollIntoView({ block: 'end' });
  }, [open, messages.length]);

  const statusMutation = useMutation({
    mutationFn: (status: ConsultationStatus) =>
      updateConsultationStatus(consultationId, status),
    onSuccess: () => {
      toast.success('تم تحديث حالة الاستشارة.');
      void queryClient.invalidateQueries({ queryKey: ['consultations'] });
      void queryClient.invalidateQueries({ queryKey: ['dashboard'] });
    },
    onError: (error) => {
      toast.error(
        error instanceof Error
          ? error.message
          : 'تعذّر تحديث حالة الاستشارة.',
      );
    },
  });

  const sendMutation = useMutation({
    mutationFn: async (body: string) => {
      await sendConsultationMessage(consultationId, body);
      if (consultation?.status === 'pending') {
        await updateConsultationStatus(consultationId, 'accepted');
      }
    },
    onSuccess: () => {
      setDraft('');
      toast.success('تم إرسال الرد إلى العميل.');
      void queryClient.invalidateQueries({
        queryKey: ['consultation-messages', consultationId],
      });
      void queryClient.invalidateQueries({ queryKey: ['consultations'] });
      void queryClient.invalidateQueries({ queryKey: ['dashboard'] });
    },
    onError: (error) => {
      toast.error(
        error instanceof Error ? error.message : 'تعذّر إرسال الرد.',
      );
    },
  });

  if (!consultation) return null;

  const meta = CONSULTATION_STATUS_META[consultation.status];
  const customer = consultation.customer;
  const busy = statusMutation.isPending;

  return (
    <Modal
      open={open}
      onClose={onClose}
      title={`استشارة #${consultation.id}`}
      subtitle={`${consultation.topic || 'استشارة دوائية'} · ${formatDate(
        consultation.created_at,
      )}`}
      size="lg"
      footer={
        <div className="modal-footer-actions spread">
          <span className="footer-note">
            <MessageSquare size={14} />
            تُحدَّث الرسائل تلقائياً كل 15 ثانية
          </span>
          <button type="button" className="btn btn-ghost" onClick={onClose}>
            إغلاق
          </button>
        </div>
      }
    >
      <div className="consultation-detail">
        <div className="phase-detail-head">
          <div className="person-cell">
            <span className="avatar">
              {initials(customer?.name || 'عميل')}
            </span>
            <div className="person-info">
              <strong>{customer?.name || 'عميل'}</strong>
              <small>{customer?.email || '—'}</small>
              {customer?.phone ? <small>{customer.phone}</small> : null}
            </div>
          </div>
          <StatusPill label={meta.label} tone={meta.tone} />
        </div>

        <ContactActions email={customer?.email} phone={customer?.phone} />

        <div className="detail-facts">
          <div>
            <span>الموضوع</span>
            <strong>{consultation.topic || 'استشارة دوائية'}</strong>
          </div>
          <div>
            <span>الموعد المطلوب</span>
            <strong>
              {consultation.scheduled_at
                ? formatDate(consultation.scheduled_at)
                : 'غير محدد'}
            </strong>
          </div>
          <div>
            <span>الصيدلي المسؤول</span>
            <strong>{consultation.pharmacist_name || 'فريق العلا'}</strong>
          </div>
        </div>

        {consultation.notes ? (
          <div className="message-quote">
            <span>وصف الحالة من العميل</span>
            <p>{consultation.notes}</p>
          </div>
        ) : null}

        <div className="status-actions">
          <span className="status-actions-label">إجراءات الاستشارة</span>
          <div className="status-actions-buttons">
            {consultation.status === 'pending' ? (
              <button
                type="button"
                className="btn btn-primary btn-sm"
                disabled={busy}
                onClick={() => statusMutation.mutate('accepted')}
              >
                {busy ? (
                  <Loader2 size={15} className="spin" />
                ) : (
                  <CheckCircle2 size={15} />
                )}
                قبول الاستشارة
              </button>
            ) : null}

            {consultation.status === 'accepted' ? (
              <button
                type="button"
                className="btn btn-primary btn-sm"
                disabled={busy}
                onClick={() => statusMutation.mutate('completed')}
              >
                {busy ? (
                  <Loader2 size={15} className="spin" />
                ) : (
                  <CheckCircle2 size={15} />
                )}
                إكمال الاستشارة
              </button>
            ) : null}

            {consultation.status === 'pending' ||
            consultation.status === 'accepted' ? (
              <button
                type="button"
                className="btn btn-danger-ghost btn-sm"
                disabled={busy}
                onClick={() => statusMutation.mutate('cancelled')}
              >
                <XCircle size={15} />
                إلغاء
              </button>
            ) : null}

            {consultation.status === 'completed' ||
            consultation.status === 'cancelled' ? (
              <button
                type="button"
                className="btn btn-ghost btn-sm"
                disabled={busy}
                onClick={() => statusMutation.mutate('pending')}
              >
                <CalendarClock size={15} />
                إعادة فتح
              </button>
            ) : null}
          </div>
          <span className={`detail-status tone-${toneClass(meta.tone)}`}>
            الحالة الحالية: {meta.label}
          </span>
        </div>

        <div className="chat-panel">
          <header className="chat-panel-head">
            <div>
              <h4>المحادثة</h4>
              <p>ردود فريق الصيدلية تظهر للعميل داخل التطبيق.</p>
            </div>
            <span className="count-pill">{messages.length}</span>
          </header>

          <div className="chat-messages">
            {messagesQuery.isLoading ? (
              <div className="chat-state">
                <Loader2 size={20} className="spin" />
                جارٍ تحميل الرسائل…
              </div>
            ) : messages.length === 0 ? (
              <div className="chat-state">
                <MessageSquare size={22} />
                لا توجد رسائل بعد. اكتب أول رد للعميل.
              </div>
            ) : (
              messages.map((message) => (
                <div
                  key={message.id}
                  className={`chat-bubble${
                    message.sender === 'pharmacist' ? ' mine' : ''
                  }`}
                >
                  <div className="chat-bubble-meta">
                    <strong>
                      {message.sender === 'pharmacist'
                        ? 'الصيدلي'
                        : customer?.name || 'العميل'}
                    </strong>
                    <span>{formatRelative(message.created_at)}</span>
                  </div>
                  <p>{message.body}</p>
                </div>
              ))
            )}
            <div ref={endRef} />
          </div>

          {messagesQuery.isError ? (
            <div className="inline-error">
              <p>
                {messagesQuery.error instanceof Error
                  ? messagesQuery.error.message
                  : 'تعذّر تحميل الرسائل.'}
              </p>
              <button
                type="button"
                className="btn btn-ghost btn-sm"
                onClick={() => void messagesQuery.refetch()}
              >
                إعادة المحاولة
              </button>
            </div>
          ) : null}

          <div className="chat-quick-replies">
            {QUICK_REPLIES.map((reply) => (
              <button
                key={reply}
                type="button"
                className="chip"
                onClick={() => setDraft(reply)}
              >
                {reply}
              </button>
            ))}
          </div>

          <form
            className="chat-composer"
            onSubmit={(event) => {
              event.preventDefault();
              if (!draft.trim() || sendMutation.isPending) return;
              sendMutation.mutate(draft.trim());
            }}
          >
            <textarea
              className="input textarea chat-input"
              rows={2}
              value={draft}
              onChange={(event) => setDraft(event.target.value)}
              placeholder="اكتب ردك للعميل…"
            />
            <button
              type="submit"
              className="btn btn-primary"
              disabled={!draft.trim() || sendMutation.isPending}
            >
              {sendMutation.isPending ? (
                <Loader2 size={17} className="spin" />
              ) : (
                <Send size={17} />
              )}
              إرسال
            </button>
          </form>
        </div>
      </div>
    </Modal>
  );
}

function toneClass(tone: PillTone): string {
  if (tone === 'coral') return 'coral';
  if (tone === 'neutral') return 'primary';
  return tone;
}
