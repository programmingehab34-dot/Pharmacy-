import { useEffect, useState } from 'react';
import { useMutation, useQuery, useQueryClient } from '@tanstack/react-query';
import { fetchPlatformSettings, savePlatformSetting } from '../lib/api';
import { useToast } from '../components/Toast';
import { formatDate } from '../lib/format';

export function PlatformSettingsPage() {
  const queryClient = useQueryClient();
  const toast = useToast();
  const [selected, setSelected] = useState('');
  const [value, setValue] = useState('{}');

  const settingsQuery = useQuery({
    queryKey: ['platform-settings'],
    queryFn: fetchPlatformSettings,
  });

  useEffect(() => {
    const settings = settingsQuery.data ?? [];
    if (settings.length === 0) return;
    const current = settings.find((item) => item.key === selected) ?? settings[0];
    setSelected(current.key);
    setValue(JSON.stringify(current.value ?? {}, null, 2));
  }, [selected, settingsQuery.data]);

  const mutation = useMutation({
    mutationFn: () => {
      const parsed = JSON.parse(value) as unknown;
      if (!parsed || typeof parsed !== 'object' || Array.isArray(parsed)) {
        throw new Error('القيمة يجب أن تكون كائن JSON.');
      }
      return savePlatformSetting(selected, parsed);
    },
    onSuccess: () => {
      toast.success('تم حفظ إعداد المنصة.');
      void queryClient.invalidateQueries({ queryKey: ['platform-settings'] });
    },
    onError: (error) =>
      toast.error(
        error instanceof Error ? error.message : 'تعذّر حفظ إعداد المنصة.',
      ),
  });

  return (
    <div className="page-stack">
      <section className="card">
        <div className="card-header">
          <div>
            <h3>إعدادات المنصة</h3>
            <p>تُقرأ وتُكتب من حسابات المنصة عبر RLS</p>
          </div>
        </div>
        <div className="platform-form-grid">
          <label>
            <span>المفتاح</span>
            <select
              value={selected}
              onChange={(event) => setSelected(event.target.value)}
            >
              {(settingsQuery.data ?? []).map((item) => (
                <option key={item.key} value={item.key}>
                  {item.key}
                </option>
              ))}
            </select>
          </label>
          <label>
            <span>القيمة (JSON)</span>
            <textarea
              dir="ltr"
              rows={8}
              value={value}
              onChange={(event) => setValue(event.target.value)}
            />
          </label>
        </div>
        <div className="settings-actions-buttons">
          <button
            type="button"
            className="btn btn-primary"
            disabled={!selected || mutation.isPending || (settingsQuery.data ?? []).length === 0}
            onClick={() => mutation.mutate()}
          >
            حفظ الإعداد
          </button>
        </div>
        <div className="table-scroll">
          <table className="data-table phase-table">
            <thead>
              <tr>
                <th>المفتاح</th>
                <th>عام</th>
                <th>آخر تحديث</th>
              </tr>
            </thead>
            <tbody>
              {(settingsQuery.data ?? []).map((item) => (
                <tr key={item.key}>
                  <td dir="ltr">{item.key}</td>
                  <td>{item.is_public ? 'نعم' : 'لا'}</td>
                  <td>{formatDate(item.updated_at)}</td>
                </tr>
              ))}
            </tbody>
          </table>
        </div>
      </section>
    </div>
  );
}
