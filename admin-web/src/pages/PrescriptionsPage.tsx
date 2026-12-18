import { useAuth } from '../auth/AuthProvider';
import { useEffect, useMemo, useState } from 'react';
import { useQuery } from '@tanstack/react-query';
import {
  AlertTriangle,
  CheckCircle2,
  Clock3,
  Eye,
  FileText,
  FilterX,
  Image as ImageIcon,
  RefreshCw,
  Search,
  X,
} from 'lucide-react';
import { EmptyState } from '../components/EmptyState';
import { Pagination } from '../components/Pagination';
import { StatusPill } from '../components/StatusPill';
import { PrescriptionModal } from '../components/PrescriptionModal';
import { fetchPrescriptions } from '../lib/api';
import {
  PAGE_SIZE,
  PRESCRIPTION_STATUSES,
  PRESCRIPTION_STATUS_META,
} from '../lib/constants';
import {
  formatDate,
  formatNumber,
  formatRelative,
  initials,
  truncate,
} from '../lib/format';
import type { Prescription, PrescriptionStatus } from '../lib/types';

type StatusFilter = PrescriptionStatus | 'all';

function PrescriptionsSkeleton() {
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

export function PrescriptionsPage() {
  const { activePharmacyId } = useAuth();
  const [search, setSearch] = useState('');
  const [status, setStatus] = useState<StatusFilter>('all');
  const [page, setPage] = useState(1);
  const [selectedId, setSelectedId] = useState<number | null>(null);

  const prescriptionsQuery = useQuery({
    queryKey: ['prescriptions', activePharmacyId],
    queryFn: () => fetchPrescriptions(),
    refetchInterval: 30_000,
  });

  const prescriptions = prescriptionsQuery.data ?? [];

  useEffect(() => {
    setPage(1);
  }, [search, status]);

  const filtered = useMemo(() => {
    const query = search.trim().toLowerCase();
    return prescriptions.filter((prescription) => {
      const matchesStatus =
        status === 'all' || prescription.status === status;
      const matchesSearch =
        !query ||
        String(prescription.id) === query ||
        prescription.notes.toLowerCase().includes(query) ||
        prescription.customer?.name.toLowerCase().includes(query) ||
        prescription.customer?.email.toLowerCase().includes(query) ||
        prescription.customer?.phone.toLowerCase().includes(query);
      return matchesStatus && matchesSearch;
    });
  }, [prescriptions, search, status]);

  const pageCount = Math.max(1, Math.ceil(filtered.length / PAGE_SIZE));
  const safePage = Math.min(page, pageCount);
  const pageItems = filtered.slice(
    (safePage - 1) * PAGE_SIZE,
    safePage * PAGE_SIZE,
  );

  const counts = useMemo(() => {
    const result: Record<StatusFilter, number> = {
      all: prescriptions.length,
      pending: 0,
      reviewing: 0,
      approved: 0,
      rejected: 0,
      ready: 0,
    };
    for (const prescription of prescriptions) {
      result[prescription.status] += 1;
    }
    return result;
  }, [prescriptions]);

  const selected =
    prescriptions.find((prescription) => prescription.id === selectedId) ??
    null;

  const resetFilters = () => {
    setSearch('');
    setStatus('all');
  };

  if (prescriptionsQuery.isLoading) return <PrescriptionsSkeleton />;

  if (prescriptionsQuery.isError) {
    return (
      <div className="card error-card">
        <span className="error-card-icon">
          <AlertTriangle size={26} />
        </span>
        <h2>تعذّر تحميل الوصفات الطبية</h2>
        <p>
          {prescriptionsQuery.error instanceof Error
            ? prescriptionsQuery.error.message
            : 'حدث خطأ غير متوقع.'}
        </p>
        <button
          type="button"
          className="btn btn-primary"
          onClick={() => void prescriptionsQuery.refetch()}
        >
          <RefreshCw size={17} />
          إعادة المحاولة
        </button>
      </div>
    );
  }

  const hasFilters = search.trim() !== '' || status !== 'all';

  return (
    <div className="phase-page">
      <section className="summary-grid" aria-label="ملخص الوصفات">
        <button
          type="button"
          className={`summary-tile tone-primary as-button${
            status === 'all' ? ' selected' : ''
          }`}
          onClick={() => setStatus('all')}
        >
          <span className="summary-icon">
            <FileText size={20} />
          </span>
          <span>
            <strong>{formatNumber(counts.all)}</strong>
            <small>إجمالي الوصفات</small>
            <em className="summary-extra">{counts.rejected} مرفوضة</em>
          </span>
        </button>

        <button
          type="button"
          className={`summary-tile tone-warning as-button${
            status === 'pending' ? ' selected' : ''
          }`}
          onClick={() => setStatus('pending')}
        >
          <span className="summary-icon">
            <Clock3 size={20} />
          </span>
          <span>
            <strong>{formatNumber(counts.pending)}</strong>
            <small>بانتظار المراجعة</small>
          </span>
        </button>

        <button
          type="button"
          className={`summary-tile tone-coral as-button${
            status === 'reviewing' ? ' selected' : ''
          }`}
          onClick={() => setStatus('reviewing')}
        >
          <span className="summary-icon">
            <Eye size={20} />
          </span>
          <span>
            <strong>{formatNumber(counts.reviewing)}</strong>
            <small>قيد المراجعة</small>
          </span>
        </button>

        <button
          type="button"
          className={`summary-tile tone-success as-button${
            status === 'ready' ? ' selected' : ''
          }`}
          onClick={() => setStatus('ready')}
        >
          <span className="summary-icon">
            <CheckCircle2 size={20} />
          </span>
          <span>
            <strong>{formatNumber(counts.ready)}</strong>
            <small>جاهزة للتسليم</small>
            <em className="summary-extra">{counts.approved} معتمدة</em>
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
              placeholder="ابحث باسم العميل أو الملاحظات أو رقم الوصفة…"
              aria-label="بحث في الوصفات"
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
            onClick={() => void prescriptionsQuery.refetch()}
            disabled={prescriptionsQuery.isFetching}
            title="تحديث القائمة"
            aria-label="تحديث القائمة"
          >
            <RefreshCw
              size={18}
              className={prescriptionsQuery.isFetching ? 'spin' : undefined}
            />
          </button>

          <span className="toolbar-result">
            {formatNumber(filtered.length)} نتيجة
          </span>
        </div>

        <div className="toolbar-bottom">
          <div className="filter-group">
            <span className="filter-label">الحالة</span>
            <button
              type="button"
              className={`chip${status === 'all' ? ' active' : ''}`}
              onClick={() => setStatus('all')}
            >
              الكل
            </button>
            {PRESCRIPTION_STATUSES.map((item) => (
              <button
                key={item}
                type="button"
                className={`chip${status === item ? ' active' : ''}`}
                onClick={() => setStatus(item)}
              >
                {PRESCRIPTION_STATUS_META[item].label}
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
            icon={hasFilters ? FilterX : FileText}
            title={
              hasFilters ? 'لا توجد وصفات مطابقة' : 'لا توجد وصفات بعد'
            }
            text={
              hasFilters
                ? 'جرّب تغيير البحث أو الحالة للعثور على الوصفة.'
                : 'ستظهر هنا الوصفات الطبية المرفوعة من تطبيق العملاء.'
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
              <table className="data-table phase-table prescriptions-table">
                <thead>
                  <tr>
                    <th>العميل</th>
                    <th>ملاحظات العميل</th>
                    <th>المرفق</th>
                    <th>الحالة</th>
                    <th>تاريخ الإرسال</th>
                    <th aria-label="إجراءات" />
                  </tr>
                </thead>
                <tbody>
                  {pageItems.map((prescription) => (
                    <PrescriptionRow
                      key={prescription.id}
                      prescription={prescription}
                      onOpen={() => setSelectedId(prescription.id)}
                    />
                  ))}
                </tbody>
              </table>
            </div>

            <div className="phase-mobile-list">
              {pageItems.map((prescription) => (
                <PrescriptionMobileCard
                  key={prescription.id}
                  prescription={prescription}
                  onOpen={() => setSelectedId(prescription.id)}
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

      <PrescriptionModal
        prescription={selected}
        onClose={() => setSelectedId(null)}
      />
    </div>
  );
}

function PrescriptionRow({
  prescription,
  onOpen,
}: {
  prescription: Prescription;
  onOpen: () => void;
}) {
  const meta = PRESCRIPTION_STATUS_META[prescription.status];
  const hasImage = Boolean(prescription.image_path || prescription.image_url);
  return (
    <tr className="clickable-row" onClick={onOpen}>
      <td>
        <div className="person-cell">
          <span className="avatar small">
            {initials(prescription.customer?.name || 'عميل')}
          </span>
          <div className="person-info">
            <strong>{prescription.customer?.name || 'عميل'}</strong>
            <small>{prescription.customer?.email || '—'}</small>
          </div>
        </div>
      </td>
      <td className="muted-cell">
        <div className="topic-cell">
          <strong>{truncate(prescription.notes || 'بدون ملاحظات', 80)}</strong>
          <small>#{prescription.id}</small>
        </div>
      </td>
      <td>
        <span className={`attachment-badge${hasImage ? '' : ' empty'}`}>
          <ImageIcon size={14} />
          {hasImage ? 'صورة مرفقة' : 'بدون صورة'}
        </span>
      </td>
      <td>
        <StatusPill label={meta.label} tone={meta.tone} />
      </td>
      <td className="date-cell">{formatRelative(prescription.created_at)}</td>
      <td>
        <button
          type="button"
          className="btn btn-ghost btn-sm"
          onClick={(event) => {
            event.stopPropagation();
            onOpen();
          }}
        >
          <Eye size={15} />
          مراجعة
        </button>
      </td>
    </tr>
  );
}

function PrescriptionMobileCard({
  prescription,
  onOpen,
}: {
  prescription: Prescription;
  onOpen: () => void;
}) {
  const meta = PRESCRIPTION_STATUS_META[prescription.status];
  const hasImage = Boolean(prescription.image_path || prescription.image_url);
  return (
    <article className="phase-mobile-card">
      <div className="order-mobile-head">
        <div className="person-cell">
          <span className="avatar small">
            {initials(prescription.customer?.name || 'عميل')}
          </span>
          <div className="person-info">
            <strong>{prescription.customer?.name || 'عميل'}</strong>
            <small>{prescription.customer?.email || '—'}</small>
          </div>
        </div>
        <StatusPill label={meta.label} tone={meta.tone} />
      </div>

      <div className="mobile-topic">
        <strong>ملاحظات العميل</strong>
        <p>{truncate(prescription.notes || 'بدون ملاحظات', 120)}</p>
      </div>

      <div className="phase-mobile-meta">
        <div>
          <span>المرفق</span>
          <strong>{hasImage ? 'صورة مرفقة' : 'بدون صورة'}</strong>
        </div>
        <div>
          <span>تاريخ الإرسال</span>
          <strong>{formatDate(prescription.created_at)}</strong>
        </div>
        <div>
          <span>الرقم</span>
          <strong>#{prescription.id}</strong>
        </div>
      </div>

      <div className="phase-mobile-actions">
        <button type="button" className="btn btn-primary btn-sm" onClick={onOpen}>
          <Eye size={16} />
          مراجعة الوصفة
        </button>
      </div>
    </article>
  );
}
