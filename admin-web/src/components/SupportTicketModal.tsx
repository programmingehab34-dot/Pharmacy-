import { useEffect, useState } from 'react';
import { useMutation, useQueryClient } from '@tanstack/react-query';
import {
  CheckCircle2,
  Headphones,
  Loader2,
  MessageSquareReply,
  Send,
} from 'lucide-react';
import { Modal } from './Modal';
import { StatusPill } from './StatusPill';
import { ContactActions } from './ContactActions';
import { useToast } from './Toast';
import {
  replyToSupportTicket,
  updateSupportTicketStatus,
} from '../lib/api';
import { TICKET_STATUSES, TICKET_STATUS_META } from '../lib/constants';
import { formatDate, formatRelative, initials } from '../lib/format';
import type { SupportTicket, TicketStatus } from '../lib/types';

const QUICK_REPLIES = [
  'تم استلام رسالتك، وسنعود إليك خلال 24 ساعة.',
  'تمت معالجة طلبك بنجاح. شكراً لتواصلك معنا.',
  'يرجى تزويدنا برقم الطلب حتى نتمكن من متابعة الحالة.',
  'نعتذر عن الإزعاج، وسيتواصل معك فريق الصيدلية قريباً.',
];

interface SupportTicketModalProps {
  ticket: SupportTicket | null;
  onClose: () => void;
}

export function SupportTicketModal({
  ticket,
  onClose,
}: SupportTicketModalProps) {
  const toast = useToast();
  const queryClient = useQueryClient();
  const [reply, setReply] = useState('');
  const open = ticket !== null;
  const ticketId = ticket?.id ?? 0;

  useEffect(() => {
    setReply('');
  }, [ticketId]);

  const statusMutation = useMutation({
    mutationFn: (status: TicketStatus) =>
      updateSupportTicketStatus(ticketId, status),
    onSuccess: () => {
      toast.success('تم تحديث حالة التذكرة.');
      void queryClient.invalidateQueries({ queryKey: ['support-tickets'] });
      void queryClient.invalidateQueries({ queryKey: ['dashboard'] });
    },
    onError: (error) => {
      toast.error(
        error instanceof Error
          ? error.message
          : 'تعذّر تحديث حالة التذكرة.',
      );
    },
  });

  const replyMutation = useMutation({
    mutationFn: (body: string) => {
      if (!ticket) throw new Error('التذكرة غير موجودة.');
      return replyToSupportTicket(ticket, body);
    },
    onSuccess: () => {
      setReply('');
      toast.success('تم إرسال الرد إلى إشعارات العميل.');
      void queryClient.invalidateQueries({ queryKey: ['support-tickets'] });
      void queryClient.invalidateQueries({ queryKey: ['dashboard'] });
    },
    onError: (error) => {
      toast.error(
        error instanceof Error ? error.message : 'تعذّر إرسال الرد.',
      );
    },
  });

  if (!ticket) return null;

  const meta = TICKET_STATUS_META[ticket.status];
  const customer = ticket.customer;
  const busy = statusMutation.isPending || replyMutation.isPending;

  return (
    <Modal
      open={open}
      onClose={onClose}
      title={`تذكرة دعم #${ticket.id}`}
      subtitle={`${ticket.subject} · ${formatDate(ticket.created_at)}`}
      size="lg"
      footer={
        <div className="modal-footer-actions spread">
          <span className="footer-note">
            <MessageSquareReply size={14} />
            يصل الرد إلى شاشة الإشعارات في تطبيق العميل
          </span>
          <button type="button" className="btn btn-ghost" onClick={onClose}>
            إغلاق
          </button>
        </div>
      }
    >
      <div className="support-detail">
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

        <div className="ticket-message">
          <div className="ticket-message-head">
            <span className="ticket-icon">
              <Headphones size={17} />
            </span>
            <div>
              <strong>{ticket.subject}</strong>
              <small>أُرسلت {formatRelative(ticket.created_at)}</small>
            </div>
          </div>
          <p>{ticket.message}</p>
        </div>

        <div className="status-actions">
          <span className="status-actions-label">حالة التذكرة</span>
          <div className="status-choice-grid">
            {TICKET_STATUSES.map((status) => {
              const statusMeta = TICKET_STATUS_META[status];
              const active = ticket.status === status;
              return (
                <button
                  key={status}
                  type="button"
                  className={`status-choice${
                    active ? ` active tone-${toneClass(statusMeta.tone)}` : ''
                  }`}
                  disabled={statusMutation.isPending}
                  onClick={() => {
                    if (active) return;
                    statusMutation.mutate(status);
                  }}
                >
                  {statusMutation.isPending &&
                  statusMutation.variables === status ? (
                    <Loader2 size={15} className="spin" />
                  ) : active ? (
                    <CheckCircle2 size={15} />
                  ) : null}
                  <span>{statusMeta.label}</span>
                </button>
              );
            })}
          </div>
        </div>

        <div className="reply-panel">
          <header className="chat-panel-head">
            <div>
              <h4>الرد على العميل</h4>
              <p>سيُحفظ الرد كإشعار داخل تطبيق العميل.</p>
            </div>
          </header>

          <div className="chat-quick-replies">
            {QUICK_REPLIES.map((item) => (
              <button
                key={item}
                type="button"
                className="chip"
                onClick={() => setReply(item)}
              >
                {item}
              </button>
            ))}
          </div>

          <form
            className="chat-composer"
            onSubmit={(event) => {
              event.preventDefault();
              if (!reply.trim() || busy) return;
              replyMutation.mutate(reply.trim());
            }}
          >
            <textarea
              className="input textarea chat-input"
              rows={3}
              value={reply}
              onChange={(event) => setReply(event.target.value)}
              placeholder="اكتب رداً واضحاً ومفيداً للعميل…"
            />
            <button
              type="submit"
              className="btn btn-primary"
              disabled={!reply.trim() || busy}
            >
              {replyMutation.isPending ? (
                <Loader2 size={17} className="spin" />
              ) : (
                <Send size={17} />
              )}
              إرسال الرد
            </button>
          </form>
        </div>
      </div>
    </Modal>
  );
}

function toneClass(tone: string): string {
  if (tone === 'coral') return 'coral';
  if (tone === 'neutral') return 'primary';
  return tone;
}
