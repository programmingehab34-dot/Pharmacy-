import type { ReactNode } from 'react';
import { AlertTriangle, Loader2, Trash2 } from 'lucide-react';
import { Modal } from './Modal';

interface ConfirmDialogProps {
  open: boolean;
  title: string;
  message: string;
  details?: ReactNode;
  confirmLabel?: string;
  cancelLabel?: string;
  tone?: 'danger' | 'primary';
  loading?: boolean;
  onConfirm: () => void;
  onClose: () => void;
}

export function ConfirmDialog({
  open,
  title,
  message,
  details,
  confirmLabel = 'تأكيد',
  cancelLabel = 'إلغاء',
  tone = 'danger',
  loading = false,
  onConfirm,
  onClose,
}: ConfirmDialogProps) {
  return (
    <Modal
      open={open}
      onClose={loading ? () => undefined : onClose}
      title={title}
      size="sm"
      closeOnBackdrop={!loading}
      footer={
        <div className="modal-footer-actions">
          <button
            type="button"
            className="btn btn-ghost"
            onClick={onClose}
            disabled={loading}
          >
            {cancelLabel}
          </button>
          <button
            type="button"
            className={`btn ${tone === 'danger' ? 'btn-danger' : 'btn-primary'}`}
            onClick={onConfirm}
            disabled={loading}
          >
            {loading ? (
              <Loader2 size={16} className="spin" />
            ) : tone === 'danger' ? (
              <Trash2 size={16} />
            ) : (
              <AlertTriangle size={16} />
            )}
            {confirmLabel}
          </button>
        </div>
      }
    >
      <div className={`confirm-content confirm-${tone}`}>
        <div className="confirm-icon">
          <AlertTriangle size={24} />
        </div>
        <div>
          <p className="confirm-message">{message}</p>
          {details ? <div className="confirm-details">{details}</div> : null}
        </div>
      </div>
    </Modal>
  );
}
