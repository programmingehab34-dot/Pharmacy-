import { Navigate, Outlet, useLocation } from 'react-router-dom';
import { useAuth } from '../auth/AuthProvider';
import { AccessDeniedPage } from '../pages/AccessDeniedPage';
import { FullScreenLoader } from '../components/FullScreenLoader';
import { ProfileErrorPage } from '../pages/ProfileErrorPage';

export function ProtectedRoute() {
  const { session, profile, loading, profileError } = useAuth();
  const location = useLocation();

  if (loading) return <FullScreenLoader />;

  if (!session) {
    return <Navigate to="/login" replace state={{ from: location.pathname }} />;
  }

  if (!profile) {
    if (profileError) return <ProfileErrorPage />;
    return <FullScreenLoader label="جارٍ التحقق من صلاحيات الحساب…" />;
  }

  if (profile.role !== 'admin') {
    return <AccessDeniedPage />;
  }

  return <Outlet />;
}
