import { Navigate, Outlet, useLocation } from 'react-router-dom';
import { useAuth } from './AuthProvider';
import { AccessDeniedPage } from '../pages/AccessDeniedPage';
import { FullScreenLoader } from '../components/FullScreenLoader';
import { ProfileErrorPage } from '../pages/ProfileErrorPage';
import type { ReactNode } from 'react';

function Gate({
  children,
  label,
  allowed,
}: {
  children: ReactNode;
  label: string;
  allowed: boolean;
}) {
  const { session, profile, loading, profileError } = useAuth();
  const location = useLocation();

  if (loading) return <FullScreenLoader />;
  if (!session) {
    return <Navigate to="/login" replace state={{ from: location.pathname }} />;
  }
  if (!profile) {
    if (profileError) return <ProfileErrorPage />;
    return <FullScreenLoader label={label} />;
  }
  if (!allowed) return <AccessDeniedPage />;
  return <>{children}</>;
}

/**
 * Pharmacy workspace: the user must have an active membership in the
 * selected pharmacy. Platform roles do not grant access here.
 */
export function PharmacyRoute() {
  const { activePharmacyId, activeMembership } = useAuth();
  return (
    <Gate
      label="جارٍ التحقق من صلاحيات الصيدلية…"
      allowed={Boolean(activePharmacyId && activeMembership)}
    >
      <Outlet />
    </Gate>
  );
}

/** Central administration: a separate privilege domain. */
export function PlatformRoute() {
  const { isPlatformAdmin } = useAuth();
  return (
    <Gate
      label="جارٍ التحقق من صلاحيات المنصة…"
      allowed={isPlatformAdmin}
    >
      <Outlet />
    </Gate>
  );
}

/** Backwards-compatible name used by older imports. */
export function ProtectedRoute() {
  return <PharmacyRoute />;
}
