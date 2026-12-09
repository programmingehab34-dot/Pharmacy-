import { useState } from 'react';
import { LogOut, RefreshCw } from 'lucide-react';
import { useAuth } from '../auth/AuthProvider';
import { BrandLockup } from '../components/Brand';

export function ProfileErrorPage() {
  const { profileError, refreshProfile, signOut } = useAuth();
  const [busy, setBusy] = useState(false);

  const retry = async () => {
    setBusy(true);
    try {
      await refreshProfile();
    } finally {
      setBusy(false);
    }
  };

  return (
    <div className="center-page">
      <div className="center-card">
        <BrandLockup compact />
        <div className="center-icon warning">
          <RefreshCw size={28} />
        </div>
        <h1>تعذّر تحميل بيانات الحساب</h1>
        <p className="muted">{profileError}</p>
        <div className="stack-actions">
          <button
            type="button"
            className="btn btn-primary btn-block"
            onClick={retry}
            disabled={busy}
          >
            <RefreshCw size={17} className={busy ? 'spin' : undefined} />
            إعادة المحاولة
          </button>
          <button
            type="button"
            className="btn btn-ghost btn-block"
            onClick={() => void signOut()}
          >
            <LogOut size={17} />
            تسجيل الخروج
          </button>
        </div>
      </div>
    </div>
  );
}
