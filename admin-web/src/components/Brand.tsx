export function LogoMark({
  size = 42,
  light = false,
}: {
  size?: number;
  light?: boolean;
}) {
  return (
    <img
      src={light ? './pharmeasy-mark-light.svg' : './pharmeasy-mark.svg'}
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
        <strong>Pharmeasy</strong>
        <span>{compact ? 'لوحة التحكم' : 'سوق الصيدليات وإدارة المنصة'}</span>
      </div>
    </div>
  );
}
