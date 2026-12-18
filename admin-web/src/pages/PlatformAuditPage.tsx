import { useState } from 'react';
import { useQuery } from '@tanstack/react-query';
import { fetchPlatformAuditLogs } from '../lib/api';
import { formatDate } from '../lib/format';

export function PlatformAuditPage() {
  const [limit, setLimit] = useState(50);
  const logsQuery = useQuery({
    queryKey: ['platform-audit', limit],
    queryFn: () => fetchPlatformAuditLogs(limit),
  });

  return (
    <div className="page-stack">
      <section className="card">
        <div className="card-header">
          <div>
            <h3>سجل العمليات الإدارية</h3>
            <p>سجلات للقراءة فقط من قاعدة البيانات</p>
          </div>
          <select
            value={limit}
            onChange={(event) => setLimit(Number(event.target.value))}
          >
            <option value={25}>25</option>
            <option value={50}>50</option>
            <option value={100}>100</option>
          </select>
        </div>
        {logsQuery.isLoading ? (
          <div className="table-skeleton" />
        ) : logsQuery.isError ? (
          <div className="inline-error" role="alert">
            {logsQuery.error?.message ?? 'تعذّر تحميل السجل.'}
          </div>
        ) : (
          <div className="table-scroll">
            <table className="data-table phase-table">
              <thead>
                <tr>
                  <th>الإجراء</th>
                  <th>الكيان</th>
                  <th>الصيدلية</th>
                  <th>المُنفّذ</th>
                  <th>البيانات</th>
                  <th>الوقت</th>
                </tr>
              </thead>
              <tbody>
                {(logsQuery.data ?? []).map((log) => (
                  <tr key={log.id}>
                    <td dir="ltr">{log.action}</td>
                    <td>
                      {log.entity_type ?? '—'} {log.entity_id ?? ''}
                    </td>
                    <td>#{log.pharmacy_id ?? '—'}</td>
                    <td>#{log.actor_profile_id ?? '—'}</td>
                    <td dir="ltr">
                      <code>
                        {JSON.stringify(log.metadata ?? {}).slice(0, 90)}
                      </code>
                    </td>
                    <td>{formatDate(log.created_at)}</td>
                  </tr>
                ))}
              </tbody>
            </table>
          </div>
        )}
      </section>
    </div>
  );
}
