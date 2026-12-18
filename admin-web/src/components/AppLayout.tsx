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
  Building2,
  ShieldCheck,
} from 'lucide-react';
import { useAuth } from '../auth/AuthProvider';
import { useAdminRealtime } from '../hooks/useAdminRealtime';
import { AdminNotificationsCenter } from './AdminNotificationsCenter';
import { BrandLockup } from './Brand';
import { formatFullDate, initials } from '../lib/format';
import type { AdminCounts } from '../lib/types';

const NAV_GROUPS = [
  {
    label: 'إدارة الصيدلية',
    items: [
      { to: '/', label: 'نظرة عامة', icon: LayoutDashboard, end: true },
      { to: '/orders', label: 'الطلبات', icon: ShoppingBag, end: false },
      { to: '/products', label: 'المنتجات', icon: Package, end: false },
    ],
  },
  {
    label: 'خدمة العملاء',
    items: [
      {
        to: '/consultations',
        label: 'الاستشارات',
        icon: MessageSquare,
        end: false,
      },
      {
        to: '/prescriptions',
        label: 'الوصفات الطبية',
        icon: FileText,
        end: false,
      },
      {
        to: '/support',
        label: 'تذاكر الدعم',
        icon: Headphones,
        end: false,
      },
      { to: '/customers', label: 'العملاء', icon: Users, end: false },
    ],
  },
  {
    label: 'التحليلات والإدارة',
    items: [
      { to: '/reports', label: 'التقارير', icon: BarChart3, end: false },
      { to: '/settings', label: 'الإعدادات', icon: Settings, end: false },
    ],
  },
];

const NAV_PERMISSION: Record<string, string> = {
  '/': 'orders.view',
  '/orders': 'orders.view',
  '/products': 'products.view',
  '/consultations': 'chat.view',
  '/prescriptions': 'prescriptions.view',
  '/support': 'support.view',
  '/customers': 'orders.view',
  '/reports': 'reports.view',
  '/settings': 'pharmacy.settings.view',
};

const ROLE_LABEL: Record<string, string> = {
  owner: 'مالك الصيدلية',
  manager: 'مدير الصيدلية',
  pharmacist: 'صيدلي',
  staff: 'موظف',
};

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
  '/consultations': {
    title: 'الاستشارات',
    subtitle: 'قبول الاستشارات والرد على العملاء',
  },
  '/prescriptions': {
    title: 'الوصفات الطبية',
    subtitle: 'مراجعة الوصفات واعتمادها وإشعار العملاء',
  },
  '/support': {
    title: 'تذاكر الدعم',
    subtitle: 'متابعة رسائل العملاء والرد عليها',
  },
  '/customers': {
    title: 'العملاء',
    subtitle: 'ملفات العملاء وطلباتهم وعناوينهم',
  },
  '/reports': {
    title: 'التقارير',
    subtitle: 'تحليل المبيعات والطلبات والأكثر مبيعاً',
  },
  '/settings': {
    title: 'الإعدادات',
    subtitle: 'رسوم التوصيل وبيانات الصيدلية',
  },
};

function SidebarLink({
  to,
  label,
  icon: Icon,
  end,
  badge,
  secondaryBadge,
  onClick,
}: {
  to: string;
  label: string;
  icon: typeof LayoutDashboard;
  end?: boolean;
  badge?: number;
  secondaryBadge?: number;
  onClick: () => void;
}) {
  const primary = badge ?? 0;
  const secondary = secondaryBadge ?? 0;
  return (
    <NavLink
      to={to}
      end={end}
      onClick={onClick}
      className={({ isActive }) => `nav-link${isActive ? ' active' : ''}`}
    >
      <Icon size={19} />
      <span>{label}</span>
      {primary > 0 ? (
        <span className="nav-badge" title={`${primary} جديد`}>
          {primary > 99 ? '99+' : primary}
        </span>
      ) : null}
      {secondary > 0 ? (
        <span
          className="nav-badge nav-badge-soft"
          title={`${secondary} بانتظار الرد`}
        >
          {secondary > 99 ? '99+' : secondary}
        </span>
      ) : null}
    </NavLink>
  );
}

function Sidebar({
  onNavigate,
  counts,
}: {
  onNavigate: () => void;
  counts: AdminCounts;
}) {
  const {
    profile,
    signOut,
    can,
    memberships,
    activePharmacyId,
    activePharmacy,
    activeMembership,
    isPlatformAdmin,
    switchPharmacy,
  } = useAuth();

  const badgeFor = (to: string) => {
    if (to === '/orders') return counts.pending_orders;
    if (to === '/consultations') return counts.unread_messages;
    if (to === '/prescriptions') return counts.pending_prescriptions;
    if (to === '/support') return counts.open_tickets;
    return 0;
  };

  const secondaryFor = (to: string) =>
    to === '/consultations' ? counts.pending_consultations : 0;

  return (
    <aside className="sidebar">
      <div className="sidebar-brand">
        <BrandLockup light />
      </div>

      <nav className="sidebar-nav" aria-label="التنقل الرئيسي">
        {NAV_GROUPS.map((group) => (
          <div key={group.label} className="nav-group">
            <span className="nav-section-label">{group.label}</span>
            {group.items
              .filter((item) => {
                const permission = NAV_PERMISSION[item.to];
                return !permission || can(permission);
              })
              .map((item) => (
                <SidebarLink
                  key={item.to}
                  {...item}
                  badge={badgeFor(item.to)}
                  secondaryBadge={secondaryFor(item.to)}
                  onClick={onNavigate}
                />
              ))}
          </div>
        ))}
      </nav>

      <div className="sidebar-footer">
        <div className="tenant-switcher">
          <label htmlFor="active-pharmacy">
            <Building2 size={15} /> الصيدلية النشطة
          </label>
          <select
            id="active-pharmacy"
            value={activePharmacyId ?? ''}
            onChange={(event) => {
              const id = Number(event.target.value);
              if (id > 0) switchPharmacy(id);
            }}
          >
            {memberships.map((membership) => (
              <option
                key={membership.id}
                value={membership.pharmacy_id}
                disabled={membership.pharmacy?.status === 'archived'}
              >
                {membership.pharmacy?.name ?? `صيدلية #${membership.pharmacy_id}`}
              </option>
            ))}
          </select>
          {activePharmacy ? (
            <small>{activePharmacy.status.replace(/_/g, ' ')}</small>
          ) : null}
        </div>
        {isPlatformAdmin ? (
          <NavLink
            to="/platform"
            className="nav-link"
            onClick={onNavigate}
          >
            <ShieldCheck size={19} />
            <span>إدارة المنصة</span>
          </NavLink>
        ) : null}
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
        <p className="sidebar-version">لوحة التحكم · الإصدار 1.0</p>
      </div>
    </aside>
  );
}

export function AppLayout({ children }: { children?: ReactNode }) {
  const { profile, signOut, activeMembership } = useAuth();
  const live = useAdminRealtime(Boolean(profile), 'pharmacy');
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
        <Sidebar
          onNavigate={() => setSidebarOpen(false)}
          counts={live.counts}
        />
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
              aria-live="polite"
              title={
                live.connected
                  ? 'متصل بالتحديثات اللحظية من Supabase'
                  : 'جارٍ الاتصال بالتحديثات اللحظية…'
              }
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
            <span className="topbar-divider" aria-hidden="true" />
            <div className="topbar-user">
              <span className="avatar small">
                {initials(profile?.name || 'المدير')}
              </span>
              <span className="topbar-user-text">
                <strong>{profile?.name || 'مدير الصيدلية'}</strong>
                <small>
                  {ROLE_LABEL[activeMembership?.role ?? ''] ?? 'عضو الصيدلية'}
                </small>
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
