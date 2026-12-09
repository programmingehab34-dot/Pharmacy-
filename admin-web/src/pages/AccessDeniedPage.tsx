import { useState } from 'react';
import { LogOut, ShieldAlert } from 'lucide-react';
import { useAuth } from '../auth/AuthProvider';
import { BrandLockup } from '../components/Brand';

export function AccessDeniedPage() {
  const { profile, signOut } = useAuth();
  const [busy, setBusy] = useState(false);

  const handleSignOut = async () => {
    setBusy(true);
    try {
      await signOut();
    } finally {
      setBusy(false);
    }
  };

  return (
    <div className="center-page">
      <div className="center-card">
        <BrandLockup compact />
        <div className="center-icon danger">
          <ShieldAlert size={30} />
        </div>
        <h1>هذا الحساب ليس حساب إدارة</h1>
        <p className="muted">
          سجّلت الدخول بحساب <strong>{profile?.email ?? 'غير معروف'}</strong>،
          لكنه لا يملك صلاحية الوصول إلى لوحة التحكم.
        </p>
        <p className="muted">
          استخدم حساب المدير الخاص بالصيدلية. إذا كنت تعتقد أن هذه رسالة خاطئة،
          تواصل مع مالك الحساب لترقية صلاحيتك إلى مدير.
        </p>
        <button
          type="button"
          className="btn btn-primary btn-block"
          onClick={handleSignOut}
          disabled={busy}
        >
          <LogOut size={17} />
          {busy ? 'جارٍ تسجيل الخروج…' : 'تسجيل الخروج والمحاولة بحساب آخر'}
        </button>
      </div>
    </div>
  );
}
