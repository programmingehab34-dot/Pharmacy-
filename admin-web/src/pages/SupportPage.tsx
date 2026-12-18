import { useAuth } from '../auth/AuthProvider';
import { useEffect, useMemo, useState } from 'react';
import { useQuery } from '@tanstack/react-query';
import {
  AlertTriangle,
  CheckCircle2,
  Clock3,
  FilterX,
  Headphones,
  MessageSquareReply,
  RefreshCw,
  Search,
  X,
} from 'lucide-react';
import { EmptyState } from '../components/EmptyState';
import { Pagination } from '../components/Pagination';
import { StatusPill } from '../components/StatusPill';
import { SupportTicketModal } from '../components/SupportTicketModal';
import { fetchSupportTickets } from '../lib/api';
import {
  PAGE_SIZE,
  TICKET_STATUSES,
  TICKET_STATUS_META,
} from '../lib/constants';
import {
  formatDate,
  formatNumber,
  formatRelative,
  initials,
  truncate,
} from '../lib/format';
import type { SupportTicket, TicketStatus } from '../lib/types';

type StatusFilter = TicketStatus | 'all';

function SupportSkeleton() {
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

export function SupportPage() {
  const { activePharmacyId } = useAuth();
  const [search, setSearch] = useState('');
  const [status, setStatus] = useState<StatusFilter>('all');
  const [page, setPage] = useState(1);
  const [selectedId, setSelectedId] = useState<number | null>(null);

  const ticketsQuery = useQuery({
    queryKey: ['support-tickets', activePharmacyId],
    queryFn: () => fetchSupportTickets(),
    refetchInterval: 30_000,
  });

  const tickets = ticketsQuery.data ?? [];

  useEffect(() => {
    setPage(1);
  }, [search, status]);

  const filtered = useMemo(() => {
    const query = search.trim().toLowerCase();
    return tickets.filter((ticket) => {
      const matchesStatus = status === 'all' || ticket.status === status;
      const matchesSearch =
        !query ||
        String(ticket.id) === query ||
        ticket.subject.toLowerCase().includes(query) ||
        ticket.message.toLowerCase().includes(query) ||
        ticket.customer?.name.toLowerCase().includes(query) ||
        ticket.customer?.email.toLowerCase().includes(query) ||
        ticket.customer?.phone.toLowerCase().includes(query);
      return matchesStatus && matchesSearch;
    });
  }, [tickets, search, status]);

  const pageCount = Math.max(1, Math.ceil(filtered.length / PAGE_SIZE));
  const safePage = Math.min(page, pageCount);
  const pageItems = filtered.slice(
    (safePage - 1) * PAGE_SIZE,
    safePage * PAGE_SIZE,
  );

  const counts = useMemo(() => {
    const result: Record<StatusFilter, number> = {
      all: tickets.length,
      open: 0,
      in_progress: 0,
      closed: 0,
    };
    for (const ticket of tickets) {
      result[ticket.status] += 1;
    }
    return result;
  }, [tickets]);

  const selected =
    tickets.find((ticket) => ticket.id === selectedId) ?? null;

  const resetFilters = () => {
    setSearch('');
    setStatus('all');
  };

  if (ticketsQuery.isLoading) return <SupportSkeleton />;

  if (ticketsQuery.isError) {
    return (
      <div className="card error-card">
        <span className="error-card-icon">
          <AlertTriangle size={26} />
        </span>
        <h2>تعذّر تحميل تذاكر الدعم</h2>
        <p>
          {ticketsQuery.error instanceof Error
            ? ticketsQuery.error.message
            : 'حدث خطأ غير متوقع.'}
        </p>
        <button
          type="button"
          className="btn btn-primary"
          onClick={() => void ticketsQuery.refetch()}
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
      <section className="summary-grid" aria-label="ملخص تذاكر الدعم">
        <button
          type="button"
          className={`summary-tile tone-primary as-button${
            status === 'all' ? ' selected' : ''
          }`}
          onClick={() => setStatus('all')}
        >
          <span className="summary-icon">
            <Headphones size={20} />
          </span>
          <span>
            <strong>{formatNumber(counts.all)}</strong>
            <small>إجمالي التذاكر</small>
          </span>
        </button>

        <button
          type="button"
          className={`summary-tile tone-warning as-button${
            status === 'open' ? ' selected' : ''
          }`}
          onClick={() => setStatus('open')}
        >
          <span className="summary-icon">
            <Clock3 size={20} />
          </span>
          <span>
            <strong>{formatNumber(counts.open)}</strong>
            <small>مفتوحة</small>
          </span>
        </button>

        <button
          type="button"
          className={`summary-tile tone-coral as-button${
            status === 'in_progress' ? ' selected' : ''
          }`}
          onClick={() => setStatus('in_progress')}
        >
          <span className="summary-icon">
            <MessageSquareReply size={20} />
          </span>
          <span>
            <strong>{formatNumber(counts.in_progress)}</strong>
            <small>قيد المعالجة</small>
          </span>
        </button>

        <button
          type="button"
          className={`summary-tile tone-success as-button${
            status === 'closed' ? ' selected' : ''
          }`}
          onClick={() => setStatus('closed')}
        >
          <span className="summary-icon">
            <CheckCircle2 size={20} />
          </span>
          <span>
            <strong>{formatNumber(counts.closed)}</strong>
            <small>مغلقة</small>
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
              placeholder="ابحث باسم العميل أو الموضوع أو نص الرسالة…"
              aria-label="بحث في تذاكر الدعم"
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
            onClick={() => void ticketsQuery.refetch()}
            disabled={ticketsQuery.isFetching}
            title="تحديث القائمة"
            aria-label="تحديث القائمة"
          >
            <RefreshCw
              size={18}
              className={ticketsQuery.isFetching ? 'spin' : undefined}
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
            {TICKET_STATUSES.map((item) => (
              <button
                key={item}
                type="button"
                className={`chip${status === item ? ' active' : ''}`}
                onClick={() => setStatus(item)}
              >
                {TICKET_STATUS_META[item].label}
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
            icon={hasFilters ? FilterX : Headphones}
            title={hasFilters ? 'لا توجد تذاكر مطابقة' : 'لا توجد تذاكر بعد'}
            text={
              hasFilters
                ? 'جرّب تغيير البحث أو الحالة للعثور على التذكرة.'
                : 'ستظهر هنا رسائل الدعم القادمة من تطبيق العملاء.'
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
              <table className="data-table phase-table support-table">
                <thead>
                  <tr>
                    <th>العميل</th>
                    <th>الموضوع</th>
                    <th>الرسالة</th>
                    <th>الحالة</th>
                    <th>تاريخ الإرسال</th>
                    <th aria-label="إجراءات" />
                  </tr>
                </thead>
                <tbody>
                  {pageItems.map((ticket) => (
                    <SupportRow
                      key={ticket.id}
                      ticket={ticket}
                      onOpen={() => setSelectedId(ticket.id)}
                    />
                  ))}
                </tbody>
              </table>
            </div>

            <div className="phase-mobile-list">
              {pageItems.map((ticket) => (
                <SupportMobileCard
                  key={ticket.id}
                  ticket={ticket}
                  onOpen={() => setSelectedId(ticket.id)}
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

      <SupportTicketModal
        ticket={selected}
        onClose={() => setSelectedId(null)}
      />
    </div>
  );
}

function SupportRow({
  ticket,
  onOpen,
}: {
  ticket: SupportTicket;
  onOpen: () => void;
}) {
  const meta = TICKET_STATUS_META[ticket.status];
  return (
    <tr className="clickable-row" onClick={onOpen}>
      <td>
        <div className="person-cell">
          <span className="avatar small">
            {initials(ticket.customer?.name || 'عميل')}
          </span>
          <div className="person-info">
            <strong>{ticket.customer?.name || 'عميل'}</strong>
            <small>{ticket.customer?.email || '—'}</small>
          </div>
        </div>
      </td>
      <td>
        <div className="topic-cell">
          <strong>{ticket.subject}</strong>
          <small>#{ticket.id}</small>
        </div>
      </td>
      <td className="muted-cell">{truncate(ticket.message, 90)}</td>
      <td>
        <StatusPill label={meta.label} tone={meta.tone} />
      </td>
      <td className="date-cell">{formatRelative(ticket.created_at)}</td>
      <td>
        <button
          type="button"
          className="btn btn-ghost btn-sm"
          onClick={(event) => {
            event.stopPropagation();
            onOpen();
          }}
        >
          <MessageSquareReply size={15} />
          فتح
        </button>
      </td>
    </tr>
  );
}

function SupportMobileCard({
  ticket,
  onOpen,
}: {
  ticket: SupportTicket;
  onOpen: () => void;
}) {
  const meta = TICKET_STATUS_META[ticket.status];
  return (
    <article className="phase-mobile-card">
      <div className="order-mobile-head">
        <div className="person-cell">
          <span className="avatar small">
            {initials(ticket.customer?.name || 'عميل')}
          </span>
          <div className="person-info">
            <strong>{ticket.customer?.name || 'عميل'}</strong>
            <small>{ticket.customer?.email || '—'}</small>
          </div>
        </div>
        <StatusPill label={meta.label} tone={meta.tone} />
      </div>

      <div className="mobile-topic">
        <strong>{ticket.subject}</strong>
        <p>{truncate(ticket.message, 120)}</p>
      </div>

      <div className="phase-mobile-meta">
        <div>
          <span>تاريخ الإرسال</span>
          <strong>{formatDate(ticket.created_at)}</strong>
        </div>
        <div>
          <span>الحالة</span>
          <strong>{meta.label}</strong>
        </div>
        <div>
          <span>الرقم</span>
          <strong>#{ticket.id}</strong>
        </div>
      </div>

      <div className="phase-mobile-actions">
        <button type="button" className="btn btn-primary btn-sm" onClick={onOpen}>
          <MessageSquareReply size={16} />
          فتح والرد
        </button>
      </div>
    </article>
  );
}
