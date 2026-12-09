import type {
  ConsultationStatus,
  OrderStatus,
  PaymentMethod,
  PrescriptionStatus,
  TicketStatus,
} from './types';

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

/* ============================================================
   Phase 2 status metadata
   ============================================================ */

export type PillTone =
  | 'warning'
  | 'primary'
  | 'coral'
  | 'success'
  | 'danger'
  | 'neutral';

export const CONSULTATION_STATUSES: ConsultationStatus[] = [
  'pending',
  'accepted',
  'completed',
  'cancelled',
];

export const CONSULTATION_STATUS_META: Record<
  ConsultationStatus,
  { label: string; tone: PillTone }
> = {
  pending: { label: 'بانتظار القبول', tone: 'warning' },
  accepted: { label: 'مقبولة', tone: 'primary' },
  completed: { label: 'مكتملة', tone: 'success' },
  cancelled: { label: 'ملغاة', tone: 'danger' },
};

export const PRESCRIPTION_STATUSES: PrescriptionStatus[] = [
  'pending',
  'reviewing',
  'approved',
  'rejected',
  'ready',
];

export const PRESCRIPTION_STATUS_META: Record<
  PrescriptionStatus,
  { label: string; tone: PillTone }
> = {
  pending: { label: 'بانتظار المراجعة', tone: 'warning' },
  reviewing: { label: 'قيد المراجعة', tone: 'primary' },
  approved: { label: 'معتمدة', tone: 'success' },
  rejected: { label: 'مرفوضة', tone: 'danger' },
  ready: { label: 'جاهزة للتسليم', tone: 'coral' },
};

export const PRESCRIPTION_NOTIFICATIONS: Record<
  PrescriptionStatus,
  { title: string; body: string }
> = {
  pending: {
    title: 'وصفتك الطبية قيد الانتظار',
    body: 'تم استلام وصفتك الطبية وسيتم مراجعتها من قبل الصيدلي قريباً.',
  },
  reviewing: {
    title: 'جارٍ مراجعة وصفتك الطبية',
    body: 'الصيدلي يراجع وصفتك الطبية الآن، وسنبلغك بالنتيجة فور اكتمال المراجعة.',
  },
  approved: {
    title: 'تمت الموافقة على وصفتك الطبية',
    body: 'تمت الموافقة على وصفتك الطبية. يمكنك الآن طلب الأدوية الموصوفة من المتجر.',
  },
  rejected: {
    title: 'تم رفض وصفتك الطبية',
    body: 'تعذّر اعتماد الوصفة الطبية المرفقة. يرجى التواصل مع الصيدلية أو رفع وصفة واضحة جديدة.',
  },
  ready: {
    title: 'وصفتك الطبية جاهزة',
    body: 'وصفتك الطبية جاهزة للاستلام من صيدلية العلا. نرجو إحضار إثبات الهوية عند الاستلام.',
  },
};

export const TICKET_STATUSES: TicketStatus[] = [
  'open',
  'in_progress',
  'closed',
];

export const TICKET_STATUS_META: Record<
  TicketStatus,
  { label: string; tone: PillTone }
> = {
  open: { label: 'مفتوحة', tone: 'warning' },
  in_progress: { label: 'قيد المعالجة', tone: 'primary' },
  closed: { label: 'مغلقة', tone: 'success' },
};

export const PRODUCT_STATUS_LABELS = {
  all: 'كل المنتجات',
  active: 'ظاهر في المتجر',
  inactive: 'مخفي',
} as const;

export const LOW_STOCK_THRESHOLD = 5;

export const PAGE_SIZE = 10;
