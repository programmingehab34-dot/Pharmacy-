import { useEffect, useState } from 'react';
import { useMutation, useQuery, useQueryClient } from '@tanstack/react-query';
import {
  AlertTriangle,
  CalendarDays,
  CheckCircle2,
  CreditCard,
  Info,
  Loader2,
  Mail,
  MapPin,
  Phone,
  RefreshCw,
  StickyNote,
  Trash2,
  User,
  XCircle,
} from 'lucide-react';
import { Modal } from './Modal';
import { ConfirmDialog } from './ConfirmDialog';
import { StatusBadge } from './StatusBadge';
import { useToast } from './Toast';
import {
  deleteOrder,
  fetchOrder,
  updateOrderStatus,
} from '../lib/api';
import {
  formatDate,
  formatNumber,
  formatPrice,
  initials,
  normalizePhone,
} from '../lib/format';
import {
  ORDER_STATUSES,
  PAYMENT_LABELS,
  STATUS_META,
} from '../lib/constants';
import type { Order, OrderStatus } from '../lib/types';

const FLOW: OrderStatus[] = [
  'pending',
  'confirmed',
  'preparing',
  'shipped',
  'delivered',
];

function DetailSkeleton() {
  return (
    <div className="order-detail-skeleton" aria-busy="true">
      <div className="skeleton detail-line wide" />
      <div className="skeleton detail-line" />
      <div className="detail-grid">
        <div className="skeleton detail-box" />
        <div className="skeleton detail-box" />
      </div>
      <div className="skeleton detail-items" />
    </div>
  );
}

function OrderTimeline({ order }: { order: Order }) {
  if (order.status === 'cancelled') {
    return (
      <div className="cancelled-banner">
        <XCircle size={20} />
        <div>
          <strong>تم إلغاء هذا الطلب</strong>
          <small>
            آخر تحديث: {formatDate(order.updated_at)} — أُعيدت الكميات إلى
            المخزون عند الإلغاء.
          </small>
        </div>
      </div>
    );
  }

  const currentIndex = FLOW.indexOf(order.status);

  return (
    <ol className="order-timeline" aria-label="مراحل الطلب">
      {FLOW.map((status, index) => {
        const done = index <= currentIndex;
        const current = index === currentIndex;
        return (
          <li
            key={status}
            className={`${done ? 'done' : ''}${current ? ' current' : ''}`}
            aria-current={current ? 'step' : undefined}
          >
            <span className="timeline-dot">
              {done ? <CheckCircle2 size={14} /> : null}
            </span>
            <span className="timeline-label">{STATUS_META[status].label}</span>
          </li>
        );
      })}
    </ol>
  );
}

export function OrderDetailsModal({
  orderId,
  onClose,
}: {
  orderId: number | null;
  onClose: () => void;
}) {
  const toast = useToast();
  const queryClient = useQueryClient();
  const [selectedStatus, setSelectedStatus] = useState<OrderStatus>('pending');
  const [deleteOpen, setDeleteOpen] = useState(false);

  const orderQuery = useQuery({
    queryKey: ['order', orderId],
    queryFn: () => fetchOrder(orderId as number),
    enabled: orderId !== null,
  });

  const order = orderQuery.data;

  useEffect(() => {
    if (order) setSelectedStatus(order.status);
  }, [order]);

  const statusMutation = useMutation({
    mutationFn: ({
      id,
      status,
    }: {
      id: number;
      status: OrderStatus;
    }) => updateOrderStatus(id, status),
    onSuccess: () => {
      toast.success('تم تحديث حالة الطلب وإرسال إشعار للعميل.');
      void queryClient.invalidateQueries({ queryKey: ['orders'] });
      void queryClient.invalidateQueries({ queryKey: ['dashboard'] });
      void queryClient.invalidateQueries({ queryKey: ['order', orderId] });
    },
    onError: (error) => {
      toast.error(
        error instanceof Error
          ? error.message
          : 'تعذّر تحديث حالة الطلب.',
      );
    },
  });

  const deleteMutation = useMutation({
    mutationFn: (id: number) => deleteOrder(id),
    onSuccess: () => {
      toast.success('تم حذف الطلب نهائياً.');
      setDeleteOpen(false);
      void queryClient.invalidateQueries({ queryKey: ['orders'] });
      void queryClient.invalidateQueries({ queryKey: ['dashboard'] });
      void queryClient.removeQueries({ queryKey: ['order', orderId] });
      onClose();
    },
    onError: (error) => {
      toast.error(
        error instanceof Error ? error.message : 'تعذّر حذف الطلب.',
      );
    },
  });

  const busy = statusMutation.isPending || deleteMutation.isPending;

  const close = () => {
    if (busy) return;
    onClose();
  };

  const items = order?.order_items ?? [];
  const canDelete = order?.status === 'cancelled';
  const canChangeStatus = order
    ? order.status !== 'cancelled' && order.status !== selectedStatus
    : false;

  return (
    <>
      <Modal
        open={orderId !== null}
        onClose={close}
        title={orderId ? `تفاصيل الطلب #${orderId}` : 'تفاصيل الطلب'}
        subtitle="راجع بيانات العميل والعناصر ثم حدّث حالة الطلب."
        size="lg"
        closeOnBackdrop={!busy}
        footer={
          <div className="modal-footer-actions spread">
            <button
              type="button"
              className="btn btn-ghost"
              onClick={close}
              disabled={busy}
            >
              إغلاق
            </button>
            {canDelete ? (
              <button
                type="button"
                className="btn btn-danger"
                onClick={() => setDeleteOpen(true)}
                disabled={busy}
              >
                <Trash2 size={16} />
                حذف الطلب نهائياً
              </button>
            ) : (
              <span className="footer-note">
                <Info size={14} />
                لحذف الطلب، يجب إلغاؤه أولاً.
              </span>
            )}
          </div>
        }
      >
        {orderQuery.isLoading ? <DetailSkeleton /> : null}

        {orderQuery.isError ? (
          <div className="inline-error">
            <AlertTriangle size={22} />
            <div>
              <strong>تعذّر تحميل تفاصيل الطلب</strong>
              <p>
                {orderQuery.error instanceof Error
                  ? orderQuery.error.message
                  : 'حدث خطأ غير متوقع.'}
              </p>
            </div>
            <button
              type="button"
              className="btn btn-ghost btn-sm"
              onClick={() => void orderQuery.refetch()}
            >
              <RefreshCw size={15} />
              إعادة المحاولة
            </button>
          </div>
        ) : null}

        {order ? (
          <div className="order-detail">
            <div className="order-detail-top">
              <div>
                <span className="detail-eyebrow">رقم الطلب</span>
                <strong className="detail-order-id">#{order.id}</strong>
              </div>
              <div className="order-detail-top-meta">
                <StatusBadge status={order.status} />
                <span className="detail-date">
                  <CalendarDays size={15} />
                  {formatDate(order.created_at)}
                </span>
              </div>
              <div className="order-detail-total">
                <span>الإجمالي</span>
                <strong>{formatPrice(order.total)}</strong>
              </div>
            </div>

            <OrderTimeline order={order} />

            <div className="detail-grid">
              <section className="detail-card">
                <header>
                  <User size={17} />
                  <h4>بيانات العميل</h4>
                </header>
                <div className="customer-detail">
                  <span className="avatar">
                    {initials(order.customer?.name || 'عميل')}
                  </span>
                  <div>
                    <strong>{order.customer?.name || 'عميل'}</strong>
                    {order.customer?.email ? (
                      <a href={`mailto:${order.customer.email}`}>
                        <Mail size={14} />
                        <span dir="ltr">{order.customer.email}</span>
                      </a>
                    ) : null}
                    {order.customer?.phone ? (
                      <a href={`tel:${normalizePhone(order.customer.phone)}`}>
                        <Phone size={14} />
                        <span dir="ltr">{order.customer.phone}</span>
                      </a>
                    ) : null}
                  </div>
                </div>
              </section>

              <section className="detail-card">
                <header>
                  <MapPin size={17} />
                  <h4>التوصيل والدفع</h4>
                </header>
                <div className="detail-rows">
                  <div>
                    <span>العنوان</span>
                    <strong>{order.address_text || 'لم يُسجل عنوان'}</strong>
                  </div>
                  <div>
                    <span>طريقة الدفع</span>
                    <strong>
                      <CreditCard size={14} />
                      {PAYMENT_LABELS[order.payment_method] ??
                        order.payment_method}
                    </strong>
                  </div>
                  <div>
                    <span>آخر تحديث</span>
                    <strong>{formatDate(order.updated_at)}</strong>
                  </div>
                </div>
              </section>
            </div>

            <section className="detail-card items-card">
              <header>
                <StickyNote size={17} />
                <h4>عناصر الطلب</h4>
                <span className="count-pill">
                  {formatNumber(items.length)}
                </span>
              </header>

              {items.length === 0 ? (
                <p className="muted detail-empty">
                  لا توجد عناصر مسجلة لهذا الطلب.
                </p>
              ) : (
                <div className="table-scroll">
                  <table className="data-table items-table">
                    <thead>
                      <tr>
                        <th>المنتج</th>
                        <th>السعر</th>
                        <th>الكمية</th>
                        <th>الإجمالي</th>
                      </tr>
                    </thead>
                    <tbody>
                      {items.map((item) => (
                        <tr key={item.id}>
                          <td>
                            <strong>{item.name}</strong>
                            <small className="product-id">
                              #{item.product_id}
                            </small>
                          </td>
                          <td className="money-cell">
                            {formatPrice(item.price)}
                          </td>
                          <td>{formatNumber(item.quantity)}</td>
                          <td className="money-cell">
                            {formatPrice(
                              Number(item.price) * Number(item.quantity),
                            )}
                          </td>
                        </tr>
                      ))}
                    </tbody>
                  </table>
                </div>
              )}

              <div className="order-totals">
                <div>
                  <span>المجموع الفرعي</span>
                  <strong>{formatPrice(order.subtotal)}</strong>
                </div>
                <div>
                  <span>التوصيل</span>
                  <strong>
                    {Number(order.delivery_fee) === 0
                      ? 'مجاني'
                      : formatPrice(order.delivery_fee)}
                  </strong>
                </div>
                <div className="grand-total">
                  <span>الإجمالي</span>
                  <strong>{formatPrice(order.total)}</strong>
                </div>
              </div>
            </section>

            {order.notes ? (
              <section className="order-notes">
                <StickyNote size={17} />
                <div>
                  <strong>ملاحظات العميل</strong>
                  <p>{order.notes}</p>
                </div>
              </section>
            ) : null}

            <section className="status-update-card">
              <header>
                <div>
                  <h4>تحديث حالة الطلب</h4>
                  <p>سيصل إشعار إلى العميل تلقائياً بعد التحديث.</p>
                </div>
                <StatusBadge status={order.status} />
              </header>

              {order.status === 'cancelled' ? (
                <div className="status-locked">
                  <Info size={17} />
                  <span>
                    هذا الطلب ملغي، ولا يمكن إعادة فتحه من هنا للحفاظ على دقة
                    المخزون. يمكنك حذفه نهائياً بعد التأكد.
                  </span>
                </div>
              ) : (
                <>
                  <div className="status-update-row">
                    <select
                      className="input select"
                      value={selectedStatus}
                      onChange={(event) =>
                        setSelectedStatus(event.target.value as OrderStatus)
                      }
                      disabled={statusMutation.isPending}
                      aria-label="الحالة الجديدة"
                    >
                      {ORDER_STATUSES.map((status) => (
                        <option key={status} value={status}>
                          {STATUS_META[status].label}
                        </option>
                      ))}
                    </select>
                    <button
                      type="button"
                      className="btn btn-primary"
                      onClick={() => {
                        if (order) {
                          statusMutation.mutate({
                            id: order.id,
                            status: selectedStatus,
                          });
                        }
                      }}
                      disabled={!canChangeStatus || statusMutation.isPending}
                    >
                      {statusMutation.isPending ? (
                        <Loader2 size={16} className="spin" />
                      ) : (
                        <CheckCircle2 size={16} />
                      )}
                      تحديث الحالة
                    </button>
                  </div>

                  {selectedStatus === 'cancelled' ? (
                    <div className="status-warning">
                      <AlertTriangle size={16} />
                      إلغاء الطلب سيعيد الكميات إلى المخزون ويرسل إشعاراً
                      للعميل. لا يمكن التراجع عن الإلغاء من هذه الواجهة.
                    </div>
                  ) : null}
                </>
              )}
            </section>
          </div>
        ) : null}
      </Modal>

      <ConfirmDialog
        open={deleteOpen}
        title="حذف الطلب نهائياً"
        message="سيتم حذف الطلب وعناصره من قاعدة البيانات نهائياً. لا يمكن التراجع عن هذا الإجراء."
        details={
          order ? (
            <div className="confirm-product">
              <strong>الطلب #{order.id}</strong>
              <span>
                {order.customer?.name || 'عميل'} · {formatPrice(order.total)}
              </span>
            </div>
          ) : null
        }
        confirmLabel="حذف الطلب"
        loading={deleteMutation.isPending}
        onConfirm={() => {
          if (order) deleteMutation.mutate(order.id);
        }}
        onClose={() => {
          if (!deleteMutation.isPending) setDeleteOpen(false);
        }}
      />
    </>
  );
}
