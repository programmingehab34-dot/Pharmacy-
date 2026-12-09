import { useMemo } from 'react';
import { Link, useNavigate } from 'react-router-dom';
import { useQuery } from '@tanstack/react-query';
import {
  AlertTriangle,
  ArrowUpRight,
  CheckCircle2,
  ChevronLeft,
  Clock3,
  Headphones,
  Info,
  MessageSquare,
  Package,
  Plus,
  RefreshCw,
  ShoppingBag,
  Sparkles,
  Wallet,
} from 'lucide-react';
import {
  Bar,
  BarChart,
  CartesianGrid,
  ResponsiveContainer,
  Tooltip,
  XAxis,
  YAxis,
} from 'recharts';
import { useAuth } from '../auth/AuthProvider';
import { fetchDashboard, lowStockProducts } from '../lib/api';
import {
  formatDay,
  formatFullDate,
  formatNumber,
  formatPrice,
  formatRelative,
  formatShortDate,
} from '../lib/format';
import { StatusBadge } from '../components/StatusBadge';
import { EmptyState } from '../components/EmptyState';

interface ChartPoint {
  label: string;
  date: string;
  total: number;
  orders: number;
}

function SalesTooltip({
  active,
  payload,
}: {
  active?: boolean;
  payload?: Array<{ payload: ChartPoint }>;
}) {
  if (!active || !payload?.length) return null;
  const point = payload[0].payload;
  return (
    <div className="chart-tooltip">
      <strong>{point.date}</strong>
      <span>{formatPrice(point.total)}</span>
      <small>{formatNumber(point.orders)} طلب</small>
    </div>
  );
}

function DashboardSkeleton() {
  return (
    <div className="dashboard" aria-busy="true">
      <div className="skeleton hero-skeleton" />
      <div className="kpi-grid">
        {[0, 1, 2, 3].map((item) => (
          <div key={item} className="skeleton kpi-skeleton" />
        ))}
      </div>
      <div className="dashboard-grid">
        <div className="dashboard-main">
          <div className="skeleton chart-skeleton" />
          <div className="skeleton table-skeleton" />
        </div>
        <div className="dashboard-side">
          <div className="skeleton side-skeleton" />
          <div className="skeleton side-skeleton short" />
        </div>
      </div>
    </div>
  );
}

export function DashboardPage() {
  const { profile } = useAuth();
  const navigate = useNavigate();
  const { data, isLoading, isError, error, refetch, isFetching } = useQuery({
    queryKey: ['dashboard'],
    queryFn: fetchDashboard,
  });

  const chartData = useMemo<ChartPoint[]>(
    () =>
      (data?.salesSeries ?? []).map((point) => ({
        label: formatDay(point.day),
        date: formatShortDate(point.day),
        total: point.total,
        orders: point.orders,
      })),
    [data?.salesSeries],
  );

  const allLowStock = useMemo(
    () => lowStockProducts(data?.products ?? []),
    [data?.products],
  );
  const lowStock = useMemo(() => allLowStock.slice(0, 5), [allLowStock]);

  if (isLoading) return <DashboardSkeleton />;

  if (isError || !data) {
    return (
      <div className="card error-card">
        <span className="error-card-icon">
          <AlertTriangle size={26} />
        </span>
        <h2>تعذّر تحميل لوحة التحكم</h2>
        <p>{error instanceof Error ? error.message : 'حدث خطأ غير متوقع.'}</p>
        <button
          type="button"
          className="btn btn-primary"
          onClick={() => void refetch()}
        >
          <RefreshCw size={17} />
          إعادة المحاولة
        </button>
      </div>
    );
  }

  const weekRevenue = data.salesSeries.reduce(
    (sum, point) => sum + point.total,
    0,
  );
  const weekOrders = data.salesSeries.reduce(
    (sum, point) => sum + point.orders,
    0,
  );
  const recentOrders = data.recentOrders;
  const firstName = (profile?.name || 'المدير').trim().split(/\s+/)[0];

  return (
    <div className="dashboard">
      <section className="hero-card">
        <div className="hero-copy">
          <span className="eyebrow light">{formatFullDate()}</span>
          <h2>مرحباً، {firstName} 👋</h2>
          <p>هذه صورة سريعة عن صيدليتك خلال آخر سبعة أيام.</p>

          <div className="hero-stats">
            <div>
              <span>مبيعات 7 أيام</span>
              <strong>{formatPrice(weekRevenue)}</strong>
            </div>
            <span className="hero-stat-divider" />
            <div>
              <span>طلبات 7 أيام</span>
              <strong>{formatNumber(weekOrders)}</strong>
            </div>
          </div>

          <div className="hero-actions">
            <Link to="/orders" className="btn btn-hero">
              <ShoppingBag size={17} />
              إدارة الطلبات
            </Link>
            <Link to="/products?new=1" className="btn btn-hero-ghost">
              <Plus size={17} />
              إضافة منتج
            </Link>
            <button
              type="button"
              className="btn btn-hero-ghost"
              onClick={() => void refetch()}
              disabled={isFetching}
            >
              <RefreshCw size={17} className={isFetching ? 'spin' : undefined} />
              تحديث
            </button>
          </div>
        </div>

        <div className="hero-art" aria-hidden="true">
          <span className="hero-orbit orbit-one" />
          <span className="hero-orbit orbit-two" />
          <span className="hero-icon">
            <Package size={44} />
          </span>
          <span className="hero-chip chip-one">
            <Sparkles size={14} />
            صيدلية العلا
          </span>
          <span className="hero-chip chip-two">إدارة ذكية</span>
        </div>
      </section>

      <section className="kpi-grid" aria-label="المؤشرات الرئيسية">
        <Link to="/orders" className="kpi-card tone-primary">
          <span className="kpi-icon">
            <ShoppingBag size={22} />
          </span>
          <span className="kpi-value">{formatNumber(data.todayOrders)}</span>
          <span className="kpi-label">طلبات اليوم</span>
          <span className="kpi-hint">آخر 7 أيام: {formatNumber(weekOrders)} طلباً</span>
        </Link>

        <Link to="/orders" className="kpi-card tone-success">
          <span className="kpi-icon">
            <Wallet size={22} />
          </span>
          <span className="kpi-value">{formatPrice(data.todayRevenue)}</span>
          <span className="kpi-label">إيرادات اليوم</span>
          <span className="kpi-hint">لا تشمل الطلبات الملغاة</span>
        </Link>

        <Link
          to="/orders?status=pending"
          className="kpi-card tone-warning"
        >
          <span className="kpi-icon">
            <Clock3 size={22} />
          </span>
          <span className="kpi-value">{formatNumber(data.pendingOrders)}</span>
          <span className="kpi-label">بانتظار التأكيد</span>
          <span className="kpi-hint">طلبات تحتاج إلى مراجعة</span>
        </Link>

        <Link to="/products?stock=low" className="kpi-card tone-coral">
          <span className="kpi-icon">
            <AlertTriangle size={22} />
          </span>
          <span className="kpi-value">{formatNumber(allLowStock.length)}</span>
          <span className="kpi-label">مخزون منخفض</span>
          <span className="kpi-hint">منتجات بكمية 5 أو أقل</span>
        </Link>
      </section>

      <div className="dashboard-grid">
        <div className="dashboard-main">
          <section className="card chart-card">
            <header className="card-header">
              <div>
                <h3>المبيعات آخر 7 أيام</h3>
                <p>إجمالي قيمة الطلبات غير الملغاة</p>
              </div>
              <span className="card-total">{formatPrice(weekRevenue)}</span>
            </header>

            <div className="chart-wrap">
              <ResponsiveContainer width="100%" height={276}>
                <BarChart
                  data={chartData}
                  margin={{ top: 8, right: 4, left: -12, bottom: 0 }}
                >
                  <defs>
                    <linearGradient id="salesGradient" x1="0" y1="0" x2="0" y2="1">
                      <stop offset="0%" stopColor="#2F7FB5" />
                      <stop offset="100%" stopColor="#1C6090" />
                    </linearGradient>
                  </defs>
                  <CartesianGrid
                    strokeDasharray="4 6"
                    vertical={false}
                    stroke="#E5EAF2"
                  />
                  <XAxis
                    dataKey="label"
                    tickLine={false}
                    axisLine={false}
                    tick={{ fill: '#717880', fontSize: 12 }}
                    dy={8}
                  />
                  <YAxis
                    tickLine={false}
                    axisLine={false}
                    tick={{ fill: '#9AA1AA', fontSize: 11 }}
                    tickFormatter={(value) => formatNumber(Number(value))}
                    width={58}
                  />
                  <Tooltip
                    content={<SalesTooltip />}
                    cursor={{ fill: 'rgba(28, 96, 144, 0.05)' }}
                  />
                  <Bar
                    dataKey="total"
                    fill="url(#salesGradient)"
                    radius={[8, 8, 0, 0]}
                    barSize={36}
                    maxBarSize={44}
                  />
                </BarChart>
              </ResponsiveContainer>
            </div>
          </section>

          <section className="card recent-card">
            <header className="card-header">
              <div>
                <h3>آخر الطلبات</h3>
                <p>أحدث الطلبات الواردة إلى الصيدلية</p>
              </div>
              <Link to="/orders" className="text-link">
                عرض الكل
                <ChevronLeft size={16} />
              </Link>
            </header>

            {recentOrders.length === 0 ? (
              <EmptyState
                icon={ShoppingBag}
                title="لا توجد طلبات بعد"
                text="ستظهر هنا الطلبات الجديدة فور وصولها من تطبيق العملاء."
                compact
              />
            ) : (
              <div className="table-scroll">
                <table className="data-table compact-table">
                  <thead>
                    <tr>
                      <th>الطلب</th>
                      <th>العميل</th>
                      <th>الحالة</th>
                      <th>الإجمالي</th>
                      <th>الوقت</th>
                    </tr>
                  </thead>
                  <tbody>
                    {recentOrders.map((order) => (
                      <tr
                        key={order.id}
                        className="clickable-row"
                        onClick={() => navigate(`/orders?order=${order.id}`)}
                        onKeyDown={(event) => {
                          if (event.key === 'Enter' || event.key === ' ') {
                            event.preventDefault();
                            navigate(`/orders?order=${order.id}`);
                          }
                        }}
                        tabIndex={0}
                        role="link"
                      >
                        <td>
                          <span className="order-id">#{order.id}</span>
                        </td>
                        <td>
                          <span className="customer-name">
                            {order.customer?.name || 'عميل'}
                          </span>
                          {order.customer?.email ? (
                            <small className="customer-email">
                              {order.customer.email}
                            </small>
                          ) : null}
                        </td>
                        <td>
                          <StatusBadge status={order.status} />
                        </td>
                        <td className="money-cell">{formatPrice(order.total)}</td>
                        <td className="muted-cell">
                          {formatRelative(order.created_at)}
                        </td>
                      </tr>
                    ))}
                  </tbody>
                </table>
              </div>
            )}
          </section>
        </div>

        <aside className="dashboard-side">
          <section className="card low-stock-card">
            <header className="card-header">
              <div>
                <h3>مخزون منخفض</h3>
                <p>الأولوية للطلب من المورد</p>
              </div>
              <span className="count-pill warning">
                {formatNumber(allLowStock.length)}
              </span>
            </header>

            {lowStock.length === 0 ? (
              <EmptyState
                icon={CheckCircle2}
                title="المخزون بحالة جيدة"
                text="لا توجد منتجات بكمية 5 أو أقل حالياً."
                compact
              />
            ) : (
              <ul className="low-stock-list">
                {lowStock.map((product) => (
                  <li key={product.id}>
                    <Link to={`/products?edit=${product.id}`}>
                      <span className="low-stock-info">
                        <strong>{product.name}</strong>
                        <small>{product.category}</small>
                      </span>
                      <span
                        className={`stock-badge ${
                          product.stock === 0 ? 'out' : 'low'
                        }`}
                      >
                        {product.stock === 0
                          ? 'نفد'
                          : `${formatNumber(product.stock)} متبقي`}
                      </span>
                    </Link>
                  </li>
                ))}
              </ul>
            )}

            <Link to="/products?stock=low" className="card-foot-link">
              عرض كل المخزون المنخفض
              <ArrowUpRight size={15} />
            </Link>
          </section>

          <section className="card attention-card">
            <header className="card-header">
              <div>
                <h3>بحاجة إلى متابعة</h3>
                <p>عناصر تنتظر إجراءً من الفريق</p>
              </div>
            </header>

            <ul className="attention-list">
              <li>
                <Link to="/orders?status=pending">
                  <span className="attention-icon warning">
                    <Clock3 size={18} />
                  </span>
                  <span>
                    <strong>طلبات بانتظار التأكيد</strong>
                    <small>افتح الطلبات لمراجعتها</small>
                  </span>
                  <span className="attention-value">
                    {formatNumber(data.pendingOrders)}
                  </span>
                </Link>
              </li>
              <li>
                <span className="attention-row disabled">
                  <span className="attention-icon primary">
                    <MessageSquare size={18} />
                  </span>
                  <span>
                    <strong>استشارات معلقة</strong>
                    <small>تُدار في المرحلة الثانية</small>
                  </span>
                  <span className="attention-value">
                    {formatNumber(data.pendingConsultations)}
                  </span>
                  <span className="soon-badge">قريباً</span>
                </span>
              </li>
              <li>
                <span className="attention-row disabled">
                  <span className="attention-icon coral">
                    <Headphones size={18} />
                  </span>
                  <span>
                    <strong>تذاكر دعم مفتوحة</strong>
                    <small>تُدار في المرحلة الثانية</small>
                  </span>
                  <span className="attention-value">
                    {formatNumber(data.openTickets)}
                  </span>
                  <span className="soon-badge">قريباً</span>
                </span>
              </li>
            </ul>

            <div className="attention-note">
              <Info size={15} />
              الاستشارات والدعم سيكونان جاهزين في المرحلة التالية.
            </div>
          </section>
        </aside>
      </div>
    </div>
  );
}
