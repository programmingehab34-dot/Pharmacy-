import { ChevronLeft, ChevronRight } from 'lucide-react';

interface PaginationProps {
  page: number;
  pageCount: number;
  total: number;
  pageSize: number;
  onPageChange: (page: number) => void;
}

export function Pagination({
  page,
  pageCount,
  total,
  pageSize,
  onPageChange,
}: PaginationProps) {
  if (total === 0) return null;
  const from = (page - 1) * pageSize + 1;
  const to = Math.min(page * pageSize, total);

  return (
    <div className="pagination">
      <span className="pagination-summary">
        عرض <strong>{from}</strong>–<strong>{to}</strong> من{' '}
        <strong>{total}</strong>
      </span>
      <div className="pagination-controls">
        <button
          type="button"
          className="icon-button"
          onClick={() => onPageChange(page - 1)}
          disabled={page <= 1}
          aria-label="الصفحة السابقة"
        >
          <ChevronRight size={18} />
        </button>
        <span className="pagination-page">
          {page} / {pageCount}
        </span>
        <button
          type="button"
          className="icon-button"
          onClick={() => onPageChange(page + 1)}
          disabled={page >= pageCount}
          aria-label="الصفحة التالية"
        >
          <ChevronLeft size={18} />
        </button>
      </div>
    </div>
  );
}
