import type { OrderStatus, PaymentMethod } from './types';

export const CATEGORIES = [
  'مسكنات',
  'فيتامينات',
  'العناية بالبشرة',
  'الأم والطفل',
  'السكري',
  'القلب والضغط',
  'الجهاز التنفسي',
  'مضادات حيوية',
  'الهضم والمعدة',
  'الحساسية',
] as const;

export const ORDER_STATUSES: OrderStatus[] = [
  'pending',
  'confirmed',
  'preparing',
  'shipped',
  'delivered',
  'cancelled',
];

export const STATUS_META: Record<
  OrderStatus,
  { label: string; tone: 'warning' | 'primary' | 'coral' | 'success' | 'danger' }
> = {
  pending: { label: 'بانتظار التأكيد', tone: 'warning' },
  confirmed: { label: 'تم التأكيد', tone: 'primary' },
  preparing: { label: 'قيد التجهيز', tone: 'primary' },
  shipped: { label: 'في الطريق', tone: 'coral' },
  delivered: { label: 'تم التسليم', tone: 'success' },
  cancelled: { label: 'ملغي', tone: 'danger' },
};

export const PAYMENT_LABELS: Record<PaymentMethod, string> = {
  cash: 'الدفع عند الاستلام',
  card: 'بطاقة',
  wallet: 'محفظة إلكترونية',
};

export const PRODUCT_STATUS_LABELS = {
  all: 'كل المنتجات',
  active: 'ظاهر في المتجر',
  inactive: 'مخفي',
} as const;

export const LOW_STOCK_THRESHOLD = 5;

export const PAGE_SIZE = 10;
