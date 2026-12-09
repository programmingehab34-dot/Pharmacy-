import { Link } from 'react-router-dom';
import { useQuery } from '@tanstack/react-query';
import {
  AlertTriangle,
  Home,
  Loader2,
  MapPin,
  RefreshCw,
  ShoppingBag,
  Wallet,
} from 'lucide-react';
import { Modal } from './Modal';
import { StatusPill } from './StatusPill';
import { ContactActions } from './ContactActions';
import { EmptyState } from './EmptyState';
import { fetchCustomerDetails } from '../lib/api';
import { STATUS_META } from '../lib/constants';
import {
  formatDate,
  formatPrice,
  formatRelative,
  formatShortDate,
  initials,
} from '../lib/format';

interface CustomerModalProps {
  profileId: number | null;
  onClose: () => void;
}

export function CustomerModal({ profileId, onClose }: CustomerModalProps) {
  const open = profileId !== null;
  const id = profileId ?? 0;

  const detailsQuery = useQuery({
    queryKey: ['customer', id],
    queryFn: () => fetchCustomerDetails(id),
    enabled: open,
  });

  const data = detailsQuery.data;
  const profile = data?.profile;
  const stats = data?.stats;

  return (
    <Modal
      open={open}
      onClose={onClose}
      title={profile ? `ملف العميل · ${profile.name}` : 'ملف العميل'}
      subtitle={
        profile
          ? `#${profile.id} · انضم ${formatShortDate(profile.created_at)}`
          : 'جارٍ تحميل بيانات العميل…'
      }
      size="lg"
      footer={
        <div className="modal-footer-actions spread">
          <span className="footer-note">
            <Wallet size={14} />
            إجمالي المشتريات لا يشمل الطلبات الملغاة
          </span>
          <button type="button" className="btn btn-ghost" onClick={onClose}>
            إغلاق
          </button>
        </div>
      }
    >
      {detailsQuery.isLoading ? (
        <div className="modal-loading">
          <Loader2 size={22} className="spin" />
          جارٍ تحميل بيانات العميل…
        </div>
      ) : detailsQuery.isError || !data || !profile || !stats ? (
        <div className="card error-card">
          <span className="error-card-icon">
            <AlertTriangle size={26} />
          </span>
          <h2>تعذّر تحميل ملف العميل</h2>
          <p>
            {detailsQuery.error instanceof Error
              ? detailsQuery.error.message
              : 'حدث خطأ غير متوقع.'}
          </p>
          <button
            type="button"
            className="btn btn-primary"
            onClick={() => void detailsQuery.refetch()}
          >
            <RefreshCw size={17} />
            إعادة المحاولة
          </button>
        </div>
      ) : (
        <div className="customer-detail">
          <div className="phase-detail-head">
            <div className="person-cell">
              <span className="avatar large">{initials(profile.name)}</span>
              <div className="person-info">
                <strong>{profile.name}</strong>
                <small>{profile.email}</small>
                <small>{profile.phone || 'لا يوجد رقم هاتف'}</small>
                <small>مسجل منذ {formatDate(profile.created_at)}</small>
              </div>
            </div>
            <StatusPill
              label={profile.role === 'admin' ? 'مدير' : 'عميل'}
              tone={profile.role === 'admin' ? 'primary' : 'neutral'}
            />
          </div>

          <ContactActions email={profile.email} phone={profile.phone} />

          <div className="customer-stats">
            <div className="customer-stat">
              <span className="summary-icon tone-primary">
                <ShoppingBag size={18} />
              </span>
              <span>
                <strong>{stats.orderCount}</strong>
                <small>إجمالي الطلبات</small>
              </span>
            </div>
            <div className="customer-stat">
              <span className="summary-icon tone-success">
                <Wallet size={18} />
              </span>
              <span>
                <strong>{formatPrice(stats.totalSpent)}</strong>
                <small>إجمالي المشتريات</small>
              </span>
            </div>
            <div className="customer-stat">
              <span className="summary-icon tone-coral">
                <MapPin size={18} />
              </span>
              <span>
                <strong>{stats.deliveredCount}</strong>
                <small>طلبات مسلّمة</small>
              </span>
            </div>
            <div className="customer-stat">
              <span className="summary-icon tone-warning">
                <AlertTriangle size={18} />
              </span>
              <span>
                <strong>{stats.cancelledCount}</strong>
                <small>طلبات ملغاة</small>
              </span>
            </div>
          </div>

          <div className="detail-two-col">
            <section className="detail-section">
              <header className="detail-section-head">
                <div>
                  <h4>آخر الطلبات</h4>
                  <p>أحدث 50 طلباً لهذا العميل</p>
                </div>
                {stats.lastOrderAt ? (
                  <span className="detail-mini-note">
                    آخر طلب {formatRelative(stats.lastOrderAt)}
                  </span>
                ) : null}
              </header>

              {data.orders.length === 0 ? (
                <EmptyState
                  icon={ShoppingBag}
                  title="لا توجد طلبات"
                  text="لم يقم هذا العميل بأي طلب حتى الآن."
                  compact
                />
              ) : (
                <div className="mini-list">
                  {data.orders.slice(0, 10).map((order) => {
                    const orderMeta = STATUS_META[order.status];
                    return (
                      <Link
                        key={order.id}
                        to={`/orders?order=${order.id}`}
                        className="mini-row"
                        onClick={onClose}
                      >
                        <div className="mini-row-main">
                          <strong>طلب #{order.id}</strong>
                          <small>
                            {order.order_items.length} صنف ·{' '}
                            {formatDate(order.created_at)}
                          </small>
                        </div>
                        <div className="mini-row-side">
                          <StatusPill
                            label={orderMeta.label}
                            tone={orderMeta.tone}
                          />
                          <strong>{formatPrice(order.total)}</strong>
                        </div>
                      </Link>
                    );
                  })}
                </div>
              )}
            </section>

            <section className="detail-section">
              <header className="detail-section-head">
                <div>
                  <h4>العناوين</h4>
                  <p>عناوين التوصيل المسجلة</p>
                </div>
                <span className="count-pill">{data.addresses.length}</span>
              </header>

              {data.addresses.length === 0 ? (
                <EmptyState
                  icon={Home}
                  title="لا توجد عناوين"
                  text="لم يضف العميل عنوان توصيل بعد."
                  compact
                />
              ) : (
                <div className="address-list">
                  {data.addresses.map((address) => (
                    <div key={address.id} className="address-item">
                      <div className="address-item-head">
                        <strong>{address.label || 'عنوان التوصيل'}</strong>
                        {address.is_default ? (
                          <span className="badge badge-primary">افتراضي</span>
                        ) : null}
                      </div>
                      <p>
                        {[address.city, address.district, address.street]
                          .filter(Boolean)
                          .join('، ')}
                        {address.building ? ` - ${address.building}` : ''}
                      </p>
                      {address.phone ? <small>{address.phone}</small> : null}
                    </div>
                  ))}
                </div>
              )}
            </section>
          </div>
        </div>
      )}
    </Modal>
  );
}
