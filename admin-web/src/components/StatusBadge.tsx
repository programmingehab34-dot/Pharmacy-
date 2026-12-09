import { STATUS_META } from '../lib/constants';
import type { OrderStatus } from '../lib/types';

export function StatusBadge({ status }: { status: OrderStatus }) {
  const meta = STATUS_META[status];
  if (!meta) {
    return <span className="badge badge-neutral">{status}</span>;
  }
  return (
    <span className={`badge badge-${meta.tone}`}>
      <span className="badge-dot" />
      {meta.label}
    </span>
  );
}
