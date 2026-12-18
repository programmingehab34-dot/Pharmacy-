import { useQuery } from '@tanstack/react-query';
import { Link } from 'react-router-dom';
import {
  AlertTriangle,
  Building2,
  CircleCheck,
  Clock3,
  ShoppingBag,
  Users,
  Wallet,
} from 'lucide-react';
import {
  fetchPlatformAuditLogs,
  fetchPlatformCounts,
  fetchPlatformPharmacies,
} from '../lib/api';
import { formatDate, formatNumber, formatPrice } from '../lib/format';
import type { PharmacyStatus } from '../lib/types';

const STATUS_LABEL: Record<PharmacyStatus, string> = {
  draft: 'مسودة',
  pending_review: 'بانتظار المراجعة',
  approved: 'معتمدة',
  rejected: 'مرفوضة',
  suspended: 'موقوفة',
  archived: 'مؤرشفة',
};

export function PlatformDashboardPage() {
  const countsQuery = useQuery({
    queryKey: ['platform-counts'],
    queryFn: fetchPlatformCounts,
  });
  const pharmaciesQuery = useQuery({
    queryKey: ['platform-pharmacies'],
    queryFn: fetchPlatformPharmacies,
  });
  const auditQuery = useQuery({
    queryKey: ['platform-audit'],
    queryFn: () => fetchPlatformAuditLogs(8),
  });

  const counts = countsQuery.data;
  const pending = (pharmaciesQuery.data ?? []).filter(
    (pharmacy) => pharmacy.status === 'pending_review',
  );
  const recent = pharmaciesQuery.data?.slice(0, 8) ?? [];

  return (
    <div className="page-stack">
      {countsQuery.isError ? (
        <div className="inline-error" role="alert">
          {countsQuery.error?.message ?? 'تعذّر تحميل إحصاءات المنصة.'}
        </div>
      ) : null}

      <section className="kpi-grid" aria-label="مؤشرات المنصة">
        <div className="kpi-card tone-primary">
          <span className="kpi-icon"><Building2 size={22} /></span>
          <span className="kpi-value">
            {formatNumber(counts?.pharmacies_total ?? 0)}
          </span>
          <span className="kpi-label">إجمالي الصيدليات</span>
          <span className="kpi-hint">
            {formatNumber(counts?.pharmacies_approved ?? 0)} معتمدة
          </span>
        </div>
        <div className="kpi-card tone-warning">
          <span className="kpi-icon"><Clock3 size={22} /></span>
          <span className="kpi-value">
            {formatNumber(counts?.pharmacies_pending ?? 0)}
          </span>
          <span className="kpi-label">طلبات بانتظار المراجعة</span>
          <span className="kpi-hint">تحتاج قرار إدارة المنصة</span>
        </div>
        <div className="kpi-card tone-coral">
          <span className="kpi-icon"><AlertTriangle size={22} /></span>
          <span className="kpi-value">
            {formatNumber(counts?.pharmacies_suspended ?? 0)}
          </span>
          <span className="kpi-label">صيدليات موقوفة</span>
          <span className="kpi-hint">لا تقبل طلبات جديدة</span>
        </div>
        <div className="kpi-card tone-success">
          <span className="kpi-icon"><Users size={22} /></span>
          <span className="kpi-value">
            {formatNumber(counts?.profiles_total ?? 0)}
          </span>
          <span className="kpi-label">المستخدمون النشطون</span>
          <span className="kpi-hint">عملاء وصيدليون</span>
        </div>
        <div className="kpi-card tone-primary">
          <span className="kpi-icon"><ShoppingBag size={22} /></span>
          <span className="kpi-value">
            {formatNumber(counts?.orders_total ?? 0)}
          </span>
          <span className="kpi-label">إجمالي الطلبات</span>
          <span className="kpi-hint">
            {formatNumber(counts?.orders_today ?? 0)} اليوم
          </span>
        </div>
        <div className="kpi-card tone-success">
          <span className="kpi-icon"><Wallet size={22} /></span>
          <span className="kpi-value">
            {formatPrice(counts?.gmv_total ?? 0)}
          </span>
          <span className="kpi-label">قيمة الطلبات</span>
          <span className="kpi-hint">باستثناء الملغاة</span>
        </div>
      </section>

      <div className="dashboard-grid">
        <section className="card">
          <div className="card-header">
            <div>
              <h3>الصيدليات قيد المراجعة</h3>
              <p>اعتماد أو رفض الطلبات المقدمة حديثاً</p>
            </div>
            <Link to="/platform/pharmacies" className="card-foot-link">
              إدارة الصيدليات
            </Link>
          </div>
          {pharmaciesQuery.isLoading ? (
            <div className="table-skeleton" />
          ) : pending.length === 0 ? (
            <div className="empty-state">لا توجد طلبات بانتظار المراجعة.</div>
          ) : (
            <div className="table-scroll">
              <table className="data-table phase-table">
                <thead>
                  <tr>
                    <th>الصيدلية</th>
                    <th>المعرّف</th>
                    <th>تاريخ التسجيل</th>
                  </tr>
                </thead>
                <tbody>
                  {pending.map((pharmacy) => (
                    <tr key={pharmacy.id}>
                      <td>{pharmacy.name}</td>
                      <td dir="ltr">{pharmacy.slug}</td>
                      <td>{formatDate(pharmacy.created_at)}</td>
                    </tr>
                  ))}
                </tbody>
              </table>
            </div>
          )}
        </section>

        <section className="card">
          <div className="card-header">
            <div>
              <h3>أحدث الصيدليات</h3>
              <p>حالة التسجيل الحالية</p>
            </div>
          </div>
          <div className="table-scroll">
            <table className="data-table phase-table">
              <thead>
                <tr>
                  <th>الصيدلية</th>
                  <th>الحالة</th>
                </tr>
              </thead>
              <tbody>
                {recent.map((pharmacy) => (
                  <tr key={pharmacy.id}>
                    <td>{pharmacy.name}</td>
                    <td>{STATUS_LABEL[pharmacy.status] ?? pharmacy.status}</td>
                  </tr>
                ))}
              </tbody>
            </table>
          </div>
        </section>
      </div>

      <section className="card">
        <div className="card-header">
          <div>
            <h3>آخر الإجراءات الإدارية</h3>
            <p>سجل تدقيق موثّق من قاعدة البيانات</p>
          </div>
          <Link to="/platform/audit" className="card-foot-link">
            السجل الكامل
          </Link>
        </div>
        {auditQuery.isLoading ? (
          <div className="table-skeleton" />
        ) : (auditQuery.data ?? []).length === 0 ? (
          <div className="empty-state">لا توجد إجراءات مسجلة بعد.</div>
        ) : (
          <div className="table-scroll">
            <table className="data-table phase-table">
              <thead>
                <tr>
                  <th>الإجراء</th>
                  <th>الكيان</th>
                  <th>الوقت</th>
                </tr>
              </thead>
              <tbody>
                {(auditQuery.data ?? []).map((log) => (
                  <tr key={log.id}>
                    <td dir="ltr">{log.action}</td>
                    <td>
                      {log.entity_type ?? '—'} {log.entity_id ?? ''}
                    </td>
                    <td>{formatDate(log.created_at)}</td>
                  </tr>
                ))}
              </tbody>
            </table>
          </div>
        )}
      </section>

      <div className="platform-success-note">
        <CircleCheck size={16} /> كل الأرقام أعلاه من استعلامات Supabase الفعلية.
      </div>
    </div>
  );
}
