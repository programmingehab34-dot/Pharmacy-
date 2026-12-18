import { useState } from 'react';
import { useMutation, useQuery, useQueryClient } from '@tanstack/react-query';
import {
  fetchPlatformCategories,
  fetchPlatformCities,
  fetchPlatformDistricts,
  savePlatformCategory,
  savePlatformCity,
  savePlatformDistrict,
} from '../lib/api';
import { useToast } from '../components/Toast';
import type { CategoryInput, CityInput, DistrictInput } from '../lib/api';

const EMPTY_CATEGORY: CategoryInput = {
  slug: '',
  name_ar: '',
  name_en: '',
  description: '',
  sort_order: 0,
  is_active: true,
};
const EMPTY_CITY: CityInput = { name_ar: '', name_en: '', is_active: true };
const EMPTY_DISTRICT: DistrictInput = {
  city_id: 0,
  name_ar: '',
  name_en: '',
  is_active: true,
};

export function PlatformTaxonomyPage() {
  const queryClient = useQueryClient();
  const toast = useToast();
  const [category, setCategory] = useState<CategoryInput>(EMPTY_CATEGORY);
  const [city, setCity] = useState<CityInput>(EMPTY_CITY);
  const [district, setDistrict] = useState<DistrictInput>(EMPTY_DISTRICT);

  const categoriesQuery = useQuery({
    queryKey: ['platform-categories'],
    queryFn: fetchPlatformCategories,
  });
  const citiesQuery = useQuery({
    queryKey: ['platform-cities'],
    queryFn: fetchPlatformCities,
  });
  const districtsQuery = useQuery({
    queryKey: ['platform-districts'],
    queryFn: () => fetchPlatformDistricts(),
  });

  const invalidateAll = () => {
    void queryClient.invalidateQueries({ queryKey: ['platform-categories'] });
    void queryClient.invalidateQueries({ queryKey: ['platform-cities'] });
    void queryClient.invalidateQueries({ queryKey: ['platform-districts'] });
  };

  const categoryMutation = useMutation({
    mutationFn: () => savePlatformCategory(category),
    onSuccess: () => {
      setCategory(EMPTY_CATEGORY);
      invalidateAll();
      toast.success('تم حفظ التصنيف.');
    },
    onError: (error) =>
      toast.error(error instanceof Error ? error.message : 'تعذّر حفظ التصنيف.'),
  });
  const cityMutation = useMutation({
    mutationFn: () => savePlatformCity(city),
    onSuccess: () => {
      setCity(EMPTY_CITY);
      invalidateAll();
      toast.success('تم حفظ المدينة.');
    },
    onError: (error) =>
      toast.error(error instanceof Error ? error.message : 'تعذّر حفظ المدينة.'),
  });
  const districtMutation = useMutation({
    mutationFn: () => savePlatformDistrict(district),
    onSuccess: () => {
      setDistrict(EMPTY_DISTRICT);
      invalidateAll();
      toast.success('تم حفظ المديرية.');
    },
    onError: (error) =>
      toast.error(error instanceof Error ? error.message : 'تعذّر حفظ المديرية.'),
  });

  return (
    <div className="page-stack">
      <section className="card">
        <div className="card-header">
          <div>
            <h3>تصنيفات المنتجات</h3>
            <p>تُستخدم في تصفية المنتجات والبحث</p>
          </div>
        </div>
        <div className="platform-form-grid">
          <label>
            <span>الاسم بالعربية</span>
            <input
              value={category.name_ar}
              onChange={(event) =>
                setCategory((current) => ({
                  ...current,
                  name_ar: event.target.value,
                }))
              }
            />
          </label>
          <label>
            <span>الاسم بالإنجليزية</span>
            <input
              dir="ltr"
              value={category.name_en ?? ''}
              onChange={(event) =>
                setCategory((current) => ({
                  ...current,
                  name_en: event.target.value,
                }))
              }
            />
          </label>
          <label>
            <span>Slug</span>
            <input
              dir="ltr"
              value={category.slug}
              onChange={(event) =>
                setCategory((current) => ({
                  ...current,
                  slug: event.target.value,
                }))
              }
            />
          </label>
          <label>
            <span>ترتيب العرض</span>
            <input
              type="number"
              value={category.sort_order ?? 0}
              onChange={(event) =>
                setCategory((current) => ({
                  ...current,
                  sort_order: Number(event.target.value),
                }))
              }
            />
          </label>
        </div>
        <div className="settings-actions-buttons">
          <button
            type="button"
            className="btn btn-primary"
            disabled={!category.slug.trim() || !category.name_ar.trim()}
            onClick={() => categoryMutation.mutate()}
          >
            حفظ التصنيف
          </button>
        </div>
        <div className="table-scroll">
          <table className="data-table phase-table">
            <thead>
              <tr>
                <th>الاسم</th>
                <th>Slug</th>
                <th>الحالة</th>
                <th>تعديل</th>
              </tr>
            </thead>
            <tbody>
              {(categoriesQuery.data ?? []).map((item) => (
                <tr key={item.id}>
                  <td>{item.name_ar}</td>
                  <td dir="ltr">{item.slug}</td>
                  <td>{item.is_active ? 'نشط' : 'غير نشط'}</td>
                  <td>
                    <button
                      type="button"
                      className="btn btn-sm"
                      onClick={() => setCategory({ ...item })}
                    >
                      تحميل للتعديل
                    </button>
                  </td>
                </tr>
              ))}
            </tbody>
          </table>
        </div>
      </section>

      <section className="card">
        <div className="card-header">
          <div>
            <h3>المدن والمديريات</h3>
            <p>تستخدم في نطاق توصيل الصيدليات وعناوين العملاء</p>
          </div>
        </div>
        <div className="platform-form-grid">
          <label>
            <span>المدينة</span>
            <input
              value={city.name_ar}
              onChange={(event) =>
                setCity((current) => ({ ...current, name_ar: event.target.value }))
              }
            />
          </label>
          <label>
            <span>City (EN)</span>
            <input
              dir="ltr"
              value={city.name_en ?? ''}
              onChange={(event) =>
                setCity((current) => ({ ...current, name_en: event.target.value }))
              }
            />
          </label>
          <label>
            <span>المديرية</span>
            <input
              value={district.name_ar}
              onChange={(event) =>
                setDistrict((current) => ({
                  ...current,
                  name_ar: event.target.value,
                }))
              }
            />
          </label>
          <label>
            <span>المدينة التابعة</span>
            <select
              value={district.city_id}
              onChange={(event) =>
                setDistrict((current) => ({
                  ...current,
                  city_id: Number(event.target.value),
                }))
              }
            >
              <option value={0}>اختر مدينة</option>
              {(citiesQuery.data ?? []).map((item) => (
                <option key={item.id} value={item.id}>
                  {item.name_ar}
                </option>
              ))}
            </select>
          </label>
        </div>
        <div className="settings-actions-buttons">
          <button
            type="button"
            className="btn btn-primary"
            disabled={!city.name_ar.trim()}
            onClick={() => cityMutation.mutate()}
          >
            حفظ المدينة
          </button>
          <button
            type="button"
            className="btn"
            disabled={!district.name_ar.trim() || district.city_id <= 0}
            onClick={() => districtMutation.mutate()}
          >
            حفظ المديرية
          </button>
        </div>
        <div className="table-scroll">
          <table className="data-table phase-table">
            <thead>
              <tr>
                <th>المدينة</th>
                <th>المديرية</th>
              </tr>
            </thead>
            <tbody>
              {(districtsQuery.data ?? []).map((item) => (
                <tr key={item.id}>
                  <td>
                    {(citiesQuery.data ?? []).find(
                      (cityItem) => cityItem.id === item.city_id,
                    )?.name_ar ?? `#${item.city_id}`}
                  </td>
                  <td>{item.name_ar}</td>
                </tr>
              ))}
            </tbody>
          </table>
        </div>
      </section>
    </div>
  );
}
