import type { PillTone } from '../lib/constants';

export function StatusPill({
  label,
  tone,
  dot = true,
}: {
  label: string;
  tone: PillTone;
  dot?: boolean;
}) {
  return (
    <span className={`badge badge-${tone}`}>
      {dot ? <span className="badge-dot" /> : null}
      {label}
    </span>
  );
}
