export function LogoMark({ size = 42 }: { size?: number }) {
  return (
    <svg
      width={size}
      height={size}
      viewBox="0 0 64 64"
      fill="none"
      aria-hidden="true"
      className="logo-mark"
    >
      <rect width="64" height="64" rx="16" fill="currentColor" />
      <path
        d="M32 15c1.7 0 3 1.3 3 3v11h11c1.7 0 3 1.3 3 3s-1.3 3-3 3H35v11c0 1.7-1.3 3-3 3s-3-1.3-3-3V35H18c-1.7 0-3-1.3-3-3s1.3-3 3-3h11V18c0-1.7 1.3-3 3-3Z"
        fill="white"
      />
      <circle cx="45" cy="19" r="5" fill="#FF7A59" />
    </svg>
  );
}

export function BrandLockup({ compact = false }: { compact?: boolean }) {
  return (
    <div className={`brand-lockup${compact ? ' compact' : ''}`}>
      <LogoMark size={compact ? 38 : 44} />
      <div className="brand-text">
        <strong>العلا فارما</strong>
        <span>{compact ? 'لوحة التحكم' : 'صيدلية العلا · لوحة التحكم'}</span>
      </div>
    </div>
  );
}
