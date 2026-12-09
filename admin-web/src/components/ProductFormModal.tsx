import { useEffect, useState, type FormEvent } from 'react';
import { Image as ImageIcon, Loader2, Pill } from 'lucide-react';
import { Modal } from './Modal';
import { CATEGORIES } from '../lib/constants';
import type { Product, ProductInput } from '../lib/types';

interface ProductFormModalProps {
  open: boolean;
  product: Product | null;
  saving: boolean;
  submitError: string | null;
  onClose: () => void;
  onSubmit: (input: ProductInput) => void;
}

interface FormState {
  name: string;
  description: string;
  price: string;
  category: string;
  stock: string;
  requires_prescription: boolean;
  active: boolean;
  image_url: string;
}

const EMPTY_FORM: FormState = {
  name: '',
  description: '',
  price: '',
  category: CATEGORIES[0],
  stock: '0',
  requires_prescription: false,
  active: true,
  image_url: '',
};

function fromProduct(product: Product): FormState {
  return {
    name: product.name,
    description: product.description,
    price: String(product.price),
    category: product.category,
    stock: String(product.stock),
    requires_prescription: product.requires_prescription,
    active: product.active,
    image_url: product.image_url ?? '',
  };
}

function Toggle({
  checked,
  onChange,
  label,
  hint,
}: {
  checked: boolean;
  onChange: (value: boolean) => void;
  label: string;
  hint: string;
}) {
  return (
    <div className="toggle-field">
      <span>
        <strong>{label}</strong>
        <small>{hint}</small>
      </span>
      <button
        type="button"
        role="switch"
        aria-checked={checked}
        aria-label={label}
        className={`switch${checked ? ' on' : ''}`}
        onClick={() => onChange(!checked)}
      >
        <span />
      </button>
    </div>
  );
}

export function ProductFormModal({
  open,
  product,
  saving,
  submitError,
  onClose,
  onSubmit,
}: ProductFormModalProps) {
  const [form, setForm] = useState<FormState>(EMPTY_FORM);
  const [validationError, setValidationError] = useState<string | null>(null);
  const [imageError, setImageError] = useState(false);

  useEffect(() => {
    if (!open) return;
    setForm(product ? fromProduct(product) : EMPTY_FORM);
    setValidationError(null);
    setImageError(false);
  }, [open, product]);

  useEffect(() => {
    setImageError(false);
  }, [form.image_url]);

  const update = <K extends keyof FormState>(key: K, value: FormState[K]) => {
    setForm((current) => ({ ...current, [key]: value }));
  };

  const submit = (event: FormEvent<HTMLFormElement>) => {
    event.preventDefault();
    setValidationError(null);

    const name = form.name.trim();
    if (!name) {
      setValidationError('اسم المنتج مطلوب.');
      return;
    }

    const price = Number(form.price);
    if (!form.price.trim() || !Number.isFinite(price) || price < 0) {
      setValidationError('أدخل سعراً صالحاً (0 أو أكثر).');
      return;
    }

    const stock = Number(form.stock);
    if (
      !form.stock.trim() ||
      !Number.isFinite(stock) ||
      !Number.isInteger(stock) ||
      stock < 0
    ) {
      setValidationError('أدخل كمية مخزون صحيحة (عدد صحيح 0 أو أكثر).');
      return;
    }

    if (!form.category) {
      setValidationError('اختر قسم المنتج.');
      return;
    }

    const imageUrl = form.image_url.trim();
    if (imageUrl && !/^https?:\/\//i.test(imageUrl)) {
      setValidationError(
        'رابط الصورة يجب أن يبدأ بـ http:// أو https://.',
      );
      return;
    }

    onSubmit({
      name,
      description: form.description.trim(),
      price,
      category: form.category,
      stock,
      requires_prescription: form.requires_prescription,
      active: form.active,
      image_url: imageUrl || null,
    });
  };

  const error = validationError || submitError;
  const imageUrl =
    form.image_url.trim() && /^https?:\/\//i.test(form.image_url.trim())
      ? form.image_url.trim()
      : null;

  return (
    <Modal
      open={open}
      onClose={saving ? () => undefined : onClose}
      title={product ? `تعديل المنتج #${product.id}` : 'إضافة منتج جديد'}
      subtitle={
        product
          ? 'عدّل بيانات المنتج ثم احفظ التغييرات.'
          : 'أضف منتجاً جديداً إلى كتالوج صيدلية العلا.'
      }
      size="lg"
      closeOnBackdrop={!saving}
      footer={
        <div className="modal-footer-actions">
          <button
            type="button"
            className="btn btn-ghost"
            onClick={onClose}
            disabled={saving}
          >
            إلغاء
          </button>
          <button
            type="submit"
            form="product-form"
            className="btn btn-primary"
            disabled={saving}
          >
            {saving ? (
              <Loader2 size={17} className="spin" />
            ) : (
              <Pill size={17} />
            )}
            {product ? 'حفظ التغييرات' : 'إضافة المنتج'}
          </button>
        </div>
      }
    >
      <form id="product-form" className="product-form" onSubmit={submit}>
        {error ? (
          <div className="alert alert-danger" role="alert">
            {error}
          </div>
        ) : null}

        <div className="form-grid">
          <label className="field span-2">
            <span className="field-label">
              اسم المنتج <em>*</em>
            </span>
            <input
              className="input"
              type="text"
              value={form.name}
              onChange={(event) => update('name', event.target.value)}
              placeholder="مثال: بانادول أدفانس 500 مجم"
              disabled={saving}
              autoFocus
              required
            />
          </label>

          <label className="field span-2">
            <span className="field-label">الوصف</span>
            <textarea
              className="input textarea"
              rows={3}
              value={form.description}
              onChange={(event) => update('description', event.target.value)}
              placeholder="وصف مختصر للمنتج يظهر للعميل في التطبيق."
              disabled={saving}
            />
          </label>

          <label className="field">
            <span className="field-label">
              القسم <em>*</em>
            </span>
            <select
              className="input select"
              value={form.category}
              onChange={(event) => update('category', event.target.value)}
              disabled={saving}
              required
            >
              {CATEGORIES.map((category) => (
                <option key={category} value={category}>
                  {category}
                </option>
              ))}
            </select>
          </label>

          <label className="field">
            <span className="field-label">
              السعر (ر.ي) <em>*</em>
            </span>
            <input
              className="input"
              type="number"
              min="0"
              step="0.01"
              inputMode="decimal"
              value={form.price}
              onChange={(event) => update('price', event.target.value)}
              placeholder="0"
              disabled={saving}
              required
            />
          </label>

          <label className="field">
            <span className="field-label">
              الكمية في المخزون <em>*</em>
            </span>
            <input
              className="input"
              type="number"
              min="0"
              step="1"
              inputMode="numeric"
              value={form.stock}
              onChange={(event) => update('stock', event.target.value)}
              placeholder="0"
              disabled={saving}
              required
            />
          </label>

          <div className="field">
            <span className="field-label">حالة المخزون</span>
            <div className={`stock-readout${Number(form.stock) <= 0 ? ' out' : ''}`}>
              {Number(form.stock) > 0
                ? `${form.stock} قطعة متاحة`
                : 'غير متوفر في المخزون'}
            </div>
          </div>
        </div>

        <div className="form-section">
          <div className="form-section-heading">
            <span className="form-section-icon">
              <ImageIcon size={17} />
            </span>
            <div>
              <h4>صورة المنتج</h4>
              <p>اختياري. رفع الصور مباشرة سيتوفر في مرحلة لاحقة.</p>
            </div>
          </div>

          <div className="image-field-row">
            <span className="image-preview">
              {imageUrl && !imageError ? (
                <img
                  src={imageUrl}
                  alt="معاينة المنتج"
                  onError={() => setImageError(true)}
                />
              ) : (
                <Pill size={26} />
              )}
            </span>
            <label className="field image-url-field">
              <span className="field-label">رابط الصورة</span>
              <input
                className="input input-ltr"
                type="url"
                dir="ltr"
                value={form.image_url}
                onChange={(event) => update('image_url', event.target.value)}
                placeholder="https://example.com/product.jpg"
                disabled={saving}
              />
              {imageError ? (
                <small className="field-error">
                  تعذّر تحميل الصورة من هذا الرابط. تأكد من أن الرابط مباشر
                  للصورة.
                </small>
              ) : null}
            </label>
            {form.image_url ? (
              <button
                type="button"
                className="btn btn-ghost btn-sm image-clear"
                onClick={() => update('image_url', '')}
                disabled={saving}
              >
                مسح
              </button>
            ) : null}
          </div>
        </div>

        <div className="toggle-grid">
          <Toggle
            checked={form.active}
            onChange={(value) => update('active', value)}
            label="ظاهر في المتجر"
            hint="عند الإيقاف يختفي المنتج من تطبيق العملاء."
          />
          <Toggle
            checked={form.requires_prescription}
            onChange={(value) => update('requires_prescription', value)}
            label="يتطلب وصفة طبية"
            hint="سيظهر تنبيه للعميل بأن هذا المنتج يحتاج وصفة."
          />
        </div>
      </form>
    </Modal>
  );
}
