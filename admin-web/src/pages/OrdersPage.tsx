import { useAuth } from '../auth/AuthProvider';
import { useEffect, useMemo, useState } from 'react';
import { useSearchParams } from 'react-router-dom';
import { useMutation, useQuery, useQueryClient } from '@tanstack/react-query';
import {
  AlertTriangle,
  Clock3,
  Eye,
  FilterX,
  PackageCheck,
  RefreshCw,
  Search,
  ShoppingBag,
  Trash2,
  Truck,
  X,
} from 'lucide-react';
import { useToast } from '../components/Toast';
import { OrderDetailsModal } from '../components/OrderDetailsModal';
import { ConfirmDialog } from '../components/ConfirmDialog';
import { EmptyState } from '../components/EmptyState';
import { Pagination } from '../components/Pagination';
import { StatusBadge } from '../components/StatusBadge';
import { deleteOrder, fetchOrders } from '../lib/api';
import { ORDER_STATUSES, PAGE_SIZE, PAYMENT_LABELS } from '../lib/constants';
import {
  formatDate,
  formatNumber,
  formatPrice,
  formatRelative,
} from '../lib/format';
import type { Order, OrderStatus } from '../lib/types';

type StatusFilter = OrderStatus | 'all' | 'in_progress';

function isStatusFilter(value: string | null): value is StatusFilter {
  return (
    value === 'all' ||
    value === 'in_progress' ||
    (value !== null && ORDER_STATUSES.includes(value as OrderStatus))
  );
}

function OrdersSkeleton() {
  return (
    <div className="orders-page" aria-busy="true">
      <div className="summary-grid">
        {[0, 1, 2, 3].map((item) => (
          <div key={item} className="skeleton summary-skeleton" />
        ))}
      </div>
      <div className="skeleton toolbar-skeleton" />
      <div className="skeleton products-table-skeleton" />
    </div>
  );
}

export function OrdersPage() {
  const { activePharmacyId } = useAuth();
  const toast = useToast();
  const queryClient = useQueryClient();
  const [searchParams, setSearchParams] = useSearchParams();

  const rawStatus = searchParams.get('status');
  const status: StatusFilter = isStatusFilter(rawStatus) ? rawStatus : 'all';

  const [search, setSearch] = useState('');
  const [page, setPage] = useState(1);
  const [selectedOrderId, setSelectedOrderId] = useState<number | null>(null);
  const [deleteTarget, setDeleteTarget] = useState<Order | null>(null);

  const ordersQuery = useQuery({
    queryKey: ['orders', activePharmacyId],
    queryFn: () => fetchOrders(),
  });

  const orders = ordersQuery.data ?? [];

  const deleteMutation = useMutation({
    mutationFn: (id: number) => deleteOrder(id),
    onSuccess: () => {
      toast.success('تم حذف الطلب نهائياً.');
      setDeleteTarget(null);
      void queryClient.invalidateQueries({ queryKey: ['orders'] });
      void queryClient.invalidateQueries({ queryKey: ['dashboard'] });
    },
    onError: (error) => {
      toast.error(
        error instanceof Error ? error.message : 'تعذّر حذف الطلب.',
      );
    },
  });

  const setStatus = (next: StatusFilter) => {
    const params = new URLSearchParams(searchParams);
    if (next === 'all') params.delete('status');
    else params.set('status', next);
    setSearchParams(params, { replace: true });
  };

  // Deep link from the dashboard: ?order=ID opens the details modal.
  useEffect(() => {
    const orderParam = searchParams.get('order');
    if (!orderParam) return;
    const id = Number(orderParam);
    if (Number.isFinite(id) && id > 0) setSelectedOrderId(id);

    const next = new URLSearchParams(searchParams);
    next.delete('order');
    setSearchParams(next, { replace: true });
  }, [searchParams, setSearchParams]);

  useEffect(() => {
    setPage(1);
  }, [search, status]);

  const filtered = useMemo(() => {
    const query = search.trim().toLowerCase();
    return orders.filter((order) => {
      const matchesStatus =
        status === 'all' ||
        (status === 'in_progress'
          ? ['confirmed', 'preparing', 'shipped'].includes(order.status)
          : order.status === status);

      const matchesSearch =
        !query ||
        String(order.id) === query ||
        (order.customer?.name ?? '').toLowerCase().includes(query) ||
        (order.customer?.email ?? '').toLowerCase().includes(query) ||
        (order.customer?.phone ?? '').toLowerCase().includes(query);

      return matchesStatus && matchesSearch;
    });
  }, [orders, status, search]);

  const pageCount = Math.max(1, Math.ceil(filtered.length / PAGE_SIZE));
  const safePage = Math.min(page, pageCount);
  const pageItems = filtered.slice(
    (safePage - 1) * PAGE_SIZE,
    safePage * PAGE_SIZE,
  );

  const pendingCount = orders.filter(
    (order) => order.status === 'pending',
  ).length;
  const inProgressCount = orders.filter((order) =>
    ['confirmed', 'preparing', 'shipped'].includes(order.status),
  ).length;
  const deliveredCount = orders.filter(
    (order) => order.status === 'delivered',
  ).length;
  const cancelledCount = orders.filter(
    (order) => order.status === 'cancelled',
  ).length;

  if (ordersQuery.isLoading) return <OrdersSkeleton />;

  if (ordersQuery.isError) {
    return (
      <div className="card error-card">
        <span className="error-card-icon">
          <AlertTriangle size={26} />
        </span>
        <h2>تعذّر تحميل الطلبات</h2>
        <p>
          {ordersQuery.error instanceof Error
            ? ordersQuery.error.message
            : 'حدث خطأ غير متوقع.'}
        </p>
        <button
          type="button"
          className="btn btn-primary"
          onClick={() => void ordersQuery.refetch()}
        >
          <RefreshCw size={17} />
          إعادة المحاولة
        </button>
      </div>
    );
  }

  const hasFilters = search.trim() !== '' || status !== 'all';

  const resetFilters = () => {
    setSearch('');
    setStatus('all');
  };

  return (
    <div className="orders-page">
      <section className="summary-grid" aria-label="ملخص الطلبات">
        <button
          type="button"
          className={`summary-tile tone-primary as-button${status === 'all' ? ' selected' : ''}`}
          onClick={() => setStatus('all')}
        >
          <span className="summary-icon">
            <ShoppingBag size={20} />
          </span>
          <span>
            <strong>{formatNumber(orders.length)}</strong>
            <small>إجمالي الطلبات</small>
            {cancelledCount > 0 ? (
              <em className="summary-extra">
                منها {formatNumber(cancelledCount)} ملغاة
              </em>
            ) : null}
          </span>
        </button>

        <button
          type="button"
          className={`summary-tile tone-warning as-button${status === 'pending' ? ' selected' : ''}`}
          onClick={() => setStatus('pending')}
        >
          <span className="summary-icon">
            <Clock3 size={20} />
          </span>
          <span>
            <strong>{formatNumber(pendingCount)}</strong>
            <small>بانتظار التأكيد</small>
          </span>
        </button>

        <button
          type="button"
          className={`summary-tile tone-coral as-button${status === 'in_progress' ? ' selected' : ''}`}
          onClick={() => setStatus('in_progress')}
        >
          <span className="summary-icon">
            <Truck size={20} />
          </span>
          <span>
            <strong>{formatNumber(inProgressCount)}</strong>
            <small>قيد التنفيذ</small>
          </span>
        </button>

        <button
          type="button"
          className={`summary-tile tone-success as-button${status === 'delivered' ? ' selected' : ''}`}
          onClick={() => setStatus('delivered')}
        >
          <span className="summary-icon">
            <PackageCheck size={20} />
          </span>
          <span>
            <strong>{formatNumber(deliveredCount)}</strong>
            <small>تم التسليم</small>
          </span>
        </button>
      </section>

      <section className="card toolbar-card">
        <div className="toolbar-top">
          <div className="search-box">
            <Search size={18} />
            <input
              type="search"
              value={search}
              onChange={(event) => setSearch(event.target.value)}
              placeholder="ابحث برقم الطلب أو اسم العميل أو البريد…"
              aria-label="بحث في الطلبات"
            />
            {search ? (
              <button
                type="button"
                className="search-clear"
                onClick={() => setSearch('')}
                aria-label="مسح البحث"
              >
                <X size={15} />
              </button>
            ) : null}
          </div>

          <select
            className="input select toolbar-select wide"
            value={status}
            onChange={(event) => setStatus(event.target.value as StatusFilter)}
            aria-label="تصفية حسب حالة الطلب"
          >
            <option value="all">كل الحالات</option>
            <option value="in_progress">قيد التنفيذ</option>
            {ORDER_STATUSES.map((orderStatus) => (
              <option key={orderStatus} value={orderStatus}>
                {statusLabel(orderStatus)}
              </option>
            ))}
          </select>

          <button
            type="button"
            className="icon-button"
            onClick={() => void ordersQuery.refetch()}
            disabled={ordersQuery.isFetching}
            title="تحديث القائمة"
            aria-label="تحديث القائمة"
          >
            <RefreshCw
              size={18}
              className={ordersQuery.isFetching ? 'spin' : undefined}
            />
          </button>

          <span className="toolbar-result">
            {formatNumber(filtered.length)} نتيجة
          </span>
        </div>
      </section>

      <section className="card orders-table-card">
        {filtered.length === 0 ? (
          <EmptyState
            icon={hasFilters ? FilterX : ShoppingBag}
            title={hasFilters ? 'لا توجد طلبات مطابقة' : 'لا توجد طلبات بعد'}
            text={
              hasFilters
                ? 'جرّب تغيير البحث أو فلتر الحالة.'
                : 'ستظهر هنا الطلبات الجديدة فور وصولها من تطبيق العملاء.'
            }
            action={
              hasFilters ? (
                <button
                  type="button"
                  className="btn btn-ghost btn-sm"
                  onClick={resetFilters}
                >
                  مسح الفلاتر
                </button>
              ) : null
            }
          />
        ) : (
          <>
            <div className="table-scroll desktop-table">
              <table className="data-table orders-table">
                <thead>
                  <tr>
                    <th>الطلب</th>
                    <th>العميل</th>
                    <th>الحالة</th>
                    <th>الإجمالي</th>
                    <th>الدفع</th>
                    <th>التاريخ</th>
                    <th aria-label="إجراءات" />
                  </tr>
                </thead>
                <tbody>
                  {pageItems.map((order) => {
                    const canDelete = order.status === 'cancelled';
                    return (
                      <tr key={order.id}>
                        <td>
                          <button
                            type="button"
                            className="order-link"
                            onClick={() => setSelectedOrderId(order.id)}
                          >
                            #{order.id}
                          </button>
                          <small className="row-subtext">
                            {formatRelative(order.created_at)}
                          </small>
                        </td>
                        <td>
                          <div className="customer-cell">
                            <strong>
                              {order.customer?.name || 'عميل'}
                            </strong>
                            <small>
                              {order.customer?.email ||
                                order.customer?.phone ||
                                '—'}
                            </small>
                          </div>
                        </td>
                        <td>
                          <StatusBadge status={order.status} />
                        </td>
                        <td className="money-cell">
                          {formatPrice(order.total)}
                        </td>
                        <td>
                          <span className="payment-label">
                            {PAYMENT_LABELS[order.payment_method] ??
                              order.payment_method}
                          </span>
                        </td>
                        <td className="muted-cell">
                          {formatDate(order.created_at)}
                        </td>
                        <td>
                          <div className="row-actions">
                            <button
                              type="button"
                              className="icon-button"
                              onClick={() => setSelectedOrderId(order.id)}
                              title="عرض تفاصيل الطلب"
                              aria-label={`عرض الطلب #${order.id}`}
                            >
                              <Eye size={16} />
                            </button>
                            <button
                              type="button"
                              className={`icon-button danger${
                                canDelete ? '' : ' disabled'
                              }`}
                              onClick={() => {
                                if (canDelete) setDeleteTarget(order);
                              }}
                              disabled={!canDelete}
                              title={
                                canDelete
                                  ? 'حذف الطلب'
                                  : 'لا يمكن حذف طلب غير ملغي. ألغِ الطلب أولاً.'
                              }
                              aria-label={`حذف الطلب #${order.id}`}
                            >
                              <Trash2 size={16} />
                            </button>
                          </div>
                        </td>
                      </tr>
                    );
                  })}
                </tbody>
              </table>
            </div>

            <div className="order-mobile-list">
              {pageItems.map((order) => {
                const canDelete = order.status === 'cancelled';
                return (
                  <article className="order-mobile-card" key={order.id}>
                    <div className="order-mobile-head">
                      <div>
                        <span className="detail-eyebrow">رقم الطلب</span>
                        <strong>#{order.id}</strong>
                      </div>
                      <StatusBadge status={order.status} />
                    </div>

                    <div className="order-mobile-customer">
                      <strong>{order.customer?.name || 'عميل'}</strong>
                      <small>
                        {order.customer?.email ||
                          order.customer?.phone ||
                          '—'}
                      </small>
                    </div>

                    <div className="order-mobile-meta">
                      <div>
                        <span>الإجمالي</span>
                        <strong>{formatPrice(order.total)}</strong>
                      </div>
                      <div>
                        <span>الدفع</span>
                        <strong>
                          {PAYMENT_LABELS[order.payment_method] ??
                            order.payment_method}
                        </strong>
                      </div>
                      <div>
                        <span>التاريخ</span>
                        <strong>{formatDate(order.created_at)}</strong>
                      </div>
                    </div>

                    <div className="order-mobile-actions">
                      <button
                        type="button"
                        className="btn btn-primary btn-sm"
                        onClick={() => setSelectedOrderId(order.id)}
                      >
                        <Eye size={15} />
                        عرض التفاصيل
                      </button>
                      <button
                        type="button"
                        className="btn btn-danger-ghost btn-sm"
                        onClick={() => setDeleteTarget(order)}
                        disabled={!canDelete}
                        title={
                          canDelete
                            ? 'حذف الطلب'
                            : 'لا يمكن حذف طلب غير ملغي. ألغِ الطلب أولاً.'
                        }
                      >
                        <Trash2 size={15} />
                        حذف
                      </button>
                    </div>
                  </article>
                );
              })}
            </div>
          </>
        )}

        <Pagination
          page={safePage}
          pageCount={pageCount}
          total={filtered.length}
          pageSize={PAGE_SIZE}
          onPageChange={setPage}
        />
      </section>

      <OrderDetailsModal
        orderId={selectedOrderId}
        onClose={() => setSelectedOrderId(null)}
      />

      <ConfirmDialog
        open={deleteTarget !== null}
        title="حذف الطلب نهائياً"
        message="سيتم حذف الطلب وعناصره من قاعدة البيانات نهائياً. لا يمكن التراجع عن هذا الإجراء."
        details={
          deleteTarget ? (
            <div className="confirm-product">
              <strong>الطلب #{deleteTarget.id}</strong>
              <span>
                {deleteTarget.customer?.name || 'عميل'} ·{' '}
                {formatPrice(deleteTarget.total)}
              </span>
            </div>
          ) : null
        }
        confirmLabel="حذف الطلب"
        loading={deleteMutation.isPending}
        onConfirm={() => {
          if (deleteTarget) deleteMutation.mutate(deleteTarget.id);
        }}
        onClose={() => {
          if (!deleteMutation.isPending) setDeleteTarget(null);
        }}
      />
    </div>
  );
}

function statusLabel(status: OrderStatus): string {
  return STATUS_LABELS[status] ?? status;
}

const STATUS_LABELS: Record<OrderStatus, string> = {
  pending: 'بانتظار التأكيد',
  confirmed: 'تم التأكيد',
  preparing: 'قيد التجهيز',
  shipped: 'في الطريق',
  delivered: 'تم التسليم',
  cancelled: 'ملغي',
};
