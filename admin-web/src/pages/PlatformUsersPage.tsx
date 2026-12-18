import { useMemo, useState } from 'react';
import { useQuery } from '@tanstack/react-query';
import { fetchPlatformProfiles } from '../lib/api';
import { formatDate } from '../lib/format';

export function PlatformUsersPage() {
  const [search, setSearch] = useState('');
  const profilesQuery = useQuery({
    queryKey: ['platform-profiles'],
    queryFn: fetchPlatformProfiles,
  });

  const rows = useMemo(() => {
    const term = search.trim().toLowerCase();
    const all = profilesQuery.data ?? [];
    if (!term) return all;
    return all.filter((profile) =>
      [profile.name, profile.email, profile.phone]
        .filter(Boolean)
        .some((value) => value!.toLowerCase().includes(term)),
    );
  }, [profilesQuery.data, search]);

  return (
    <div className="page-stack">
      <section className="card">
        <div className="card-header">
          <div>
            <h3>ملفات المستخدمين</h3>
            <p>{rows.length} حساب مطابق للبحث</p>
          </div>
          <input
            type="search"
            placeholder="بحث بالاسم أو البريد أو الهاتف"
            value={search}
            onChange={(event) => setSearch(event.target.value)}
          />
        </div>
        {profilesQuery.isLoading ? (
          <div className="table-skeleton" />
        ) : profilesQuery.isError ? (
          <div className="inline-error" role="alert">
            {profilesQuery.error?.message ?? 'تعذّر تحميل المستخدمين.'}
          </div>
        ) : (
          <div className="table-scroll">
            <table className="data-table phase-table">
              <thead>
                <tr>
                  <th>المستخدم</th>
                  <th>البريد</th>
                  <th>الهاتف</th>
                  <th>الدور الأساسي</th>
                  <th>الحالة</th>
                  <th>التاريخ</th>
                </tr>
              </thead>
              <tbody>
                {rows.map((profile) => (
                  <tr key={profile.id}>
                    <td>{profile.name}</td>
                    <td dir="ltr">{profile.email || '—'}</td>
                    <td dir="ltr">{profile.phone || '—'}</td>
                    <td>{profile.role}</td>
                    <td>{profile.account_status ?? 'active'}</td>
                    <td>{formatDate(profile.created_at)}</td>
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
