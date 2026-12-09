import { Link } from 'react-router-dom';
import { Compass } from 'lucide-react';
import { BrandLockup } from '../components/Brand';

export function NotFoundPage() {
  return (
    <div className="center-page">
      <div className="center-card">
        <BrandLockup compact />
        <div className="center-icon primary">
          <Compass size={30} />
        </div>
        <span className="not-found-code">404</span>
        <h1>الصفحة غير موجودة</h1>
        <p className="muted">
          الرابط الذي فتحته غير صحيح أو تم نقل الصفحة إلى مكان آخر.
        </p>
        <Link to="/" className="btn btn-primary btn-block">
          العودة إلى لوحة التحكم
        </Link>
      </div>
    </div>
  );
}
