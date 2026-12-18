import { useEffect, useState, type FormEvent } from 'react';
import { useMutation, useQuery, useQueryClient } from '@tanstack/react-query';
import {
  AlertTriangle,
  Building2,
  CheckCircle2,
  Clock3,
  Loader2,
  MapPin,
  Phone,
  RefreshCw,
  Save,
  ShieldCheck,
  Truck,
  User,
} from 'lucide-react';
import { useAuth } from '../auth/AuthProvider';
import { useToast } from '../components/Toast';
import { fetchStoreSettings, saveStoreSettings } from '../lib/api';
import { formatDate, formatNumber } from '../lib/format';

interface SettingsForm {
  delivery_fee: string;
  free_delivery_threshold: string;
  pharmacy_phone: string;
  pharmacy_address: string;
  support_hours: string;
}

const EMPTY_FORM: SettingsForm = {
  delivery_fee: '1000',
  free_delivery_threshold: '10000',
  pharmacy_phone: '',
  pharmacy_address: '',
  support_hours: '',
};

function SettingsSkeleton() {
  return (
    <div className="phase-page" aria-busy="true">
      <div className="skeleton toolbar-skeleton" />
      <div className="settings-grid">
        <div className="skeleton settings-skeleton" />
        <div className="skeleton settings-skeleton" />
      </div>
    </div>
  );
}

export function SettingsPage() {
  const { activePharmacyId } = useAuth();
  const { profile } = useAuth();
  const toast = useToast();
  const queryClient = useQueryClient();
  const [form, setForm] = useState<SettingsForm>(EMPTY_FORM);
  const [formError, setFormError] = useState<string | null>(null);

  const settingsQuery = useQuery({
    queryKey: ['settings', activePharmacyId],
    queryFn: () => fetchStoreSettings(),
  });

  useEffect(() => {
    if (!settingsQuery.data) return;
    setForm({
      delivery_fee: String(settingsQuery.data.delivery_fee),
      free_delivery_threshold: String(
        settingsQuery.data.free_delivery_threshold,
      ),
      pharmacy_phone: settingsQuery.data.pharmacy_phone,
      pharmacy_address: settingsQuery.data.pharmacy_address,
      support_hours: settingsQuery.data.support_hours,
    });
  }, [settingsQuery.data]);

  const saveMutation = useMutation({
    mutationFn: () =>
      saveStoreSettings({
        delivery_fee: Number(form.delivery_fee),
        free_delivery_threshold: Number(form.free_delivery_threshold),
        currency: settingsQuery.data?.currency || 'YER',
        pharmacy_phone: form.pharmacy_phone.trim(),
        pharmacy_address: form.pharmacy_address.trim(),
        support_hours: form.support_hours.trim(),
      }),
    onSuccess: () => {
      setFormError(null);
      toast.success('تم حفظ إعدادات المتجر. ستُطبق على الطلبات الجديدة.');
      void queryClient.invalidateQueries({ queryKey: ['settings'] });
      void queryClient.invalidateQueries({ queryKey: ['dashboard'] });
    },
    onError: (error) => {
      setFormError(
        error instanceof Error ? error.message : 'تعذّر حفظ الإعدادات.',
      );
    },
  });

  const update = (key: keyof SettingsForm, value: string) => {
    setForm((current) => ({ ...current, [key]: value }));
  };

  const onSubmit = (event: FormEvent) => {
    event.preventDefault();
    setFormError(null);

    const fee = Number(form.delivery_fee);
    const threshold = Number(form.free_delivery_threshold);

    if (!Number.isFinite(fee) || fee < 0) {
      setFormError('رسوم التوصيل يجب أن تكون رقماً صفراً أو أكبر.');
      return;
    }
    if (!Number.isFinite(threshold) || threshold <= 0) {
      setFormError('حد التوصيل المجاني يجب أن يكون رقماً أكبر من صفر.');
      return;
    }
    if (!form.pharmacy_phone.trim()) {
      setFormError('أدخل رقم هاتف الصيدلية.');
      return;
    }
    if (!form.pharmacy_address.trim()) {
      setFormError('أدخل عنوان الصيدلية.');
      return;
    }
    if (!form.support_hours.trim()) {
      setFormError('أدخل ساعات عمل الدعم.');
      return;
    }

    saveMutation.mutate();
  };

  if (settingsQuery.isLoading) return <SettingsSkeleton />;

  if (settingsQuery.isError) {
    return (
      <div className="card error-card">
        <span className="error-card-icon">
          <AlertTriangle size={26} />
        </span>
        <h2>تعذّر تحميل الإعدادات</h2>
        <p>
          {settingsQuery.error instanceof Error
            ? settingsQuery.error.message
            : 'حدث خطأ غير متوقع.'}
        </p>
        <button
          type="button"
          className="btn btn-primary"
          onClick={() => void settingsQuery.refetch()}
        >
          <RefreshCw size={17} />
          إعادة المحاولة
        </button>
      </div>
    );
  }

  const settings = settingsQuery.data;
  const fee = Number(form.delivery_fee) || 0;
  const threshold = Number(form.free_delivery_threshold) || 0;
  const feeLabel = formatNumber(fee);
  const thresholdLabel = formatNumber(threshold);

  return (
    <div className="phase-page settings-page">
      <form className="settings-grid" onSubmit={onSubmit}>
        <section className="card settings-card">
          <header className="settings-card-head">
            <span className="settings-icon">
              <Truck size={21} />
            </span>
            <div>
              <h3>التوصيل والدفع</h3>
              <p>تُستخدم هذه القيم عند إنشاء أي طلب جديد من التطبيق.</p>
            </div>
          </header>

          <div className="form-grid">
            <div className="field">
              <label className="field-label" htmlFor="delivery-fee">
                رسوم التوصيل <em>*</em>
              </label>
              <input
                id="delivery-fee"
                className="input input-ltr"
                type="number"
                min={0}
                step={1}
                value={form.delivery_fee}
                onChange={(event) =>
                  update('delivery_fee', event.target.value)
                }
                placeholder="1000"
              />
              <span className="field-hint">بالريال اليمني، وتُلغى تلقائياً عند بلوغ حد التوصيل المجاني.</span>
            </div>

            <div className="field">
              <label className="field-label" htmlFor="free-threshold">
                حد التوصيل المجاني <em>*</em>
              </label>
              <input
                id="free-threshold"
                className="input input-ltr"
                type="number"
                min={1}
                step={1}
                value={form.free_delivery_threshold}
                onChange={(event) =>
                  update('free_delivery_threshold', event.target.value)
                }
                placeholder="10000"
              />
              <span className="field-hint">
                يصبح التوصيل مجانياً عندما يساوي مجموع السلة هذا المبلغ أو يتجاوزه.
              </span>
            </div>
          </div>

          <div className="settings-preview">
            <div className="settings-preview-row">
              <span>رسوم التوصيل الحالية</span>
              <strong>{fee === 0 ? 'مجاني' : `${feeLabel} ر.ي`}</strong>
            </div>
            <div className="settings-preview-row">
              <span>التوصيل المجاني من</span>
              <strong>{thresholdLabel} ر.ي</strong>
            </div>
            <p>
              مثال: سلة بقيمة {formatNumber(Math.max(threshold - 1, 0))} ر.ي
              تدفع {fee === 0 ? '0' : feeLabel} ر.ي توصيل، وسلة بقيمة{' '}
              {thresholdLabel} ر.ي فأكثر توصيلها مجاني.
            </p>
          </div>
        </section>

        <section className="card settings-card">
          <header className="settings-card-head">
            <span className="settings-icon">
              <Building2 size={21} />
            </span>
            <div>
              <h3>بيانات الصيدلية</h3>
              <p>تظهر للعميل في التطبيق وصفحات التواصل.</p>
            </div>
          </header>

          <div className="field">
            <label className="field-label" htmlFor="pharmacy-phone">
              رقم هاتف الصيدلية <em>*</em>
            </label>
            <div className="input-with-icon">
              <Phone size={16} />
              <input
                id="pharmacy-phone"
                className="input input-ltr"
                type="tel"
                value={form.pharmacy_phone}
                onChange={(event) =>
                  update('pharmacy_phone', event.target.value)
                }
                placeholder="+967 1 234 567"
              />
            </div>
          </div>

          <div className="field">
            <label className="field-label" htmlFor="pharmacy-address">
              عنوان الصيدلية <em>*</em>
            </label>
            <div className="input-with-icon">
              <MapPin size={16} />
              <input
                id="pharmacy-address"
                className="input"
                type="text"
                value={form.pharmacy_address}
                onChange={(event) =>
                  update('pharmacy_address', event.target.value)
                }
                placeholder="صنعاء - شارع حدة - أمام مستشفى السعودي الألماني"
              />
            </div>
          </div>

          <div className="field">
            <label className="field-label" htmlFor="support-hours">
              ساعات عمل الدعم <em>*</em>
            </label>
            <div className="input-with-icon">
              <Clock3 size={16} />
              <input
                id="support-hours"
                className="input"
                type="text"
                value={form.support_hours}
                onChange={(event) =>
                  update('support_hours', event.target.value)
                }
                placeholder="يومياً من 8 صباحاً حتى 11 مساءً"
              />
            </div>
          </div>

          <div className="settings-meta">
            <span>
              <ShieldCheck size={15} />
              العملة الحالية: {settings?.currency || 'YER'}
            </span>
            {settings?.updated_at ? (
              <span>آخر تحديث: {formatDate(settings.updated_at)}</span>
            ) : null}
          </div>
        </section>

        <section className="card settings-card settings-account-card">
          <header className="settings-card-head">
            <span className="settings-icon">
              <User size={21} />
            </span>
            <div>
              <h3>حساب المدير</h3>
              <p>الحساب المستخدم حالياً للوصول إلى لوحة التحكم.</p>
            </div>
          </header>

          <div className="settings-account">
            <div className="settings-account-row">
              <span>الاسم</span>
              <strong>{profile?.name || 'مدير الصيدلية'}</strong>
            </div>
            <div className="settings-account-row">
              <span>البريد الإلكتروني</span>
              <strong dir="ltr">{profile?.email || '—'}</strong>
            </div>
            <div className="settings-account-row">
              <span>الصلاحية</span>
              <strong>
                {profile?.role === 'admin' ? 'مدير النظام' : 'مستخدم'}
              </strong>
            </div>
          </div>

          <div className="settings-note">
            <ShieldCheck size={17} />
            <p>
              هذه اللوحة تستخدم مفتاح publishable فقط مع سياسات RLS. لا تضع
              مفتاح service_role في أي ملف واجهة.
            </p>
          </div>
        </section>

        <div className="settings-actions">
          {formError ? (
            <div className="inline-error">
              <p>{formError}</p>
            </div>
          ) : null}
          <div className="settings-actions-buttons">
            <span className="footer-note">
              <CheckCircle2 size={14} />
              تُطبق القيم على الطلبات الجديدة بعد الحفظ
            </span>
            <button
              type="submit"
              className="btn btn-primary"
              disabled={saveMutation.isPending}
            >
              {saveMutation.isPending ? (
                <Loader2 size={17} className="spin" />
              ) : (
                <Save size={17} />
              )}
              حفظ الإعدادات
            </button>
          </div>
        </div>
      </form>
    </div>
  );
}
