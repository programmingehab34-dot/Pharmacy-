import { useEffect, useMemo, useState } from 'react';
import { useQuery } from '@tanstack/react-query';
import {
  AlertTriangle,
  CheckCircle2,
  Clock3,
  FilterX,
  MessageSquare,
  RefreshCw,
  Search,
  X,
  XCircle,
} from 'lucide-react';
import { EmptyState } from '../components/EmptyState';
import { Pagination } from '../components/Pagination';
import { StatusPill } from '../components/StatusPill';
import { ConsultationModal } from '../components/ConsultationModal';
import { fetchConsultations } from '../lib/api';
import {
  CONSULTATION_STATUSES,
  CONSULTATION_STATUS_META,
  PAGE_SIZE,
} from '../lib/constants';
import {
  formatDate,
  formatNumber,
  formatRelative,
  initials,
  truncate,
} from '../lib/format';
import type { Consultation, ConsultationStatus } from '../lib/types';

type StatusFilter = ConsultationStatus | 'all';

const STATUS_FILTERS: Array<[StatusFilter, string]> = [
  ['all', 'الكل'],
  ...CONSULTATION_STATUSES.map(
    (item): [StatusFilter, string] => [
      item,
      CONSULTATION_STATUS_META[item].label,
    ],
  ),
];

function ConsultationsSkeleton() {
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

export function ConsultationsPage() {
  const [search, setSearch] = useState('');
  const [status, setStatus] = useState<StatusFilter>('all');
  const [page, setPage] = useState(1);
  const [selectedId, setSelectedId] = useState<number | null>(null);

  const consultationsQuery = useQuery({
    queryKey: ['consultations'],
    queryFn: fetchConsultations,
    refetchInterval: 30_000,
  });

  const consultations = consultationsQuery.data ?? [];

  useEffect(() => {
    setPage(1);
  }, [search, status]);

  const filtered = useMemo(() => {
    const query = search.trim().toLowerCase();
    return consultations.filter((consultation) => {
      const matchesStatus =
        status === 'all' || consultation.status === status;
      const matchesSearch =
        !query ||
        String(consultation.id) === query ||
        consultation.topic.toLowerCase().includes(query) ||
        consultation.notes.toLowerCase().includes(query) ||
        consultation.customer?.name.toLowerCase().includes(query) ||
        consultation.customer?.email.toLowerCase().includes(query) ||
        consultation.customer?.phone.toLowerCase().includes(query);
      return matchesStatus && matchesSearch;
    });
  }, [consultations, search, status]);

  const pageCount = Math.max(1, Math.ceil(filtered.length / PAGE_SIZE));
  const safePage = Math.min(page, pageCount);
  const pageItems = filtered.slice(
    (safePage - 1) * PAGE_SIZE,
    safePage * PAGE_SIZE,
  );

  const counts = useMemo(() => {
    const result: Record<StatusFilter, number> = {
      all: consultations.length,
      pending: 0,
      accepted: 0,
      completed: 0,
      cancelled: 0,
    };
    for (const consultation of consultations) {
      result[consultation.status] += 1;
    }
    return result;
  }, [consultations]);

  const selected =
    consultations.find((consultation) => consultation.id === selectedId) ??
    null;

  const resetFilters = () => {
    setSearch('');
    setStatus('all');
  };

  if (consultationsQuery.isLoading) return <ConsultationsSkeleton />;

  if (consultationsQuery.isError) {
    return (
      <div className="card error-card">
        <span className="error-card-icon">
          <AlertTriangle size={26} />
        </span>
        <h2>تعذّر تحميل الاستشارات</h2>
        <p>
          {consultationsQuery.error instanceof Error
            ? consultationsQuery.error.message
            : 'حدث خطأ غير متوقع.'}
        </p>
        <button
          type="button"
          className="btn btn-primary"
          onClick={() => void consultationsQuery.refetch()}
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
      <section className="summary-grid" aria-label="ملخص الاستشارات">
        <button
          type="button"
          className={`summary-tile tone-primary as-button${
            status === 'all' ? ' selected' : ''
          }`}
          onClick={() => setStatus('all')}
        >
          <span className="summary-icon">
            <MessageSquare size={20} />
          </span>
          <span>
            <strong>{formatNumber(counts.all)}</strong>
            <small>إجمالي الاستشارات</small>
            <em className="summary-extra">{counts.cancelled} ملغاة</em>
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
            <small>بانتظار القبول</small>
          </span>
        </button>

        <button
          type="button"
          className={`summary-tile tone-success as-button${
            status === 'accepted' ? ' selected' : ''
          }`}
          onClick={() => setStatus('accepted')}
        >
          <span className="summary-icon">
            <CheckCircle2 size={20} />
          </span>
          <span>
            <strong>{formatNumber(counts.accepted)}</strong>
            <small>مقبولة وجارية</small>
          </span>
        </button>

        <button
          type="button"
          className={`summary-tile tone-coral as-button${
            status === 'completed' ? ' selected' : ''
          }`}
          onClick={() => setStatus('completed')}
        >
          <span className="summary-icon">
            <XCircle size={20} />
          </span>
          <span>
            <strong>{formatNumber(counts.completed)}</strong>
            <small>مكتملة</small>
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
              placeholder="ابحث باسم العميل أو الموضوع أو رقم الاستشارة…"
              aria-label="بحث في الاستشارات"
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
            onClick={() => void consultationsQuery.refetch()}
            disabled={consultationsQuery.isFetching}
            title="تحديث القائمة"
            aria-label="تحديث القائمة"
          >
            <RefreshCw
              size={18}
              className={consultationsQuery.isFetching ? 'spin' : undefined}
            />
          </button>

          <span className="toolbar-result">
            {formatNumber(filtered.length)} نتيجة
          </span>
        </div>

        <div className="toolbar-bottom">
          <div className="filter-group">
            <span className="filter-label">الحالة</span>
            {STATUS_FILTERS.map(([value, label]) => (
              <button
                key={value}
                type="button"
                className={`chip${status === value ? ' active' : ''}`}
                onClick={() => setStatus(value)}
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
            icon={hasFilters ? FilterX : MessageSquare}
            title={
              hasFilters
                ? 'لا توجد استشارات مطابقة'
                : 'لا توجد استشارات بعد'
            }
            text={
              hasFilters
                ? 'جرّب تغيير البحث أو الحالة للعثور على الاستشارة.'
                : 'ستظهر هنا طلبات الاستشارة القادمة من تطبيق العملاء.'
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
              <table className="data-table phase-table consultations-table">
                <thead>
                  <tr>
                    <th>العميل</th>
                    <th>الموضوع</th>
                    <th>وصف الحالة</th>
                    <th>الموعد</th>
                    <th>الحالة</th>
                    <th>تاريخ الطلب</th>
                    <th aria-label="إجراءات" />
                  </tr>
                </thead>
                <tbody>
                  {pageItems.map((consultation) => (
                    <ConsultationRow
                      key={consultation.id}
                      consultation={consultation}
                      onOpen={() => setSelectedId(consultation.id)}
                    />
                  ))}
                </tbody>
              </table>
            </div>

            <div className="phase-mobile-list">
              {pageItems.map((consultation) => (
                <ConsultationMobileCard
                  key={consultation.id}
                  consultation={consultation}
                  onOpen={() => setSelectedId(consultation.id)}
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

      <ConsultationModal
        consultation={selected}
        onClose={() => setSelectedId(null)}
      />
    </div>
  );
}

function ConsultationRow({
  consultation,
  onOpen,
}: {
  consultation: Consultation;
  onOpen: () => void;
}) {
  const meta = CONSULTATION_STATUS_META[consultation.status];
  return (
    <tr className="clickable-row" onClick={onOpen}>
      <td>
        <div className="person-cell">
          <span className="avatar small">
            {initials(consultation.customer?.name || 'عميل')}
          </span>
          <div className="person-info">
            <strong>{consultation.customer?.name || 'عميل'}</strong>
            <small>{consultation.customer?.email || '—'}</small>
          </div>
        </div>
      </td>
      <td>
        <div className="topic-cell">
          <strong>{consultation.topic || 'استشارة دوائية'}</strong>
          <small>#{consultation.id}</small>
        </div>
      </td>
      <td className="muted-cell">{truncate(consultation.notes, 72)}</td>
      <td className="date-cell">
        {consultation.scheduled_at
          ? formatDate(consultation.scheduled_at)
          : 'غير محدد'}
      </td>
      <td>
        <StatusPill label={meta.label} tone={meta.tone} />
      </td>
      <td className="date-cell">{formatRelative(consultation.created_at)}</td>
      <td>
        <button
          type="button"
          className="icon-button ghost"
          onClick={(event) => {
            event.stopPropagation();
            onOpen();
          }}
          aria-label={`فتح الاستشارة ${consultation.id}`}
          title="فتح الاستشارة"
        >
          <MessageSquare size={17} />
        </button>
      </td>
    </tr>
  );
}

function ConsultationMobileCard({
  consultation,
  onOpen,
}: {
  consultation: Consultation;
  onOpen: () => void;
}) {
  const meta = CONSULTATION_STATUS_META[consultation.status];
  return (
    <article className="phase-mobile-card">
      <div className="order-mobile-head">
        <div className="person-cell">
          <span className="avatar small">
            {initials(consultation.customer?.name || 'عميل')}
          </span>
          <div className="person-info">
            <strong>{consultation.customer?.name || 'عميل'}</strong>
            <small>{consultation.customer?.email || '—'}</small>
          </div>
        </div>
        <StatusPill label={meta.label} tone={meta.tone} />
      </div>

      <div className="mobile-topic">
        <strong>{consultation.topic || 'استشارة دوائية'}</strong>
        <p>{truncate(consultation.notes, 110)}</p>
      </div>

      <div className="phase-mobile-meta">
        <div>
          <span>الموعد</span>
          <strong>
            {consultation.scheduled_at
              ? formatDate(consultation.scheduled_at)
              : 'غير محدد'}
          </strong>
        </div>
        <div>
          <span>تاريخ الطلب</span>
          <strong>{formatRelative(consultation.created_at)}</strong>
        </div>
        <div>
          <span>الرقم</span>
          <strong>#{consultation.id}</strong>
        </div>
      </div>

      <div className="phase-mobile-actions">
        <button type="button" className="btn btn-primary btn-sm" onClick={onOpen}>
          <MessageSquare size={16} />
          فتح المحادثة
        </button>
      </div>
    </article>
  );
}
