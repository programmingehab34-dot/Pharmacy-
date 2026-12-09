import { useEffect, useState, type ReactNode } from 'react';
import { NavLink, Outlet, useLocation, useNavigate } from 'react-router-dom';
import {
  BarChart3,
  CalendarDays,
  FileText,
  Headphones,
  LayoutDashboard,
  LogOut,
  Menu,
  MessageSquare,
  Package,
  Settings,
  ShoppingBag,
  Users,
  X,
} from 'lucide-react';
import { useAuth } from '../auth/AuthProvider';
import { BrandLockup } from './Brand';
import { formatFullDate, initials } from '../lib/format';

const PRIMARY_NAV = [
  { to: '/', label: 'نظرة عامة', icon: LayoutDashboard, end: true },
  { to: '/orders', label: 'الطلبات', icon: ShoppingBag, end: false },
  { to: '/products', label: 'المنتجات', icon: Package, end: false },
];

const SOON_NAV = [
  { label: 'الاستشارات', icon: MessageSquare },
  { label: 'الوصفات الطبية', icon: FileText },
  { label: 'تذاكر الدعم', icon: Headphones },
  { label: 'العملاء', icon: Users },
  { label: 'التقارير', icon: BarChart3 },
  { label: 'الإعدادات', icon: Settings },
];

const PAGE_META: Record<string, { title: string; subtitle: string }> = {
  '/': { title: 'نظرة عامة', subtitle: 'ملخص أداء الصيدلية وآخر النشاطات' },
  '/orders': {
    title: 'الطلبات',
    subtitle: 'متابعة الطلبات وتحديث حالاتها',
  },
  '/products': {
    title: 'المنتجات والمخزون',
    subtitle: 'إدارة كتالوج المنتجات والكميات والأسعار',
  },
};

function SidebarLink({
  to,
  label,
  icon: Icon,
  end,
  onClick,
}: {
  to: string;
  label: string;
  icon: typeof LayoutDashboard;
  end?: boolean;
  onClick: () => void;
}) {
  return (
    <NavLink
      to={to}
      end={end}
      onClick={onClick}
      className={({ isActive }) => `nav-link${isActive ? ' active' : ''}`}
    >
      <Icon size={19} />
      <span>{label}</span>
    </NavLink>
  );
}

function Sidebar({ onNavigate }: { onNavigate: () => void }) {
  const { profile, signOut } = useAuth();

  return (
    <aside className="sidebar">
      <div className="sidebar-brand">
        <BrandLockup />
      </div>

      <nav className="sidebar-nav" aria-label="التنقل الرئيسي">
        <span className="nav-section-label">إدارة الصيدلية</span>
        {PRIMARY_NAV.map((item) => (
          <SidebarLink key={item.to} {...item} onClick={onNavigate} />
        ))}

        <span className="nav-section-label soon-label">
          قادم في المراحل التالية
        </span>
        {SOON_NAV.map((item) => {
          const Icon = item.icon;
          return (
            <span key={item.label} className="nav-link soon" aria-disabled>
              <Icon size={19} />
              <span>{item.label}</span>
              <small>قريباً</small>
            </span>
          );
        })}
      </nav>

      <div className="sidebar-footer">
        <div className="sidebar-admin">
          <span className="avatar">{initials(profile?.name || 'المدير')}</span>
          <span className="sidebar-admin-text">
            <strong>{profile?.name || 'مدير الصيدلية'}</strong>
            <small>{profile?.email}</small>
          </span>
        </div>
        <button
          type="button"
          className="btn btn-ghost btn-block btn-sm"
          onClick={() => void signOut()}
        >
          <LogOut size={16} />
          تسجيل الخروج
        </button>
        <p className="sidebar-version">لوحة التحكم · المرحلة الأولى</p>
      </div>
    </aside>
  );
}

export function AppLayout({ children }: { children?: ReactNode }) {
  const { profile, signOut } = useAuth();
  const [sidebarOpen, setSidebarOpen] = useState(false);
  const location = useLocation();
  const navigate = useNavigate();
  const meta = PAGE_META[location.pathname] ?? PAGE_META['/'];

  useEffect(() => {
    setSidebarOpen(false);
  }, [location.pathname]);

  useEffect(() => {
    if (!sidebarOpen) return;
    const previous = document.body.style.overflow;
    document.body.style.overflow = 'hidden';
    return () => {
      document.body.style.overflow = previous;
    };
  }, [sidebarOpen]);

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
        <Sidebar onNavigate={() => setSidebarOpen(false)} />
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
            <span className="date-pill">
              <CalendarDays size={16} />
              {formatFullDate()}
            </span>
            <span className="topbar-divider" aria-hidden="true" />
            <div className="topbar-user">
              <span className="avatar small">
                {initials(profile?.name || 'المدير')}
              </span>
              <span className="topbar-user-text">
                <strong>{profile?.name || 'مدير الصيدلية'}</strong>
                <small>مدير النظام</small>
              </span>
            </div>
            <button
              type="button"
              className="icon-button ghost"
              onClick={handleSignOut}
              title="تسجيل الخروج"
              aria-label="تسجيل الخروج"
            >
              <LogOut size={19} />
            </button>
          </div>
        </header>

        <div className="page-content">{children ?? <Outlet />}</div>
      </main>
    </div>
  );
}
