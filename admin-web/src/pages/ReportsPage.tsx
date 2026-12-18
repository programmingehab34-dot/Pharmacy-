import { useAuth } from '../auth/AuthProvider';
import { useMemo, useState } from 'react';
import { useQuery } from '@tanstack/react-query';
import {
  Area,
  AreaChart,
  CartesianGrid,
  ResponsiveContainer,
  Tooltip,
  XAxis,
  YAxis,
} from 'recharts';
import {
  AlertTriangle,
  Ban,
  Calculator,
  CalendarDays,
  Download,
  PackageCheck,
  RefreshCw,
  ShoppingBag,
  Wallet,
} from 'lucide-react';
import { EmptyState } from '../components/EmptyState';
import { fetchReportOrders } from '../lib/api';
import { ORDER_STATUSES, STATUS_META } from '../lib/constants';
import { downloadCsv } from '../lib/csv';
import {
  addDays,
  formatDate,
  formatNumber,
  formatPrice,
  formatShortDate,
  startOfDay,
} from '../lib/format';
import type { ReportOrder } from '../lib/types';

type Preset = '7' | '30' | '90' | 'month' | 'custom';

interface ChartPoint {
  label: string;
  date: string;
  total: number;
  orders: number;
}

interface ProductAggregate {
  name: string;
  quantity: number;
  revenue: number;
}

interface CustomerAggregate {
  id: number;
  name: string;
  email: string;
  orders: number;
  spent: number;
}

const PRESETS: Array<{ id: Preset; label: string }> = [
  { id: '7', label: 'آخر 7 أيام' },
  { id: '30', label: 'آخر 30 يوماً' },
  { id: '90', label: 'آخر 90 يوماً' },
  { id: 'month', label: 'هذا الشهر' },
  { id: 'custom', label: 'نطاق مخصص' },
];

function toDateInput(date: Date): string {
  const year = date.getFullYear();
  const month = String(date.getMonth() + 1).padStart(2, '0');
  const day = String(date.getDate()).padStart(2, '0');
  return `${year}-${month}-${day}`;
}

function parseDateInput(value: string): Date {
  if (!value) return new Date(Number.NaN);
  const [year, month, day] = value.split('-').map(Number);
  return new Date(year, (month || 1) - 1, day || 1);
}

function sumTotal(orders: ReportOrder[]): number {
  return orders.reduce((sum, order) => sum + (Number(order.total) || 0), 0);
}

function ReportTooltip({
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

function ReportsSkeleton() {
  return (
    <div className="phase-page" aria-busy="true">
      <div className="skeleton toolbar-skeleton" />
      <div className="summary-grid">
        {[0, 1, 2, 3].map((item) => (
          <div key={item} className="skeleton summary-skeleton" />
        ))}
      </div>
      <div className="skeleton chart-skeleton" />
    </div>
  );
}

export function ReportsPage() {
  const { activePharmacyId } = useAuth();
  const now = new Date();
  const [preset, setPreset] = useState<Preset>('30');
  const [fromInput, setFromInput] = useState(
    toDateInput(addDays(now, -29)),
  );
  const [toInput, setToInput] = useState(toDateInput(now));

  const fromDate = startOfDay(parseDateInput(fromInput));
  const toDate = startOfDay(parseDateInput(toInput));
  const daySpan =
    Math.round((toDate.getTime() - fromDate.getTime()) / 86_400_000) + 1;
  const rangeError =
    Number.isNaN(fromDate.getTime()) || Number.isNaN(toDate.getTime())
      ? 'اختر تاريخاً صالحاً.'
      : daySpan < 1
        ? 'تاريخ البداية يجب أن يكون قبل تاريخ النهاية.'
        : daySpan > 366
          ? 'اختر نطاقاً لا يتجاوز 366 يوماً.'
          : null;
  const validRange = rangeError === null;

  const reportsQuery = useQuery({
    queryKey: ['reports', activePharmacyId, fromInput, toInput],
    queryFn: () => fetchReportOrders(fromDate, toDate),
    enabled: validRange,
  });

  const orders = useMemo(
    () => reportsQuery.data ?? [],
    [reportsQuery.data],
  );

  const validOrders = useMemo(
    () => orders.filter((order) => order.status !== 'cancelled'),
    [orders],
  );
  const cancelledOrders = useMemo(
    () => orders.filter((order) => order.status === 'cancelled'),
    [orders],
  );
  const deliveredOrders = useMemo(
    () => orders.filter((order) => order.status === 'delivered'),
    [orders],
  );

  const revenue = sumTotal(validOrders);
  const deliveredRevenue = sumTotal(deliveredOrders);
  const averageOrder = validOrders.length
    ? revenue / validOrders.length
    : 0;
  const cancelRate = orders.length
    ? cancelledOrders.length / orders.length
    : 0;

  const chartData = useMemo<ChartPoint[]>(() => {
    if (!validRange) return [];
    const points: ChartPoint[] = [];
    const index = new Map<string, number>();
    const keyOf = (date: Date) =>
      `${date.getFullYear()}-${date.getMonth()}-${date.getDate()}`;

    for (let offset = 0; offset < daySpan; offset += 1) {
      const date = addDays(fromDate, offset);
      index.set(keyOf(date), points.length);
      points.push({
        label: formatShortDate(date),
        date: formatShortDate(date),
        total: 0,
        orders: 0,
      });
    }

    for (const order of validOrders) {
      const created = new Date(order.created_at);
      if (Number.isNaN(created.getTime())) continue;
      const pointIndex = index.get(keyOf(created));
      if (pointIndex === undefined) continue;
      points[pointIndex].total += Number(order.total) || 0;
      points[pointIndex].orders += 1;
    }

    return points;
  }, [daySpan, fromInput, toInput, validOrders, validRange]);

  const statusRows = useMemo(
    () =>
      ORDER_STATUSES.map((status) => {
        const rows = orders.filter((order) => order.status === status);
        return {
          status,
          meta: STATUS_META[status],
          count: rows.length,
          total: sumTotal(rows),
        };
      }),
    [orders],
  );

  const topProducts = useMemo<ProductAggregate[]>(() => {
    const map = new Map<string, ProductAggregate>();
    for (const order of validOrders) {
      for (const item of order.order_items ?? []) {
        const key = item.name;
        const row = map.get(key) ?? {
          name: item.name,
          quantity: 0,
          revenue: 0,
        };
        row.quantity += Number(item.quantity) || 0;
        row.revenue +=
          (Number(item.price) || 0) * (Number(item.quantity) || 0);
        map.set(key, row);
      }
    }
    return Array.from(map.values())
      .sort((a, b) => b.quantity - a.quantity)
      .slice(0, 10);
  }, [validOrders]);

  const topCustomers = useMemo<CustomerAggregate[]>(() => {
    const map = new Map<number, CustomerAggregate>();
    for (const order of validOrders) {
      const row = map.get(order.user_id) ?? {
        id: order.user_id,
        name: order.customer?.name || `عميل #${order.user_id}`,
        email: order.customer?.email || '',
        orders: 0,
        spent: 0,
      };
      row.orders += 1;
      row.spent += Number(order.total) || 0;
      map.set(order.user_id, row);
    }
    return Array.from(map.values())
      .sort((a, b) => b.spent - a.spent)
      .slice(0, 8);
  }, [validOrders]);

  const applyPreset = (next: Preset) => {
    setPreset(next);
    if (next === 'custom') return;
    const today = new Date();
    if (next === 'month') {
      setFromInput(
        toDateInput(new Date(today.getFullYear(), today.getMonth(), 1)),
      );
      setToInput(toDateInput(today));
      return;
    }
    const days = Number(next);
    setFromInput(toDateInput(addDays(today, -(days - 1))));
    setToInput(toDateInput(today));
  };

  const exportOrders = () => {
    downloadCsv(`pharmeasy-orders-${fromInput}_${toInput}.csv`, [
      [
        'رقم الطلب',
        'العميل',
        'البريد',
        'الحالة',
        'المجموع الفرعي',
        'التوصيل',
        'الإجمالي',
        'تاريخ الإنشاء',
        'عدد الأصناف',
      ],
      ...orders.map((order) => [
        order.id,
        order.customer?.name ?? '',
        order.customer?.email ?? '',
        STATUS_META[order.status].label,
        order.subtotal,
        order.delivery_fee,
        order.total,
        formatDate(order.created_at),
        order.order_items?.length ?? 0,
      ]),
    ]);
  };

  const exportProducts = () => {
    downloadCsv(`pharmeasy-top-products-${fromInput}_${toInput}.csv`, [
      ['المنتج', 'الكمية المباعة', 'الإيراد'],
      ...topProducts.map((product) => [
        product.name,
        product.quantity,
        product.revenue,
      ]),
    ]);
  };

  if (reportsQuery.isLoading) return <ReportsSkeleton />;

  return (
    <div className="phase-page reports-page">
      <section className="card toolbar-card report-controls">
        <div className="toolbar-top">
          <div className="report-date-field">
            <label htmlFor="report-from">من</label>
            <input
              id="report-from"
              type="date"
              className="input"
              value={fromInput}
              onChange={(event) => {
                setFromInput(event.target.value);
                setPreset('custom');
              }}
            />
          </div>
          <div className="report-date-field">
            <label htmlFor="report-to">إلى</label>
            <input
              id="report-to"
              type="date"
              className="input"
              value={toInput}
              onChange={(event) => {
                setToInput(event.target.value);
                setPreset('custom');
              }}
            />
          </div>

          <button
            type="button"
            className="icon-button"
            onClick={() => void reportsQuery.refetch()}
            disabled={reportsQuery.isFetching || !validRange}
            title="تحديث التقرير"
            aria-label="تحديث التقرير"
          >
            <RefreshCw
              size={18}
              className={reportsQuery.isFetching ? 'spin' : undefined}
            />
          </button>

          <div className="report-export">
            <button
              type="button"
              className="btn btn-ghost btn-sm"
              onClick={exportOrders}
              disabled={orders.length === 0}
            >
              <Download size={15} />
              تصدير الطلبات
            </button>
            <button
              type="button"
              className="btn btn-ghost btn-sm"
              onClick={exportProducts}
              disabled={topProducts.length === 0}
            >
              <Download size={15} />
              تصدير الأكثر مبيعاً
            </button>
          </div>

          <span className="toolbar-result">
            {formatNumber(daySpan)} يوم · {formatNumber(orders.length)} طلب
          </span>
        </div>

        <div className="toolbar-bottom">
          <div className="filter-group">
            <span className="filter-label">الفترة</span>
            {PRESETS.map((item) => (
              <button
                key={item.id}
                type="button"
                className={`chip${preset === item.id ? ' active' : ''}`}
                onClick={() => applyPreset(item.id)}
              >
                {item.label}
              </button>
            ))}
          </div>
        </div>

        {rangeError ? (
          <div className="inline-error">
            <p>{rangeError}</p>
          </div>
        ) : null}
      </section>

      {reportsQuery.isError ? (
        <div className="card error-card">
          <span className="error-card-icon">
            <AlertTriangle size={26} />
          </span>
          <h2>تعذّر تحميل التقرير</h2>
          <p>
            {reportsQuery.error instanceof Error
              ? reportsQuery.error.message
              : 'حدث خطأ غير متوقع.'}
          </p>
          <button
            type="button"
            className="btn btn-primary"
            onClick={() => void reportsQuery.refetch()}
          >
            <RefreshCw size={17} />
            إعادة المحاولة
          </button>
        </div>
      ) : !validRange ? null : orders.length === 0 ? (
        <div className="card">
          <EmptyState
            icon={CalendarDays}
            title="لا توجد طلبات في هذه الفترة"
            text="جرّب توسيع النطاق الزمني أو اختيار فترة أخرى."
          />
        </div>
      ) : (
        <>
          <section className="summary-grid" aria-label="مؤشرات التقرير">
            <div className="summary-tile tone-primary">
              <span className="summary-icon">
                <Wallet size={20} />
              </span>
              <span>
                <strong>{formatPrice(revenue)}</strong>
                <small>إجمالي المبيعات</small>
                <em className="summary-extra">لا تشمل الملغاة</em>
              </span>
            </div>

            <div className="summary-tile tone-success">
              <span className="summary-icon">
                <PackageCheck size={20} />
              </span>
              <span>
                <strong>{formatPrice(deliveredRevenue)}</strong>
                <small>مبيعات مسلّمة</small>
                <em className="summary-extra">
                  {formatNumber(deliveredOrders.length)} طلب
                </em>
              </span>
            </div>

            <div className="summary-tile tone-coral">
              <span className="summary-icon">
                <Calculator size={20} />
              </span>
              <span>
                <strong>{formatPrice(averageOrder)}</strong>
                <small>متوسط قيمة الطلب</small>
                <em className="summary-extra">
                  {formatNumber(validOrders.length)} طلب صالح
                </em>
              </span>
            </div>

            <div className="summary-tile tone-warning">
              <span className="summary-icon">
                <Ban size={20} />
              </span>
              <span>
                <strong>{(cancelRate * 100).toFixed(1)}%</strong>
                <small>نسبة الإلغاء</small>
                <em className="summary-extra">
                  {formatNumber(cancelledOrders.length)} من{' '}
                  {formatNumber(orders.length)}
                </em>
              </span>
            </div>
          </section>

          <div className="report-grid">
            <section className="card report-chart-card">
              <header className="card-header">
                <div>
                  <h3>حركة المبيعات</h3>
                  <p>قيمة الطلبات غير الملغاة حسب اليوم</p>
                </div>
                <span className="card-total">{formatPrice(revenue)}</span>
              </header>

              <div className="chart-wrap">
                <ResponsiveContainer width="100%" height={290}>
                  <AreaChart
                    data={chartData}
                    margin={{ top: 8, right: 8, left: -8, bottom: 0 }}
                  >
                    <defs>
                      <linearGradient
                        id="reportArea"
                        x1="0"
                        y1="0"
                        x2="0"
                        y2="1"
                      >
                        <stop offset="0%" stopColor="#2F7FB5" stopOpacity={0.32} />
                        <stop offset="100%" stopColor="#2F7FB5" stopOpacity={0} />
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
                      tick={{ fill: '#717880', fontSize: 11 }}
                      dy={8}
                      interval="preserveStartEnd"
                      minTickGap={22}
                    />
                    <YAxis
                      tickLine={false}
                      axisLine={false}
                      tick={{ fill: '#9AA1AA', fontSize: 11 }}
                      tickFormatter={(value) => formatNumber(Number(value))}
                      width={58}
                    />
                    <Tooltip
                      content={<ReportTooltip />}
                      cursor={{ stroke: '#2F7FB5', strokeDasharray: '4 4' }}
                    />
                    <Area
                      type="monotone"
                      dataKey="total"
                      stroke="#1C6090"
                      strokeWidth={2.4}
                      fill="url(#reportArea)"
                      dot={daySpan <= 31 ? { r: 3, fill: '#1C6090' } : false}
                      activeDot={{ r: 5 }}
                    />
                  </AreaChart>
                </ResponsiveContainer>
              </div>
            </section>

            <section className="card report-status-card">
              <header className="card-header">
                <div>
                  <h3>الطلبات حسب الحالة</h3>
                  <p>توزيع الطلبات خلال الفترة المحددة</p>
                </div>
                <span className="card-total">
                  {formatNumber(orders.length)} طلب
                </span>
              </header>

              <div className="report-status-list">
                {statusRows.map((row) => {
                  const ratio = orders.length
                    ? row.count / orders.length
                    : 0;
                  return (
                    <div key={row.status} className="report-bar-row">
                      <div className="report-bar-head">
                        <span className={`status-dot tone-${toneClass(row.meta.tone)}`} />
                        <strong>{row.meta.label}</strong>
                        <span className="report-bar-count">{row.count}</span>
                      </div>
                      <div className="report-bar-track">
                        <span
                          className={`report-bar-fill tone-${toneClass(row.meta.tone)}`}
                          style={{ width: `${Math.max(ratio * 100, 2)}%` }}
                        />
                      </div>
                      <div className="report-bar-foot">
                        <span>{formatPrice(row.total)}</span>
                        <span>{(ratio * 100).toFixed(0)}%</span>
                      </div>
                    </div>
                  );
                })}
              </div>
            </section>
          </div>

          <div className="report-lists">
            <section className="card report-list-card">
              <header className="card-header">
                <div>
                  <h3>الأكثر مبيعاً</h3>
                  <p>المنتجات الأعلى كمية في الطلبات غير الملغاة</p>
                </div>
                <span className="card-total">{topProducts.length} منتج</span>
              </header>

              {topProducts.length === 0 ? (
                <EmptyState
                  icon={ShoppingBag}
                  title="لا توجد مبيعات منتجات"
                  text="لم تُسجل أصناف ضمن هذه الفترة."
                  compact
                />
              ) : (
                <div className="table-scroll">
                  <table className="data-table compact-table">
                    <thead>
                      <tr>
                        <th>المنتج</th>
                        <th>الكمية</th>
                        <th>الإيراد</th>
                      </tr>
                    </thead>
                    <tbody>
                      {topProducts.map((product) => (
                        <tr key={product.name}>
                          <td>
                            <strong className="report-product-name">
                              {product.name}
                            </strong>
                          </td>
                          <td>{formatNumber(product.quantity)}</td>
                          <td className="money-cell">
                            {formatPrice(product.revenue)}
                          </td>
                        </tr>
                      ))}
                    </tbody>
                  </table>
                </div>
              )}
            </section>

            <section className="card report-list-card">
              <header className="card-header">
                <div>
                  <h3>أفضل العملاء</h3>
                  <p>الأعلى قيمة شراء خلال الفترة</p>
                </div>
                <span className="card-total">{topCustomers.length} عميل</span>
              </header>

              {topCustomers.length === 0 ? (
                <EmptyState
                  icon={ShoppingBag}
                  title="لا توجد مشتريات"
                  text="لم تُسجل طلبات غير ملغاة في هذه الفترة."
                  compact
                />
              ) : (
                <div className="table-scroll">
                  <table className="data-table compact-table">
                    <thead>
                      <tr>
                        <th>العميل</th>
                        <th>الطلبات</th>
                        <th>المشتريات</th>
                      </tr>
                    </thead>
                    <tbody>
                      {topCustomers.map((customer) => (
                        <tr key={customer.id}>
                          <td>
                            <div className="report-customer">
                              <strong>{customer.name}</strong>
                              <small>{customer.email || `#${customer.id}`}</small>
                            </div>
                          </td>
                          <td>{formatNumber(customer.orders)}</td>
                          <td className="money-cell">
                            {formatPrice(customer.spent)}
                          </td>
                        </tr>
                      ))}
                    </tbody>
                  </table>
                </div>
              )}
            </section>
          </div>
        </>
      )}
    </div>
  );
}

function toneClass(tone: string): string {
  if (tone === 'coral') return 'coral';
  if (tone === 'neutral') return 'primary';
  return tone;
}
