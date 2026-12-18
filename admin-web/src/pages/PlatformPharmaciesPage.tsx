import { useMemo, useState } from 'react';
import { useMutation, useQuery, useQueryClient } from '@tanstack/react-query';
import {
  archivePharmacy,
  createPharmacy,
  fetchPlatformPharmacies,
  fetchPlatformProfiles,
  reactivatePharmacy,
  reviewPharmacy,
  suspendPharmacy,
  transferPharmacyOwnership,
} from '../lib/api';
import { useToast } from '../components/Toast';
import { formatDate } from '../lib/format';
import type { PharmacyStatus } from '../lib/types';

const STATUS_LABEL: Record<PharmacyStatus, string> = {
  draft: 'مسودة',
  pending_review: 'بانتظار المراجعة',
  approved: 'معتمدة',
  rejected: 'مرفوضة',
  suspended: 'موقوفة',
  archived: 'مؤرشفة',
};

const EMPTY_FORM = {
  slug: '',
  name: '',
  owner_profile_id: '',
  email: '',
  phone: '',
  address_text: '',
};

export function PlatformPharmaciesPage() {
  const queryClient = useQueryClient();
  const toast = useToast();
  const [form, setForm] = useState(EMPTY_FORM);
  const [filter, setFilter] = useState<'all' | PharmacyStatus>('all');
  const [busyId, setBusyId] = useState<number | null>(null);

  const pharmaciesQuery = useQuery({
    queryKey: ['platform-pharmacies'],
    queryFn: fetchPlatformPharmacies,
  });
  const profilesQuery = useQuery({
    queryKey: ['platform-profiles'],
    queryFn: fetchPlatformProfiles,
  });

  const profiles = profilesQuery.data ?? [];
  const rows = useMemo(() => {
    const all = pharmaciesQuery.data ?? [];
    return filter === 'all'
      ? all
      : all.filter((pharmacy) => pharmacy.status === filter);
  }, [filter, pharmaciesQuery.data]);

  const invalidate = () => {
    void queryClient.invalidateQueries({ queryKey: ['platform-pharmacies'] });
    void queryClient.invalidateQueries({ queryKey: ['platform-counts'] });
    void queryClient.invalidateQueries({ queryKey: ['platform-audit'] });
    void queryClient.invalidateQueries({ queryKey: ['platform-profiles'] });
  };

  const createMutation = useMutation({
    mutationFn: () =>
      createPharmacy({
        slug: form.slug.trim(),
        name: form.name.trim(),
        owner_profile_id: Number(form.owner_profile_id),
        email: form.email.trim() || null,
        phone: form.phone.trim() || null,
        address_text: form.address_text.trim(),
      }),
    onSuccess: (id) => {
      toast.success(`تم إنشاء الصيدلية #${id} كمسودة.`);
      setForm(EMPTY_FORM);
      invalidate();
    },
    onError: (error) =>
      toast.error(error instanceof Error ? error.message : 'تعذّر إنشاء الصيدلية.'),
  });

  const runAction = async (
    id: number,
    label: string,
    action: (note: string) => Promise<void>,
    askForNote = false,
  ) => {
    if (!window.confirm(`تأكيد ${label} للصيدلية #${id}؟`)) return;
    const note = askForNote ? window.prompt('ملاحظة/السبب (اختياري):') ?? '' : '';
    setBusyId(id);
    try {
      await action(note);
      toast.success(`تم تنفيذ: ${label}.`);
      invalidate();
    } catch (error) {
      toast.error(error instanceof Error ? error.message : 'تعذّر تنفيذ الإجراء.');
    } finally {
      setBusyId(null);
    }
  };

  const canCreate =
    form.slug.trim().length > 1 &&
    form.name.trim().length > 1 &&
    Number(form.owner_profile_id) > 0;

  return (
    <div className="page-stack">
      <section className="card">
        <div className="card-header">
          <div>
            <h3>تسجيل صيدلية جديدة</h3>
            <p>
              ينشئ السجل حالة draft وعضوية مالك نشطة عبر RPC آمن. لا يتم منح
              صلاحية منصة.
            </p>
          </div>
        </div>
        <div className="platform-form-grid">
          <label>
            <span>الاسم</span>
            <input
              value={form.name}
              onChange={(event) =>
                setForm((current) => ({ ...current, name: event.target.value }))
              }
              required
            />
          </label>
          <label>
            <span>المعرّف اللاتيني (slug)</span>
            <input
              dir="ltr"
              value={form.slug}
              placeholder="example-pharmacy"
              onChange={(event) =>
                setForm((current) => ({ ...current, slug: event.target.value }))
              }
              required
            />
          </label>
          <label>
            <span>المالك</span>
            <select
              value={form.owner_profile_id}
              onChange={(event) =>
                setForm((current) => ({
                  ...current,
                  owner_profile_id: event.target.value,
                }))
              }
              required
            >
              <option value="">اختر حساباً نشطاً</option>
              {profiles
                .filter((profile) => profile.account_status !== 'suspended')
                .map((profile) => (
                  <option key={profile.id} value={profile.id}>
                    {profile.name} · {profile.email || profile.phone}
                  </option>
                ))}
            </select>
          </label>
          <label>
            <span>البريد الإلكتروني</span>
            <input
              type="email"
              value={form.email}
              onChange={(event) =>
                setForm((current) => ({ ...current, email: event.target.value }))
              }
            />
          </label>
          <label>
            <span>الهاتف</span>
            <input
              value={form.phone}
              onChange={(event) =>
                setForm((current) => ({ ...current, phone: event.target.value }))
              }
            />
          </label>
          <label>
            <span>العنوان</span>
            <input
              value={form.address_text}
              onChange={(event) =>
                setForm((current) => ({
                  ...current,
                  address_text: event.target.value,
                }))
              }
            />
          </label>
        </div>
        <div className="settings-actions-buttons">
          <button
            type="button"
            className="btn btn-primary"
            disabled={!canCreate || createMutation.isPending}
            onClick={() => createMutation.mutate()}
          >
            إنشاء الصيدلية
          </button>
        </div>
      </section>

      <section className="card">
        <div className="card-header">
          <div>
            <h3>دليل الصيدليات</h3>
            <p>{rows.length} صيدلية مطابقة</p>
          </div>
          <select
            value={filter}
            onChange={(event) =>
              setFilter(event.target.value as 'all' | PharmacyStatus)
            }
          >
            <option value="all">كل الحالات</option>
            {Object.entries(STATUS_LABEL).map(([value, label]) => (
              <option key={value} value={value}>
                {label}
              </option>
            ))}
          </select>
        </div>
        {pharmaciesQuery.isLoading ? (
          <div className="table-skeleton" />
        ) : (
          <div className="table-scroll">
            <table className="data-table phase-table">
              <thead>
                <tr>
                  <th>الصيدلية</th>
                  <th>المعرّف</th>
                  <th>الحالة</th>
                  <th>المالك</th>
                  <th>التاريخ</th>
                  <th>الإجراءات</th>
                </tr>
              </thead>
              <tbody>
                {rows.map((pharmacy) => (
                  <tr key={pharmacy.id}>
                    <td>{pharmacy.name}</td>
                    <td dir="ltr">{pharmacy.slug}</td>
                    <td>{STATUS_LABEL[pharmacy.status] ?? pharmacy.status}</td>
                    <td>#{pharmacy.owner_profile_id ?? '—'}</td>
                    <td>{formatDate(pharmacy.created_at)}</td>
                    <td>
                      <div className="platform-row-actions">
                        <button
                          type="button"
                          className="btn btn-sm"
                          disabled={busyId === pharmacy.id}
                          onClick={() =>
                            void runAction(
                              pharmacy.id,
                              'الاعتماد',
                              (note) => reviewPharmacy(pharmacy.id, 'approved', note),
                              true,
                            )
                          }
                        >
                          اعتماد
                        </button>
                        <button
                          type="button"
                          className="btn btn-sm btn-danger-ghost"
                          disabled={busyId === pharmacy.id}
                          onClick={() =>
                            void runAction(
                              pharmacy.id,
                              'الرفض',
                              (note) => reviewPharmacy(pharmacy.id, 'rejected', note),
                              true,
                            )
                          }
                        >
                          رفض
                        </button>
                        <button
                          type="button"
                          className="btn btn-sm"
                          disabled={busyId === pharmacy.id}
                          onClick={() =>
                            void runAction(
                              pharmacy.id,
                              'الإيقاف',
                              (note) => suspendPharmacy(pharmacy.id, note),
                              true,
                            )
                          }
                        >
                          إيقاف
                        </button>
                        <button
                          type="button"
                          className="btn btn-sm"
                          disabled={busyId === pharmacy.id}
                          onClick={() =>
                            void runAction(
                              pharmacy.id,
                              'إعادة التفعيل',
                              (note) => reactivatePharmacy(pharmacy.id, note),
                              true,
                            )
                          }
                        >
                          تفعيل
                        </button>
                        <button
                          type="button"
                          className="btn btn-sm btn-danger-ghost"
                          disabled={busyId === pharmacy.id}
                          onClick={() => {
                            const raw = window.prompt('معرف ملف المالك الجديد:');
                            if (!raw) return;
                            const newOwner = Number(raw);
                            if (!Number.isFinite(newOwner) || newOwner <= 0) {
                              toast.error('معرف المالك غير صالح.');
                              return;
                            }
                            void runAction(pharmacy.id, 'تغيير المالك', () =>
                              transferPharmacyOwnership(pharmacy.id, newOwner),
                            );
                          }}
                        >
                          تغيير المالك
                        </button>
                        <button
                          type="button"
                          className="btn btn-sm btn-danger-ghost"
                          disabled={busyId === pharmacy.id}
                          onClick={() =>
                            void runAction(
                              pharmacy.id,
                              'الأرشفة',
                              (note) => archivePharmacy(pharmacy.id, note),
                              true,
                            )
                          }
                        >
                          أرشفة
                        </button>
                      </div>
                    </td>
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
