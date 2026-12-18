import { useAuth } from '../auth/AuthProvider';
import { useEffect, useMemo, useState } from 'react';
import { useSearchParams } from 'react-router-dom';
import { useMutation, useQuery, useQueryClient } from '@tanstack/react-query';
import {
  AlertTriangle,
  FileText,
  FilterX,
  Loader2,
  Minus,
  Package,
  Pencil,
  Pill,
  Plus,
  RefreshCw,
  Search,
  SlidersHorizontal,
  Trash2,
  X,
} from 'lucide-react';
import { useToast } from '../components/Toast';
import { ProductFormModal } from '../components/ProductFormModal';
import { ConfirmDialog } from '../components/ConfirmDialog';
import { EmptyState } from '../components/EmptyState';
import { Pagination } from '../components/Pagination';
import {
  createProduct,
  deleteProduct,
  fetchProducts,
  updateProduct,
} from '../lib/api';
import {
  CATEGORIES,
  LOW_STOCK_THRESHOLD,
  PAGE_SIZE,
} from '../lib/constants';
import { formatNumber, formatPrice, truncate } from '../lib/format';
import type { Product, ProductInput } from '../lib/types';

type StatusFilter = 'all' | 'active' | 'inactive';
type StockFilter = 'all' | 'low' | 'out';

interface SaveVars {
  id: number | null;
  data: ProductInput;
}

interface StockVars {
  id: number;
  stock: number;
}

interface ToggleVars {
  id: number;
  active: boolean;
}

function ProductThumb({ product }: { product: Product }) {
  const [broken, setBroken] = useState(false);

  useEffect(() => {
    setBroken(false);
  }, [product.image_url]);

  if (product.image_url && !broken) {
    return (
      <span className="product-thumb">
        <img
          src={product.image_url}
          alt={product.name}
          loading="lazy"
          onError={() => setBroken(true)}
        />
      </span>
    );
  }

  return (
    <span className="product-thumb placeholder" aria-hidden="true">
      <Pill size={20} />
    </span>
  );
}

function ActiveSwitch({
  checked,
  busy,
  onToggle,
}: {
  checked: boolean;
  busy: boolean;
  onToggle: () => void;
}) {
  return (
    <button
      type="button"
      role="switch"
      aria-checked={checked}
      aria-label={checked ? 'إخفاء المنتج من المتجر' : 'إظهار المنتج في المتجر'}
      className={`switch${checked ? ' on' : ''}`}
      onClick={onToggle}
      disabled={busy}
    >
      <span />
    </button>
  );
}

function StockStepper({
  product,
  busy,
  onDecrease,
  onIncrease,
}: {
  product: Product;
  busy: boolean;
  onDecrease: () => void;
  onIncrease: () => void;
}) {
  return (
    <div
      className={`stock-stepper${
        product.stock === 0 ? ' out' : product.stock <= LOW_STOCK_THRESHOLD ? ' low' : ''
      }`}
      title="تعديل سريع للمخزون"
    >
      <button
        type="button"
        onClick={onDecrease}
        disabled={busy || product.stock <= 0}
        aria-label={`تقليل مخزون ${product.name}`}
      >
        <Minus size={14} />
      </button>
      <span>
        {busy ? (
          <Loader2 size={14} className="spin" />
        ) : (
          formatNumber(product.stock)
        )}
      </span>
      <button
        type="button"
        onClick={onIncrease}
        disabled={busy}
        aria-label={`زيادة مخزون ${product.name}`}
      >
        <Plus size={14} />
      </button>
    </div>
  );
}

function ProductsSkeleton() {
  return (
    <div className="products-page" aria-busy="true">
      <div className="summary-grid">
        {[0, 1, 2, 3].map((item) => (
          <div key={item} className="skeleton summary-skeleton" />
        ))}
      </div>
      <div className="skeleton toolbar-skeleton" />
      <div className="skeleton products-table-skeleton" />
    </div>
  );
}

export function ProductsPage() {
  const { activePharmacyId } = useAuth();
  const toast = useToast();
  const queryClient = useQueryClient();
  const [searchParams, setSearchParams] = useSearchParams();

  const [search, setSearch] = useState('');
  const [category, setCategory] = useState('all');
  const [status, setStatus] = useState<StatusFilter>('all');
  const [stockFilter, setStockFilter] = useState<StockFilter>(() =>
    searchParams.get('stock') === 'low' ? 'low' : 'all',
  );
  const [page, setPage] = useState(1);

  const [formOpen, setFormOpen] = useState(false);
  const [editing, setEditing] = useState<Product | null>(null);
  const [saveError, setSaveError] = useState<string | null>(null);
  const [deleteTarget, setDeleteTarget] = useState<Product | null>(null);

  const productsQuery = useQuery({
    queryKey: ['products', activePharmacyId],
    queryFn: () => fetchProducts(),
  });

  const products = productsQuery.data ?? [];

  const saveMutation = useMutation({
    mutationFn: ({ id, data }: SaveVars) =>
      id ? updateProduct(id, data) : createProduct(data),
    onSuccess: (_product, variables) => {
      toast.success(
        variables.id ? 'تم تحديث بيانات المنتج.' : 'تمت إضافة المنتج بنجاح.',
      );
      setFormOpen(false);
      setEditing(null);
      setSaveError(null);
      void queryClient.invalidateQueries({ queryKey: ['products'] });
      void queryClient.invalidateQueries({ queryKey: ['dashboard'] });
    },
    onError: (error) => {
      setSaveError(
        error instanceof Error ? error.message : 'تعذّر حفظ المنتج.',
      );
    },
  });

  const stockMutation = useMutation({
    mutationFn: ({ id, stock }: StockVars) => updateProduct(id, { stock }),
    onSuccess: () => {
      void queryClient.invalidateQueries({ queryKey: ['products'] });
      void queryClient.invalidateQueries({ queryKey: ['dashboard'] });
    },
    onError: (error) => {
      toast.error(
        error instanceof Error ? error.message : 'تعذّر تحديث المخزون.',
      );
    },
  });

  const toggleMutation = useMutation({
    mutationFn: ({ id, active }: ToggleVars) => updateProduct(id, { active }),
    onSuccess: (product) => {
      toast.success(
        product.active
          ? 'تم إظهار المنتج في المتجر.'
          : 'تم إخفاء المنتج من المتجر.',
      );
      void queryClient.invalidateQueries({ queryKey: ['products'] });
      void queryClient.invalidateQueries({ queryKey: ['dashboard'] });
    },
    onError: (error) => {
      toast.error(
        error instanceof Error ? error.message : 'تعذّر تحديث حالة المنتج.',
      );
    },
  });

  const deleteMutation = useMutation({
    mutationFn: (id: number) => deleteProduct(id),
    onSuccess: (result) => {
      toast.success(
        result.softDeleted
          ? 'المنتج مرتبط بطلبات سابقة، لذلك تم إخفاؤه بدلاً من حذفه.'
          : 'تم حذف المنتج نهائياً.',
      );
      setDeleteTarget(null);
      void queryClient.invalidateQueries({ queryKey: ['products'] });
      void queryClient.invalidateQueries({ queryKey: ['dashboard'] });
    },
    onError: (error) => {
      toast.error(
        error instanceof Error ? error.message : 'تعذّر حذف المنتج.',
      );
    },
  });

  // Deep links from the dashboard: ?new=1 opens the create form,
  // ?edit=ID opens that product, then the parameter is removed.
  useEffect(() => {
    if (!productsQuery.data) return;
    const editId = searchParams.get('edit');
    const isNew = searchParams.get('new');
    if (!editId && !isNew) return;

    if (editId) {
      const found = productsQuery.data.find(
        (product) => product.id === Number(editId),
      );
      if (found) {
        setEditing(found);
        setFormOpen(true);
        setSaveError(null);
      }
    } else {
      setEditing(null);
      setFormOpen(true);
      setSaveError(null);
    }

    const next = new URLSearchParams(searchParams);
    next.delete('edit');
    next.delete('new');
    setSearchParams(next, { replace: true });
  }, [productsQuery.data, searchParams, setSearchParams]);

  useEffect(() => {
    setPage(1);
  }, [search, category, status, stockFilter]);

  const categoryOptions = useMemo(() => {
    const all = new Set<string>([...CATEGORIES]);
    for (const product of products) all.add(product.category);
    return Array.from(all);
  }, [products]);

  const filtered = useMemo(() => {
    const query = search.trim().toLowerCase();
    return products.filter((product) => {
      const matchesSearch =
        !query ||
        product.name.toLowerCase().includes(query) ||
        product.description.toLowerCase().includes(query) ||
        product.category.toLowerCase().includes(query) ||
        String(product.id) === query;
      const matchesCategory =
        category === 'all' || product.category === category;
      const matchesStatus =
        status === 'all' ||
        (status === 'active' ? product.active : !product.active);
      const matchesStock =
        stockFilter === 'all' ||
        (stockFilter === 'low'
          ? product.stock <= LOW_STOCK_THRESHOLD
          : product.stock === 0);
      return matchesSearch && matchesCategory && matchesStatus && matchesStock;
    });
  }, [products, search, category, status, stockFilter]);

  const pageCount = Math.max(1, Math.ceil(filtered.length / PAGE_SIZE));
  const safePage = Math.min(page, pageCount);
  const pageItems = filtered.slice(
    (safePage - 1) * PAGE_SIZE,
    safePage * PAGE_SIZE,
  );

  const activeCount = products.filter((product) => product.active).length;
  const lowCount = products.filter(
    (product) => product.stock <= LOW_STOCK_THRESHOLD,
  ).length;
  const outCount = products.filter((product) => product.stock === 0).length;

  const stockBusyId = stockMutation.isPending
    ? stockMutation.variables?.id
    : undefined;
  const toggleBusyId = toggleMutation.isPending
    ? toggleMutation.variables?.id
    : undefined;

  const openCreate = () => {
    setEditing(null);
    setSaveError(null);
    setFormOpen(true);
  };

  const openEdit = (product: Product) => {
    setEditing(product);
    setSaveError(null);
    setFormOpen(true);
  };

  const resetFilters = () => {
    setSearch('');
    setCategory('all');
    setStatus('all');
    setStockFilter('all');
  };

  if (productsQuery.isLoading) return <ProductsSkeleton />;

  if (productsQuery.isError) {
    return (
      <div className="card error-card">
        <span className="error-card-icon">
          <AlertTriangle size={26} />
        </span>
        <h2>تعذّر تحميل المنتجات</h2>
        <p>
          {productsQuery.error instanceof Error
            ? productsQuery.error.message
            : 'حدث خطأ غير متوقع.'}
        </p>
        <button
          type="button"
          className="btn btn-primary"
          onClick={() => void productsQuery.refetch()}
        >
          <RefreshCw size={17} />
          إعادة المحاولة
        </button>
      </div>
    );
  }

  const hasFilters =
    search.trim() !== '' ||
    category !== 'all' ||
    status !== 'all' ||
    stockFilter !== 'all';

  return (
    <div className="products-page">
      <section className="summary-grid" aria-label="ملخص المنتجات">
        <div className="summary-tile tone-primary">
          <span className="summary-icon">
            <Package size={20} />
          </span>
          <span>
            <strong>{formatNumber(products.length)}</strong>
            <small>إجمالي المنتجات</small>
          </span>
        </div>
        <div className="summary-tile tone-success">
          <span className="summary-icon">
            <Pill size={20} />
          </span>
          <span>
            <strong>{formatNumber(activeCount)}</strong>
            <small>ظاهرة في المتجر</small>
          </span>
        </div>
        <div className="summary-tile tone-warning">
          <span className="summary-icon">
            <AlertTriangle size={20} />
          </span>
          <span>
            <strong>{formatNumber(lowCount)}</strong>
            <small>مخزون منخفض</small>
          </span>
        </div>
        <div className="summary-tile tone-coral">
          <span className="summary-icon">
            <SlidersHorizontal size={20} />
          </span>
          <span>
            <strong>{formatNumber(outCount)}</strong>
            <small>نفد من المخزون</small>
          </span>
        </div>
      </section>

      <section className="card toolbar-card">
        <div className="toolbar-top">
          <div className="search-box">
            <Search size={18} />
            <input
              type="search"
              value={search}
              onChange={(event) => setSearch(event.target.value)}
              placeholder="ابحث بالاسم أو الوصف أو رقم المنتج…"
              aria-label="بحث عن منتج"
            />
            {search ? (
              <button
                type="button"
                className="search-clear"
                onClick={() => setSearch('')}
                aria-label="مسح البحث"
              >
                <X size={15} />
              </button>
            ) : null}
          </div>

          <select
            className="input select toolbar-select"
            value={category}
            onChange={(event) => setCategory(event.target.value)}
            aria-label="تصفية حسب القسم"
          >
            <option value="all">كل الأقسام</option>
            {categoryOptions.map((item) => (
              <option key={item} value={item}>
                {item}
              </option>
            ))}
          </select>

          <button
            type="button"
            className="icon-button"
            onClick={() => void productsQuery.refetch()}
            disabled={productsQuery.isFetching}
            title="تحديث القائمة"
            aria-label="تحديث القائمة"
          >
            <RefreshCw
              size={18}
              className={productsQuery.isFetching ? 'spin' : undefined}
            />
          </button>

          <button type="button" className="btn btn-primary" onClick={openCreate}>
            <Plus size={18} />
            إضافة منتج
          </button>
        </div>

        <div className="toolbar-bottom">
          <div className="filter-group">
            <span className="filter-label">الحالة</span>
            {(
              [
                ['all', 'الكل'],
                ['active', 'ظاهر'],
                ['inactive', 'مخفي'],
              ] as Array<[StatusFilter, string]>
            ).map(([value, label]) => (
              <button
                key={value}
                type="button"
                className={`chip${status === value ? ' active' : ''}`}
                onClick={() => setStatus(value)}
              >
                {label}
              </button>
            ))}
          </div>

          <div className="filter-group">
            <span className="filter-label">المخزون</span>
            {(
              [
                ['all', 'الكل'],
                ['low', 'منخفض'],
                ['out', 'نفد'],
              ] as Array<[StockFilter, string]>
            ).map(([value, label]) => (
              <button
                key={value}
                type="button"
                className={`chip${stockFilter === value ? ' active' : ''}`}
                onClick={() => setStockFilter(value)}
              >
                {label}
              </button>
            ))}
          </div>

          <span className="toolbar-result">
            {formatNumber(filtered.length)} نتيجة
          </span>
        </div>
      </section>

      <section className="card products-table-card">
        {filtered.length === 0 ? (
          <EmptyState
            icon={hasFilters ? FilterX : Package}
            title={hasFilters ? 'لا توجد نتائج مطابقة' : 'لا توجد منتجات بعد'}
            text={
              hasFilters
                ? 'جرّب تغيير البحث أو الفلاتر للعثور على المنتج.'
                : 'ابدأ بإضافة أول منتج إلى كتالوج صيدليتك.'
            }
            action={
              hasFilters ? (
                <button
                  type="button"
                  className="btn btn-ghost btn-sm"
                  onClick={resetFilters}
                >
                  مسح الفلاتر
                </button>
              ) : (
                <button
                  type="button"
                  className="btn btn-primary btn-sm"
                  onClick={openCreate}
                >
                  <Plus size={16} />
                  إضافة منتج
                </button>
              )
            }
          />
        ) : (
          <>
            <div className="table-scroll desktop-table">
              <table className="data-table products-table">
                <thead>
                  <tr>
                    <th>المنتج</th>
                    <th>القسم</th>
                    <th>السعر</th>
                    <th>المخزون</th>
                    <th>الوصفة</th>
                    <th>الحالة</th>
                    <th aria-label="إجراءات" />
                  </tr>
                </thead>
                <tbody>
                  {pageItems.map((product) => {
                    const stockBusy = stockBusyId === product.id;
                    const toggleBusy = toggleBusyId === product.id;
                    return (
                      <tr key={product.id}>
                        <td>
                          <div className="product-cell">
                            <ProductThumb product={product} />
                            <div className="product-info">
                              <strong>{product.name}</strong>
                              <small>{truncate(product.description, 78)}</small>
                              <span className="product-id">#{product.id}</span>
                            </div>
                          </div>
                        </td>
                        <td>
                          <span className="category-chip">{product.category}</span>
                        </td>
                        <td className="money-cell">
                          {formatPrice(product.price)}
                        </td>
                        <td>
                          <StockStepper
                            product={product}
                            busy={stockBusy}
                            onDecrease={() =>
                              stockMutation.mutate({
                                id: product.id,
                                stock: Math.max(0, product.stock - 1),
                              })
                            }
                            onIncrease={() =>
                              stockMutation.mutate({
                                id: product.id,
                                stock: product.stock + 1,
                              })
                            }
                          />
                        </td>
                        <td>
                          {product.requires_prescription ? (
                            <span className="pill-badge">
                              <FileText size={13} />
                              بوصفة
                            </span>
                          ) : (
                            <span className="muted-cell">بدون</span>
                          )}
                        </td>
                        <td>
                          <ActiveSwitch
                            checked={product.active}
                            busy={toggleBusy}
                            onToggle={() =>
                              toggleMutation.mutate({
                                id: product.id,
                                active: !product.active,
                              })
                            }
                          />
                        </td>
                        <td>
                          <div className="row-actions">
                            <button
                              type="button"
                              className="icon-button"
                              onClick={() => openEdit(product)}
                              title="تعديل المنتج"
                              aria-label={`تعديل ${product.name}`}
                            >
                              <Pencil size={16} />
                            </button>
                            <button
                              type="button"
                              className="icon-button danger"
                              onClick={() => setDeleteTarget(product)}
                              title="حذف المنتج"
                              aria-label={`حذف ${product.name}`}
                            >
                              <Trash2 size={16} />
                            </button>
                          </div>
                        </td>
                      </tr>
                    );
                  })}
                </tbody>
              </table>
            </div>

            <div className="product-mobile-list">
              {pageItems.map((product) => {
                const stockBusy = stockBusyId === product.id;
                const toggleBusy = toggleBusyId === product.id;
                return (
                  <article className="product-mobile-card" key={product.id}>
                    <div className="product-mobile-head">
                      <ProductThumb product={product} />
                      <div className="product-info">
                        <strong>{product.name}</strong>
                        <small>
                          {product.category} · #{product.id}
                        </small>
                      </div>
                      <ActiveSwitch
                        checked={product.active}
                        busy={toggleBusy}
                        onToggle={() =>
                          toggleMutation.mutate({
                            id: product.id,
                            active: !product.active,
                          })
                        }
                      />
                    </div>

                    <div className="product-mobile-meta">
                      <div>
                        <span>السعر</span>
                        <strong>{formatPrice(product.price)}</strong>
                      </div>
                      <div>
                        <span>المخزون</span>
                        <StockStepper
                          product={product}
                          busy={stockBusy}
                          onDecrease={() =>
                            stockMutation.mutate({
                              id: product.id,
                              stock: Math.max(0, product.stock - 1),
                            })
                          }
                          onIncrease={() =>
                            stockMutation.mutate({
                              id: product.id,
                              stock: product.stock + 1,
                            })
                          }
                        />
                      </div>
                      <div>
                        <span>الوصفة</span>
                        <strong>
                          {product.requires_prescription ? 'بوصفة' : 'بدون'}
                        </strong>
                      </div>
                    </div>

                    <div className="product-mobile-actions">
                      <button
                        type="button"
                        className="btn btn-ghost btn-sm"
                        onClick={() => openEdit(product)}
                      >
                        <Pencil size={15} />
                        تعديل
                      </button>
                      <button
                        type="button"
                        className="btn btn-danger-ghost btn-sm"
                        onClick={() => setDeleteTarget(product)}
                      >
                        <Trash2 size={15} />
                        حذف
                      </button>
                    </div>
                  </article>
                );
              })}
            </div>
          </>
        )}

        <Pagination
          page={safePage}
          pageCount={pageCount}
          total={filtered.length}
          pageSize={PAGE_SIZE}
          onPageChange={setPage}
        />
      </section>

      <ProductFormModal
        open={formOpen}
        product={editing}
        saving={saveMutation.isPending}
        submitError={saveError}
        onClose={() => {
          setFormOpen(false);
          setEditing(null);
          setSaveError(null);
        }}
        onSubmit={(input) =>
          saveMutation.mutate({ id: editing?.id ?? null, data: input })
        }
      />

      <ConfirmDialog
        open={deleteTarget !== null}
        title="حذف المنتج"
        message="هل أنت متأكد من حذف هذا المنتج؟"
        details={
          deleteTarget ? (
            <div className="confirm-product">
              <strong>{deleteTarget.name}</strong>
              <span>
                {deleteTarget.category} · #{deleteTarget.id}
              </span>
              <p className="confirm-hint">
                إذا كان المنتج مرتبطاً بطلبات سابقة فسيتم إخفاؤه بدلاً من
                حذفه، للحفاظ على سجل الطلبات.
              </p>
            </div>
          ) : null
        }
        confirmLabel="حذف المنتج"
        loading={deleteMutation.isPending}
        onConfirm={() => {
          if (deleteTarget) deleteMutation.mutate(deleteTarget.id);
        }}
        onClose={() => setDeleteTarget(null)}
      />
    </div>
  );
}
