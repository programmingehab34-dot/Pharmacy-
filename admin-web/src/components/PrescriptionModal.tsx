import { useEffect, useState } from 'react';
import { useMutation, useQuery, useQueryClient } from '@tanstack/react-query';
import {
  CheckCircle2,
  Image as ImageIcon,
  Loader2,
  RefreshCw,
  ShieldCheck,
} from 'lucide-react';
import { Modal } from './Modal';
import { StatusPill } from './StatusPill';
import { ContactActions } from './ContactActions';
import { useToast } from './Toast';
import {
  createPrescriptionImageUrl,
  updatePrescriptionStatus,
} from '../lib/api';
import {
  PRESCRIPTION_STATUSES,
  PRESCRIPTION_STATUS_META,
} from '../lib/constants';
import { formatDate, formatRelative, initials } from '../lib/format';
import type { Prescription } from '../lib/types';

interface PrescriptionModalProps {
  prescription: Prescription | null;
  onClose: () => void;
}

export function PrescriptionModal({
  prescription,
  onClose,
}: PrescriptionModalProps) {
  const toast = useToast();
  const queryClient = useQueryClient();
  const [imageBroken, setImageBroken] = useState(false);
  const open = prescription !== null;
  const prescriptionId = prescription?.id ?? 0;
  const imagePath = prescription?.image_path ?? '';
  const directImageUrl = prescription?.image_url ?? '';
  const needsSignedUrl = !directImageUrl && Boolean(imagePath);

  const signedUrlQuery = useQuery({
    queryKey: ['prescription-image', prescriptionId, imagePath],
    queryFn: () => createPrescriptionImageUrl(imagePath),
    enabled: open && needsSignedUrl,
    staleTime: 30 * 60 * 1000,
    retry: 1,
  });

  useEffect(() => {
    setImageBroken(false);
  }, [prescriptionId, imagePath, directImageUrl]);

  const statusMutation = useMutation({
    mutationFn: (status: Prescription['status']) => {
      if (!prescription) throw new Error('الوصفة غير موجودة.');
      return updatePrescriptionStatus(prescription, status);
    },
    onSuccess: (result, newStatus) => {
      const label = PRESCRIPTION_STATUS_META[newStatus].label;
      if (result.notified) {
        toast.success(`تم تحديث حالة الوصفة إلى «${label}» وإشعار العميل.`);
      } else {
        toast.success('تم تحديث حالة الوصفة.');
        if (result.warning) toast.error(result.warning);
      }
      void queryClient.invalidateQueries({ queryKey: ['prescriptions'] });
      void queryClient.invalidateQueries({ queryKey: ['dashboard'] });
    },
    onError: (error) => {
      toast.error(
        error instanceof Error
          ? error.message
          : 'تعذّر تحديث حالة الوصفة.',
      );
    },
  });

  if (!prescription) return null;

  const meta = PRESCRIPTION_STATUS_META[prescription.status];
  const customer = prescription.customer;
  const imageUrl =
    directImageUrl ||
    (signedUrlQuery.data && !imageBroken ? signedUrlQuery.data : '');
  const imageLoading = needsSignedUrl && signedUrlQuery.isLoading;
  const imageError =
    needsSignedUrl && signedUrlQuery.isError
      ? signedUrlQuery.error instanceof Error
        ? signedUrlQuery.error.message
        : 'تعذّر تحميل صورة الوصفة.'
      : null;

  return (
    <Modal
      open={open}
      onClose={onClose}
      title={`وصفة طبية #${prescription.id}`}
      subtitle={`${customer?.name || 'عميل'} · ${formatDate(
        prescription.created_at,
      )}`}
      size="lg"
      footer={
        <div className="modal-footer-actions spread">
          <span className="footer-note">
            <ShieldCheck size={14} />
            سيصل إشعار داخل التطبيق للعميل عند تغيير الحالة
          </span>
          <button type="button" className="btn btn-ghost" onClick={onClose}>
            إغلاق
          </button>
        </div>
      }
    >
      <div className="prescription-detail">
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

        <div className="rx-layout">
          <div className="rx-preview-card">
            <div className="rx-preview-head">
              <span>
                <ImageIcon size={16} />
                صورة الوصفة
              </span>
              {imageUrl ? (
                <a
                  className="text-link"
                  href={imageUrl}
                  target="_blank"
                  rel="noreferrer"
                >
                  فتح بالحجم الكامل
                </a>
              ) : null}
            </div>

            <div className="rx-preview">
              {imageLoading ? (
                <div className="rx-state">
                  <Loader2 size={22} className="spin" />
                  جارٍ تحميل الصورة…
                </div>
              ) : imageUrl ? (
                <a href={imageUrl} target="_blank" rel="noreferrer">
                  <img
                    src={imageUrl}
                    alt={`وصفة طبية للعميل ${customer?.name || ''}`}
                    onError={() => setImageBroken(true)}
                  />
                </a>
              ) : (
                <div className="rx-state">
                  <ImageIcon size={28} />
                  <span>
                    {imageError
                      ? imageError
                      : 'لا توجد صورة مرفقة بهذه الوصفة.'}
                  </span>
                  {imageError ? (
                    <button
                      type="button"
                      className="btn btn-ghost btn-sm"
                      onClick={() => void signedUrlQuery.refetch()}
                    >
                      <RefreshCw size={14} />
                      إعادة المحاولة
                    </button>
                  ) : null}
                </div>
              )}
            </div>
          </div>

          <div className="rx-side">
            <div className="message-quote">
              <span>ملاحظات العميل</span>
              <p>
                {prescription.notes?.trim()
                  ? prescription.notes
                  : 'لم يكتب العميل ملاحظات إضافية.'}
              </p>
            </div>

            <div className="detail-facts vertical">
              <div>
                <span>تاريخ الإرسال</span>
                <strong>{formatDate(prescription.created_at)}</strong>
              </div>
              <div>
                <span>آخر تحديث</span>
                <strong>{formatRelative(prescription.created_at)}</strong>
              </div>
              <div>
                <span>نوع المرفق</span>
                <strong>
                  {prescription.image_path || prescription.image_url
                    ? 'صورة وصفة طبية'
                    : 'بدون صورة'}
                </strong>
              </div>
            </div>
          </div>
        </div>

        <div className="status-actions">
          <span className="status-actions-label">تحديث حالة الوصفة</span>
          <div className="status-choice-grid">
            {PRESCRIPTION_STATUSES.map((status) => {
              const statusMeta = PRESCRIPTION_STATUS_META[status];
              const active = prescription.status === status;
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
          <span className="status-actions-hint">
            اختر الحالة المناسبة؛ سيتم إشعار العميل تلقائياً داخل التطبيق.
          </span>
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
