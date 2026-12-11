export function LogoMark({
  size = 42,
  light = false,
}: {
  size?: number;
  light?: boolean;
}) {
  return (
    <img
      src={light ? './logo-light.png' : './logo.png'}
      width={size}
      height={size}
      alt=""
      aria-hidden="true"
      className="logo-mark"
      style={{ width: size, height: size }}
    />
  );
}

export function BrandLockup({
  compact = false,
  light = false,
}: {
  compact?: boolean;
  light?: boolean;
}) {
  return (
    <div className={`brand-lockup${compact ? ' compact' : ''}`}>
      <LogoMark size={compact ? 38 : 44} light={light} />
      <div className="brand-text">
        <strong>العلا فارما</strong>
        <span>{compact ? 'لوحة التحكم' : 'صيدلية العلا · لوحة التحكم'}</span>
      </div>
    </div>
  );
}
