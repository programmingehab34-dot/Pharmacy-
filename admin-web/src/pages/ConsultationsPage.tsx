import { useEffect, useMemo, useState } from 'react';
import { useQuery, useQueryClient } from '@tanstack/react-query';
import {
  AlertTriangle,
  Bell,
  Clock3,
  FilterX,
  MessageSquare,
  RefreshCw,
  Search,
  X,
} from 'lucide-react';
import { EmptyState } from '../components/EmptyState';
import { Pagination } from '../components/Pagination';
import { StatusPill } from '../components/StatusPill';
import { ConsultationModal } from '../components/ConsultationModal';
import { fetchConsultations } from '../lib/api';
import { CONSULTATION_STATUS_META, PAGE_SIZE } from '../lib/constants';
import {
  formatNumber,
  formatRelative,
  initials,
  truncate,
} from '../lib/format';
import { supabase } from '../lib/supabase';
import type { Consultation, ConsultationStatus } from '../lib/types';

type InboxFilter =
  | ConsultationStatus
  | 'all'
  | 'unread'
  | 'waiting';

const FILTERS: Array<[InboxFilter, string]> = [
  ['all', 'الكل'],
  ['unread', 'غير مقروء'],
  ['waiting', 'بانتظار الرد'],
  ['pending', 'جديدة'],
  ['accepted', 'قيد المتابعة'],
  ['completed', 'مكتملة'],
  ['cancelled', 'ملغاة'],
];

const isClosed = (consultation: Consultation) =>
  consultation.status === 'completed' || consultation.status === 'cancelled';

const unreadCount = (consultation: Consultation) =>
  consultation.pharmacist_unread_count ?? 0;

const isWaiting = (consultation: Consultation) =>
  !isClosed(consultation) &&
  consultation.last_message_sender === 'user';

const lastActivity = (consultation: Consultation) =>
  consultation.last_message_at || consultation.created_at;

const previewOf = (consultation: Consultation) => {
  const preview = (consultation.last_message_preview ?? '').trim();
  if (preview) return preview;
  if ((consultation.notes ?? '').trim()) return consultation.notes;
  if ((consultation.topic ?? '').trim()) return consultation.topic;
  return 'ابدأ المحادثة مع المريض';
};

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
  const queryClient = useQueryClient();
  const [search, setSearch] = useState('');
  const [filter, setFilter] = useState<InboxFilter>('all');
  const [page, setPage] = useState(1);
  const [selectedId, setSelectedId] = useState<number | null>(null);

  const consultationsQuery = useQuery({
    queryKey: ['consultations'],
    queryFn: fetchConsultations,
    refetchInterval: 60_000,
  });

  const consultations = consultationsQuery.data ?? [];

  useEffect(() => {
    const channel = supabase
      .channel('admin-consultations-inbox')
      .on(
        'postgres_changes',
        { event: '*', schema: 'public', table: 'consultations' },
        () => {
          void queryClient.invalidateQueries({ queryKey: ['consultations'] });
          void queryClient.invalidateQueries({ queryKey: ['dashboard'] });
        },
      )
      .on(
        'postgres_changes',
        { event: '*', schema: 'public', table: 'consultation_messages' },
        () => {
          void queryClient.invalidateQueries({ queryKey: ['consultations'] });
        },
      )
      .subscribe();

    return () => {
      void supabase.removeChannel(channel);
    };
  }, [queryClient]);

  // ظهور "الصيدلاني متصل الآن" في تطبيق المرضى أثناء فتح لوحة المحادثات.
  useEffect(() => {
    const presence = supabase.channel('pharmacy-presence', {
      config: {
        presence: {
          key: `admin-web-${Date.now()}-${Math.random().toString(36).slice(2, 7)}`,
        },
      },
    });
    presence.subscribe((status) => {
      if (status === 'SUBSCRIBED') {
        void presence.track({
          role: 'pharmacist',
          source: 'admin-web',
          at: new Date().toISOString(),
        });
      }
    });
    return () => {
      void supabase.removeChannel(presence);
    };
  }, []);

  useEffect(() => {
    setPage(1);
  }, [search, filter]);

  const sorted = useMemo(
    () =>
      [...consultations].sort(
        (a, b) =>
          new Date(lastActivity(b)).getTime() -
          new Date(lastActivity(a)).getTime(),
      ),
    [consultations],
  );

  const filtered = useMemo(() => {
    const query = search.trim().toLowerCase();
    return sorted.filter((consultation) => {
      const matchesFilter = (() => {
        if (filter === 'all') return true;
        if (filter === 'unread') return unreadCount(consultation) > 0;
        if (filter === 'waiting') return isWaiting(consultation);
        return consultation.status === filter;
      })();
      if (!matchesFilter) return false;
      if (!query) return true;
      return (
        String(consultation.id) === query ||
        consultation.topic.toLowerCase().includes(query) ||
        consultation.notes.toLowerCase().includes(query) ||
        previewOf(consultation).toLowerCase().includes(query) ||
        consultation.customer?.name.toLowerCase().includes(query) ||
        consultation.customer?.email.toLowerCase().includes(query) ||
        consultation.customer?.phone.toLowerCase().includes(query)
      );
    });
  }, [sorted, search, filter]);

  const counts = useMemo(() => {
    const result: Record<InboxFilter, number> = {
      all: consultations.length,
      unread: 0,
      waiting: 0,
      pending: 0,
      accepted: 0,
      completed: 0,
      cancelled: 0,
    };
    for (const consultation of consultations) {
      result[consultation.status] += 1;
      if (unreadCount(consultation) > 0) result.unread += 1;
      if (isWaiting(consultation)) result.waiting += 1;
    }
    return result;
  }, [consultations]);

  const pageCount = Math.max(1, Math.ceil(filtered.length / PAGE_SIZE));
  const safePage = Math.min(page, pageCount);
  const pageItems = filtered.slice(
    (safePage - 1) * PAGE_SIZE,
    safePage * PAGE_SIZE,
  );

  const selected =
    consultations.find((consultation) => consultation.id === selectedId) ??
    null;

  const resetFilters = () => {
    setSearch('');
    setFilter('all');
  };

  if (consultationsQuery.isLoading) return <ConsultationsSkeleton />;

  if (consultationsQuery.isError) {
    return (
      <div className="card error-card">
        <span className="error-card-icon">
          <AlertTriangle size={26} />
        </span>
        <h2>تعذّر تحميل المحادثات</h2>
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

  const hasFilters = search.trim() !== '' || filter !== 'all';

  return (
    <div className="phase-page">
      <section className="summary-grid" aria-label="ملخص المحادثات">
        <button
          type="button"
          className={`summary-tile tone-primary as-button${
            filter === 'all' ? ' selected' : ''
          }`}
          onClick={() => setFilter('all')}
        >
          <span className="summary-icon">
            <MessageSquare size={20} />
          </span>
          <span>
            <strong>{formatNumber(counts.all)}</strong>
            <small>إجمالي المحادثات</small>
            <em className="summary-extra">{counts.cancelled} ملغاة</em>
          </span>
        </button>

        <button
          type="button"
          className={`summary-tile tone-coral as-button${
            filter === 'unread' ? ' selected' : ''
          }`}
          onClick={() => setFilter('unread')}
        >
          <span className="summary-icon">
            <Bell size={20} />
          </span>
          <span>
            <strong>{formatNumber(counts.unread)}</strong>
            <small>محادثات غير مقروءة</small>
            <em className="summary-extra">رسائل جديدة من المرضى</em>
          </span>
        </button>

        <button
          type="button"
          className={`summary-tile tone-warning as-button${
            filter === 'waiting' ? ' selected' : ''
          }`}
          onClick={() => setFilter('waiting')}
        >
          <span className="summary-icon">
            <Clock3 size={20} />
          </span>
          <span>
            <strong>{formatNumber(counts.waiting)}</strong>
            <small>بانتظار الرد</small>
            <em className="summary-extra">آخر رسالة من المريض</em>
          </span>
        </button>

        <button
          type="button"
          className={`summary-tile tone-success as-button${
            filter === 'accepted' ? ' selected' : ''
          }`}
          onClick={() => setFilter('accepted')}
        >
          <span className="summary-icon">
            <MessageSquare size={20} />
          </span>
          <span>
            <strong>{formatNumber(counts.accepted)}</strong>
            <small>قيد المتابعة</small>
            <em className="summary-extra">محادثات جارية</em>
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
              placeholder="ابحث باسم المريض أو آخر رسالة أو رقم المحادثة…"
              aria-label="بحث في المحادثات"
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
            {formatNumber(filtered.length)} محادثة
          </span>
        </div>

        <div className="toolbar-bottom">
          <div className="filter-group">
            <span className="filter-label">تصفية</span>
            {FILTERS.map(([value, label]) => (
              <button
                key={value}
                type="button"
                className={`chip${filter === value ? ' active' : ''}`}
                onClick={() => setFilter(value)}
              >
                {label}
                {value === 'unread' && counts.unread > 0
                  ? ` (${counts.unread})`
                  : ''}
                {value === 'waiting' && counts.waiting > 0
                  ? ` (${counts.waiting})`
                  : ''}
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
                ? 'لا توجد محادثات مطابقة'
                : 'لا توجد محادثات بعد'
            }
            text={
              hasFilters
                ? 'جرّب تغيير البحث أو التصفية للعثور على المحادثة.'
                : 'ستظهر هنا محادثات المرضى القادمة من تطبيق العملاء.'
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
                    <th>المريض</th>
                    <th>آخر رسالة</th>
                    <th>النشاط</th>
                    <th>الحالة</th>
                    <th>تاريخ البدء</th>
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
  const unread = unreadCount(consultation);
  return (
    <tr className={`clickable-row${unread > 0 ? ' unread-row' : ''}`} onClick={onOpen}>
      <td>
        <div className="person-cell">
          <span className="avatar small">
            {initials(consultation.customer?.name || 'مريض')}
          </span>
          <div className="person-info">
            <strong>
              {consultation.customer?.name || 'مريض'}
              {unread > 0 ? (
                <span className="unread-badge">{unread > 99 ? '99+' : unread}</span>
              ) : null}
            </strong>
            <small>{consultation.customer?.email || '—'}</small>
          </div>
        </div>
      </td>
      <td>
        <div className="inbox-preview">
          <strong>{truncate(previewOf(consultation), 64)}</strong>
          <small>{consultation.topic || 'استشارة صيدلانية'}</small>
        </div>
      </td>
      <td className="date-cell">
        <div className="inbox-activity">
          <strong>{formatRelative(lastActivity(consultation))}</strong>
          {isWaiting(consultation) ? <small>بانتظار ردك</small> : null}
        </div>
      </td>
      <td>
        {isWaiting(consultation) ? (
          <StatusPill label="بانتظار الرد" tone="warning" />
        ) : (
          <StatusPill label={meta.label} tone={meta.tone} />
        )}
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
          aria-label={`فتح المحادثة ${consultation.id}`}
          title="فتح المحادثة"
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
  const unread = unreadCount(consultation);
  return (
    <article className={`phase-mobile-card${unread > 0 ? ' unread-row' : ''}`}>
      <div className="order-mobile-head">
        <div className="person-cell">
          <span className="avatar small">
            {initials(consultation.customer?.name || 'مريض')}
          </span>
          <div className="person-info">
            <strong>
              {consultation.customer?.name || 'مريض'}
              {unread > 0 ? (
                <span className="unread-badge">{unread > 99 ? '99+' : unread}</span>
              ) : null}
            </strong>
            <small>{consultation.customer?.email || '—'}</small>
          </div>
        </div>
        {isWaiting(consultation) ? (
          <StatusPill label="بانتظار الرد" tone="warning" />
        ) : (
          <StatusPill label={meta.label} tone={meta.tone} />
        )}
      </div>

      <div className="mobile-topic">
        <strong>{truncate(previewOf(consultation), 90)}</strong>
        <p>{consultation.topic || 'استشارة صيدلانية'}</p>
      </div>

      <div className="phase-mobile-meta">
        <div>
          <span>آخر رسالة</span>
          <strong>{formatRelative(lastActivity(consultation))}</strong>
        </div>
        <div>
          <span>تاريخ البدء</span>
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
