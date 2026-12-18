import { useAuth } from '../auth/AuthProvider';
import { useEffect, useMemo, useState } from 'react';
import { useQuery } from '@tanstack/react-query';
import {
  AlertTriangle,
  FilterX,
  RefreshCw,
  Search,
  ShoppingBag,
  UserPlus,
  Users,
  Wallet,
  X,
} from 'lucide-react';
import { EmptyState } from '../components/EmptyState';
import { Pagination } from '../components/Pagination';
import { CustomerModal } from '../components/CustomerModal';
import { fetchCustomers } from '../lib/api';
import { PAGE_SIZE } from '../lib/constants';
import {
  formatNumber,
  formatPrice,
  formatRelative,
  formatShortDate,
  initials,
} from '../lib/format';
import type { CustomerSummary } from '../lib/types';

type CustomerFilter = 'all' | 'with_orders' | 'new_month';

function CustomersSkeleton() {
  return (
    <div className="phase-page" aria-busy="true">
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

function isThisMonth(value: string): boolean {
  const date = new Date(value);
  if (Number.isNaN(date.getTime())) return false;
  const now = new Date();
  return (
    date.getFullYear() === now.getFullYear() &&
    date.getMonth() === now.getMonth()
  );
}

export function CustomersPage() {
  const { activePharmacyId } = useAuth();
  const [search, setSearch] = useState('');
  const [filter, setFilter] = useState<CustomerFilter>('all');
  const [page, setPage] = useState(1);
  const [selectedId, setSelectedId] = useState<number | null>(null);

  const customersQuery = useQuery({
    queryKey: ['customers', activePharmacyId],
    queryFn: () => fetchCustomers(),
  });

  const customers = customersQuery.data ?? [];

  useEffect(() => {
    setPage(1);
  }, [search, filter]);

  const filtered = useMemo(() => {
    const query = search.trim().toLowerCase();
    return customers.filter((customer) => {
      const matchesSearch =
        !query ||
        String(customer.id) === query ||
        customer.name.toLowerCase().includes(query) ||
        customer.email.toLowerCase().includes(query) ||
        customer.phone.toLowerCase().includes(query);
      const matchesFilter =
        filter === 'all' ||
        (filter === 'with_orders' && customer.orderCount > 0) ||
        (filter === 'new_month' && isThisMonth(customer.created_at));
      return matchesSearch && matchesFilter;
    });
  }, [customers, search, filter]);

  const pageCount = Math.max(1, Math.ceil(filtered.length / PAGE_SIZE));
  const safePage = Math.min(page, pageCount);
  const pageItems = filtered.slice(
    (safePage - 1) * PAGE_SIZE,
    safePage * PAGE_SIZE,
  );

  const stats = useMemo(() => {
    let withOrders = 0;
    let newThisMonth = 0;
    let totalSpent = 0;
    for (const customer of customers) {
      if (customer.orderCount > 0) withOrders += 1;
      if (isThisMonth(customer.created_at)) newThisMonth += 1;
      totalSpent += customer.totalSpent;
    }
    return { withOrders, newThisMonth, totalSpent };
  }, [customers]);

  const resetFilters = () => {
    setSearch('');
    setFilter('all');
  };

  if (customersQuery.isLoading) return <CustomersSkeleton />;

  if (customersQuery.isError) {
    return (
      <div className="card error-card">
        <span className="error-card-icon">
          <AlertTriangle size={26} />
        </span>
        <h2>تعذّر تحميل العملاء</h2>
        <p>
          {customersQuery.error instanceof Error
            ? customersQuery.error.message
            : 'حدث خطأ غير متوقع.'}
        </p>
        <button
          type="button"
          className="btn btn-primary"
          onClick={() => void customersQuery.refetch()}
        >
          <RefreshCw size={17} />
          إعادة المحاولة
        </button>
      </div>
    );
  }

  const hasFilters = search.trim() !== '' || filter !== 'all';

  return (
    <div className="phase-page">
      <section className="summary-grid" aria-label="ملخص العملاء">
        <div className="summary-tile tone-primary">
          <span className="summary-icon">
            <Users size={20} />
          </span>
          <span>
            <strong>{formatNumber(customers.length)}</strong>
            <small>إجمالي العملاء</small>
          </span>
        </div>

        <div className="summary-tile tone-success">
          <span className="summary-icon">
            <UserPlus size={20} />
          </span>
          <span>
            <strong>{formatNumber(stats.newThisMonth)}</strong>
            <small>عملاء جدد هذا الشهر</small>
          </span>
        </div>

        <div className="summary-tile tone-warning">
          <span className="summary-icon">
            <ShoppingBag size={20} />
          </span>
          <span>
            <strong>{formatNumber(stats.withOrders)}</strong>
            <small>عملاء لديهم طلبات</small>
          </span>
        </div>

        <div className="summary-tile tone-coral">
          <span className="summary-icon">
            <Wallet size={20} />
          </span>
          <span>
            <strong>{formatPrice(stats.totalSpent)}</strong>
            <small>إجمالي مشتريات العملاء</small>
          </span>
        </div>
      </section>

      <section className="card toolbar-card">
        <div className="toolbar-top">
          <div className="search-box">
            <Search size={18} />
            <input
              type="search"
              value={search}
              onChange={(event) => setSearch(event.target.value)}
              placeholder="ابحث بالاسم أو البريد أو الهاتف أو رقم العميل…"
              aria-label="بحث عن عميل"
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

          <button
            type="button"
            className="icon-button"
            onClick={() => void customersQuery.refetch()}
            disabled={customersQuery.isFetching}
            title="تحديث القائمة"
            aria-label="تحديث القائمة"
          >
            <RefreshCw
              size={18}
              className={customersQuery.isFetching ? 'spin' : undefined}
            />
          </button>

          <span className="toolbar-result">
            {formatNumber(filtered.length)} نتيجة
          </span>
        </div>

        <div className="toolbar-bottom">
          <div className="filter-group">
            <span className="filter-label">العرض</span>
            {(
              [
                ['all', 'كل العملاء'],
                ['with_orders', 'لديهم طلبات'],
                ['new_month', 'جدد هذا الشهر'],
              ] as Array<[CustomerFilter, string]>
            ).map(([value, label]) => (
              <button
                key={value}
                type="button"
                className={`chip${filter === value ? ' active' : ''}`}
                onClick={() => setFilter(value)}
              >
                {label}
              </button>
            ))}
          </div>

          {hasFilters ? (
            <button
              type="button"
              className="btn btn-ghost btn-sm"
              onClick={resetFilters}
            >
              <FilterX size={15} />
              مسح الفلاتر
            </button>
          ) : null}
        </div>
      </section>

      <section className="card data-card">
        {filtered.length === 0 ? (
          <EmptyState
            icon={hasFilters ? FilterX : Users}
            title={hasFilters ? 'لا يوجد عملاء مطابقون' : 'لا يوجد عملاء بعد'}
            text={
              hasFilters
                ? 'جرّب تغيير البحث أو العرض للعثور على العميل.'
                : 'سيظهر هنا العملاء المسجلون في تطبيق Pharmeasy.'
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
              ) : undefined
            }
          />
        ) : (
          <>
            <div className="table-scroll desktop-table">
              <table className="data-table phase-table customers-table">
                <thead>
                  <tr>
                    <th>العميل</th>
                    <th>الهاتف</th>
                    <th>الطلبات</th>
                    <th>إجمالي المشتريات</th>
                    <th>آخر طلب</th>
                    <th>تاريخ التسجيل</th>
                    <th aria-label="إجراءات" />
                  </tr>
                </thead>
                <tbody>
                  {pageItems.map((customer) => (
                    <CustomerRow
                      key={customer.id}
                      customer={customer}
                      onOpen={() => setSelectedId(customer.id)}
                    />
                  ))}
                </tbody>
              </table>
            </div>

            <div className="phase-mobile-list">
              {pageItems.map((customer) => (
                <CustomerMobileCard
                  key={customer.id}
                  customer={customer}
                  onOpen={() => setSelectedId(customer.id)}
                />
              ))}
            </div>

            <Pagination
              page={safePage}
              pageCount={pageCount}
              total={filtered.length}
              pageSize={PAGE_SIZE}
              onPageChange={setPage}
            />
          </>
        )}
      </section>

      <CustomerModal
        profileId={selectedId}
        onClose={() => setSelectedId(null)}
      />
    </div>
  );
}

function CustomerRow({
  customer,
  onOpen,
}: {
  customer: CustomerSummary;
  onOpen: () => void;
}) {
  return (
    <tr className="clickable-row" onClick={onOpen}>
      <td>
        <div className="person-cell">
          <span className="avatar">{initials(customer.name)}</span>
          <div className="person-info">
            <strong>{customer.name || 'بدون اسم'}</strong>
            <small>{customer.email}</small>
          </div>
        </div>
      </td>
      <td className="phone-cell">{customer.phone || '—'}</td>
      <td>
        <span className="count-pill">{formatNumber(customer.orderCount)}</span>
      </td>
      <td className="money-cell">{formatPrice(customer.totalSpent)}</td>
      <td className="date-cell">
        {customer.lastOrderAt
          ? formatRelative(customer.lastOrderAt)
          : 'لا يوجد'}
      </td>
      <td className="date-cell">{formatShortDate(customer.created_at)}</td>
      <td>
        <button
          type="button"
          className="btn btn-ghost btn-sm"
          onClick={(event) => {
            event.stopPropagation();
            onOpen();
          }}
        >
          عرض الملف
        </button>
      </td>
    </tr>
  );
}

function CustomerMobileCard({
  customer,
  onOpen,
}: {
  customer: CustomerSummary;
  onOpen: () => void;
}) {
  return (
    <article className="phase-mobile-card">
      <div className="order-mobile-head">
        <div className="person-cell">
          <span className="avatar">{initials(customer.name)}</span>
          <div className="person-info">
            <strong>{customer.name || 'بدون اسم'}</strong>
            <small>{customer.email}</small>
            <small>{customer.phone || 'لا يوجد رقم'}</small>
          </div>
        </div>
      </div>

      <div className="phase-mobile-meta">
        <div>
          <span>الطلبات</span>
          <strong>{formatNumber(customer.orderCount)}</strong>
        </div>
        <div>
          <span>المشتريات</span>
          <strong>{formatPrice(customer.totalSpent)}</strong>
        </div>
        <div>
          <span>آخر طلب</span>
          <strong>
            {customer.lastOrderAt
              ? formatRelative(customer.lastOrderAt)
              : 'لا يوجد'}
          </strong>
        </div>
      </div>

      <div className="phase-mobile-actions">
        <button type="button" className="btn btn-primary btn-sm" onClick={onOpen}>
          عرض الملف
        </button>
      </div>
    </article>
  );
}
