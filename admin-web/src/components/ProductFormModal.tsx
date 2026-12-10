import { useEffect, useRef, useState, type FormEvent } from 'react';
import {
  Image as ImageIcon,
  Loader2,
  Pill,
  Trash2,
  UploadCloud,
} from 'lucide-react';
import { Modal } from './Modal';
import { useToast } from './Toast';
import { uploadProductImage } from '../lib/api';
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
  const toast = useToast();
  const fileInputRef = useRef<HTMLInputElement>(null);
  const [form, setForm] = useState<FormState>(EMPTY_FORM);
  const [validationError, setValidationError] = useState<string | null>(null);
  const [imageError, setImageError] = useState(false);
  const [uploadingImage, setUploadingImage] = useState(false);
  const [uploadError, setUploadError] = useState<string | null>(null);

  useEffect(() => {
    if (!open) return;
    setForm(product ? fromProduct(product) : EMPTY_FORM);
    setValidationError(null);
    setImageError(false);
    setUploadingImage(false);
    setUploadError(null);
  }, [open, product]);

  useEffect(() => {
    setImageError(false);
  }, [form.image_url]);

  const update = <K extends keyof FormState>(key: K, value: FormState[K]) => {
    setForm((current) => ({ ...current, [key]: value }));
  };

  const handleImageFile = async (file: File | undefined) => {
    if (!file) return;
    setUploadError(null);
    setUploadingImage(true);
    try {
      const url = await uploadProductImage(file);
      update('image_url', url);
      toast.success('تم رفع صورة المنتج.');
    } catch (error) {
      setUploadError(
        error instanceof Error ? error.message : 'تعذّر رفع صورة المنتج.',
      );
    } finally {
      setUploadingImage(false);
      if (fileInputRef.current) fileInputRef.current.value = '';
    }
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

    if (uploadingImage) {
      setValidationError('انتظر اكتمال رفع الصورة ثم احفظ المنتج.');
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
      image_url: form.image_url.trim() || null,
    });
  };

  const error = validationError || submitError;
  const imageUrl = form.image_url.trim() || null;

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
              <p>
                ارفع صورة من جهازك مباشرة. تُحفظ في Supabase Storage وتظهر
                للعميل داخل التطبيق.
              </p>
            </div>
          </div>

          <input
            ref={fileInputRef}
            id="product-image-input"
            className="image-file-input"
            type="file"
            accept="image/jpeg,image/png,image/webp,image/heic,image/heif"
            onChange={(event) =>
              void handleImageFile(event.target.files?.[0])
            }
            disabled={saving || uploadingImage}
          />

          <label
            className={`image-uploader${imageUrl ? ' has-image' : ''}${
              uploadingImage ? ' uploading' : ''
            }`}
            htmlFor="product-image-input"
            onDragOver={(event) => event.preventDefault()}
            onDrop={(event) => {
              event.preventDefault();
              if (saving || uploadingImage) return;
              void handleImageFile(event.dataTransfer.files?.[0]);
            }}
          >
            {uploadingImage ? (
              <span className="image-uploader-state">
                <Loader2 size={30} className="spin" />
                <strong>جارٍ رفع الصورة…</strong>
                <small>لا تغلق النافذة حتى يكتمل الرفع</small>
              </span>
            ) : imageUrl && !imageError ? (
              <>
                <img
                  src={imageUrl}
                  alt="معاينة المنتج"
                  onError={() => setImageError(true)}
                />
                <span className="image-uploader-overlay">
                  <UploadCloud size={22} />
                  <span>اضغط لاستبدال الصورة</span>
                </span>
              </>
            ) : (
              <span className="image-uploader-state">
                <span className="image-uploader-icon">
                  <UploadCloud size={27} />
                </span>
                <strong>اسحب الصورة هنا أو اضغط للاختيار</strong>
                <small>JPG أو PNG أو WebP — حتى 5 ميجابايت</small>
              </span>
            )}
          </label>

          {imageError ? (
            <small className="field-error">
              تعذّر عرض الصورة المحفوظة. ارفع صورة جديدة.
            </small>
          ) : null}

          {uploadError ? (
            <div className="alert alert-danger" role="alert">
              {uploadError}
            </div>
          ) : null}

          {imageUrl ? (
            <div className="image-uploader-actions">
              <button
                type="button"
                className="btn btn-ghost btn-sm"
                onClick={() => fileInputRef.current?.click()}
                disabled={saving || uploadingImage}
              >
                <UploadCloud size={15} />
                استبدال الصورة
              </button>
              <button
                type="button"
                className="btn btn-ghost btn-sm danger-text"
                onClick={() => {
                  update('image_url', '');
                  setImageError(false);
                  setUploadError(null);
                }}
                disabled={saving || uploadingImage}
              >
                <Trash2 size={15} />
                إزالة الصورة
              </button>
            </div>
          ) : null}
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
