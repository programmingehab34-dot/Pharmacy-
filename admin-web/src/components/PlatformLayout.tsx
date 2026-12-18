import { useEffect, useState, type ReactNode } from 'react';
import { NavLink, Outlet, useLocation, useNavigate } from 'react-router-dom';
import {
  Building2,
  CalendarDays,
  LayoutDashboard,
  LogOut,
  Menu,
  ScrollText,
  Settings,
  ShieldCheck,
  Tags,
  Users,
  X,
} from 'lucide-react';
import { useAuth } from '../auth/AuthProvider';
import { useAdminRealtime } from '../hooks/useAdminRealtime';
import { AdminNotificationsCenter } from './AdminNotificationsCenter';
import { BrandLockup } from './Brand';
import { formatFullDate, initials } from '../lib/format';

const PLATFORM_NAV = [
  { to: '/platform', label: 'نظرة عامة', icon: LayoutDashboard, end: true },
  { to: '/platform/pharmacies', label: 'الصيدليات', icon: Building2, end: false },
  { to: '/platform/users', label: 'المستخدمون', icon: Users, end: false },
  { to: '/platform/taxonomy', label: 'التصنيفات والمناطق', icon: Tags, end: false },
  { to: '/platform/audit', label: 'سجل التدقيق', icon: ScrollText, end: false },
  { to: '/platform/settings', label: 'إعدادات المنصة', icon: Settings, end: false },
];

const PAGE_META: Record<string, { title: string; subtitle: string }> = {
  '/platform': {
    title: 'لوحة المنصة',
    subtitle: 'مؤشرات Pharmeasy العامة وإحصاءات الصيدليات',
  },
  '/platform/pharmacies': {
    title: 'إدارة الصيدليات',
    subtitle: 'التسجيل والمراجعة ودورة حياة الصيدليات',
  },
  '/platform/users': {
    title: 'المستخدمون',
    subtitle: 'الملفات الشخصية المسجلة في المنصة',
  },
  '/platform/taxonomy': {
    title: 'التصنيفات والمناطق',
    subtitle: 'إدارة تصنيفات المنتجات والمدن والمديريات',
  },
  '/platform/audit': {
    title: 'سجل التدقيق',
    subtitle: 'العمليات الإدارية والحساسة',
  },
  '/platform/settings': {
    title: 'إعدادات المنصة',
    subtitle: 'القيم العامة القابلة للتحرير من قبل المنصة',
  },
};

export function PlatformLayout({ children }: { children?: ReactNode }) {
  const { profile, signOut, platformRole } = useAuth();
  const live = useAdminRealtime(Boolean(profile), 'platform');
  const [sidebarOpen, setSidebarOpen] = useState(false);
  const location = useLocation();
  const navigate = useNavigate();
  const meta = PAGE_META[location.pathname] ?? PAGE_META['/platform'];

  useEffect(() => {
    setSidebarOpen(false);
  }, [location.pathname]);

  const handleSignOut = async () => {
    await signOut();
    navigate('/login', { replace: true });
  };

  return (
    <div className="app-shell">
      <div
        className={`sidebar-backdrop${sidebarOpen ? ' visible' : ''}`}
        onClick={() => setSidebarOpen(false)}
        aria-hidden="true"
      />
      <div className={`sidebar-wrap${sidebarOpen ? ' open' : ''}`}>
        <button
          type="button"
          className="sidebar-close icon-button ghost"
          onClick={() => setSidebarOpen(false)}
          aria-label="إغلاق القائمة"
        >
          <X size={20} />
        </button>
        <aside className="sidebar">
          <div className="sidebar-brand">
            <BrandLockup light />
          </div>
          <div className="tenant-switcher">
            <label>
              <ShieldCheck size={15} /> صلاحية المنصة
            </label>
            <strong>{platformRole ?? 'platform_admin'}</strong>
          </div>
          <nav className="sidebar-nav" aria-label="تنقل المنصة">
            <span className="nav-section-label">الإدارة المركزية</span>
            {PLATFORM_NAV.map((item) => (
              <NavLink
                key={item.to}
                to={item.to}
                end={item.end}
                onClick={() => setSidebarOpen(false)}
                className={({ isActive }) => `nav-link${isActive ? ' active' : ''}`}
              >
                <item.icon size={19} />
                <span>{item.label}</span>
              </NavLink>
            ))}
            <NavLink to="/" className="nav-link">
              <Building2 size={19} />
              <span>العودة للصيدلية</span>
            </NavLink>
          </nav>
          <div className="sidebar-footer">
            <div className="sidebar-admin">
              <span className="avatar">{initials(profile?.name || 'المنصة')}</span>
              <span className="sidebar-admin-text">
                <strong>{profile?.name || 'مدير المنصة'}</strong>
                <small>{profile?.email}</small>
              </span>
            </div>
            <button
              type="button"
              className="btn btn-ghost btn-block btn-sm"
              onClick={() => void handleSignOut()}
            >
              <LogOut size={16} />
              تسجيل الخروج
            </button>
          </div>
        </aside>
      </div>

      <main className="main-area">
        <header className="topbar">
          <div className="topbar-start">
            <button
              type="button"
              className="icon-button menu-button"
              onClick={() => setSidebarOpen(true)}
              aria-label="فتح القائمة"
            >
              <Menu size={21} />
            </button>
            <div className="page-heading">
              <h1>{meta.title}</h1>
              <p>{meta.subtitle}</p>
            </div>
          </div>
          <div className="topbar-end">
            <AdminNotificationsCenter live={live} />
            <span
              className={`live-pill${live.connected ? ' online' : ''}`}
              role="status"
            >
              <span className="live-dot" aria-hidden="true" />
              <span className="live-label">
                {live.connected ? 'تحديث لحظي' : 'جارٍ الاتصال'}
              </span>
            </span>
            <span className="date-pill">
              <CalendarDays size={16} />
              {formatFullDate()}
            </span>
          </div>
        </header>
        <div className="page-content">{children ?? <Outlet />}</div>
      </main>
    </div>
  );
}
