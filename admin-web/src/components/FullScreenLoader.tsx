import { LogoMark } from './Brand';

export function FullScreenLoader({ label = 'جارٍ تحميل لوحة التحكم…' }) {
  return (
    <div className="boot-screen">
      <div className="boot-brand">
        <span className="boot-logo">
          <LogoMark size={54} />
        </span>
        <div>
          <strong>العلا فارما</strong>
          <span>لوحة التحكم</span>
        </div>
      </div>
      <div className="boot-progress" aria-hidden="true">
        <span />
      </div>
      <p className="boot-label">{label}</p>
    </div>
  );
}
