import { supabase, isPermissionError } from './supabase';
import { requireActivePharmacyId } from './tenant';
import { addDays, isSameDay, startOfDay } from './format';
import { LOW_STOCK_THRESHOLD } from './constants';
import type {
  AccessContext,
  AdminCounts,
  AdminNotification,
  Consultation,
  ConsultationMessage,
  ConsultationMessageKind,
  ConsultationStatus,
  CustomerAddress,
  CustomerDetails,
  CustomerOrder,
  CustomerStats,
  CustomerSummary,
  DashboardData,
  Pharmacy,
  PharmacyMembership,
  PharmacyRole,
  PharmacyStatus,
  DashboardOrder,
  LowStockProduct,
  Order,
  OrderStatus,
  Prescription,
  PrescriptionStatus,
  Product,
  ProductInput,
  PlatformCounts,
  Profile,
  ReportOrder,
  StoreSettings,
  SupportTicket,
  TicketStatus,
} from './types';
import {
  EMPTY_ADMIN_COUNTS,
  EMPTY_PLATFORM_COUNTS,
} from './types';
import type {
  AuditLog,
  CategoryRecord,
  CityRecord,
  DistrictRecord,
  PlatformSetting,
} from './types';

function fail(error: { message: string } | null, fallback: string): never {
  throw new Error(error?.message || fallback);
}

function scopeId(explicit?: number | null): number {
  return explicit ?? requireActivePharmacyId();
}

export async function fetchAccessContext(authId: string): Promise<AccessContext> {
  const profileRes = await supabase
    .from('profiles')
    .select('*')
    .eq('auth_id', authId)
    .maybeSingle();
  if (profileRes.error) fail(profileRes.error, 'تعذّر تحميل بيانات الحساب.');

  const profile = (profileRes.data as Profile | null) ?? null;
  if (!profile) {
    return { profile: null, memberships: [], platformRoles: [], activePharmacyId: null };
  }

  const [membershipsRes, platformRes] = await Promise.all([
    supabase
      .from('pharmacy_members')
      .select(
        'id,pharmacy_id,profile_id,role,permissions,status,pharmacy:pharmacies!pharmacy_members_pharmacy_id_fkey(id,slug,name,status,logo_url,phone,email,address_text,created_at)',
      )
      .eq('profile_id', profile.id)
      .eq('status', 'active'),
    supabase
      .from('platform_admins')
      .select('id,profile_id,role,is_active')
      .eq('profile_id', profile.id)
      .eq('is_active', true),
  ]);

  if (membershipsRes.error) fail(membershipsRes.error, 'تعذّر تحميل صلاحيات الصيدلية.');
  if (platformRes.error) fail(platformRes.error, 'تعذّر تحميل صلاحيات المنصة.');

  return {
    profile,
    memberships: (membershipsRes.data ?? []) as unknown as PharmacyMembership[],
    platformRoles: (platformRes.data ?? []) as AccessContext['platformRoles'],
    activePharmacyId: null,
  };
}

export async function fetchProfile(authId: string): Promise<Profile | null> {
  const { data, error } = await supabase
    .from('profiles')
    .select('*')
    .eq('auth_id', authId)
    .maybeSingle();

  if (error) fail(error, 'تعذّر تحميل بيانات الحساب.');
  return (data as Profile | null) ?? null;
}

export async function fetchDashboard(pharmacyId?: number): Promise<DashboardData> {
  const tenantId = scopeId(pharmacyId);
  const from = startOfDay(addDays(new Date(), -6));
  const today = startOfDay();

  const [
    ordersRes,
    recentRes,
    productsRes,
    consultsRes,
    ticketsRes,
    pendingRes,
  ] = await Promise.all([
      supabase
        .from('orders')
        .select(
          'id,status,total,created_at,customer:profiles!orders_user_id_fkey(name,email)',
        )
        .eq('pharmacy_id', tenantId)
        .gte('created_at', from.toISOString())
        .order('created_at', { ascending: false }),
      supabase
        .from('orders')
        .select(
          'id,status,total,created_at,customer:profiles!orders_user_id_fkey(name,email)',
        )
        .eq('pharmacy_id', tenantId)
        .order('created_at', { ascending: false })
        .limit(6),
      supabase
        .from('products')
        .select('id,name,stock,category,active')
        .eq('pharmacy_id', tenantId)
        .order('stock', { ascending: true }),
      supabase
        .from('consultations')
        .select('*', { count: 'exact', head: true })
        .eq('pharmacy_id', tenantId)
        .eq('status', 'pending'),
      supabase
        .from('support_tickets')
        .select('*', { count: 'exact', head: true })
        .eq('pharmacy_id', tenantId)
        .eq('status', 'open'),
      supabase
        .from('orders')
        .select('*', { count: 'exact', head: true })
        .eq('pharmacy_id', tenantId)
        .eq('status', 'pending'),
    ]);

  if (ordersRes.error) fail(ordersRes.error, 'تعذّر تحميل الطلبات.');
  if (recentRes.error) fail(recentRes.error, 'تعذّر تحميل الطلبات الأخيرة.');
  if (productsRes.error) fail(productsRes.error, 'تعذّر تحميل المنتجات.');
  if (consultsRes.error) fail(consultsRes.error, 'تعذّر تحميل الاستشارات.');
  if (ticketsRes.error) fail(ticketsRes.error, 'تعذّر تحميل تذاكر الدعم.');
  if (pendingRes.error) fail(pendingRes.error, 'تعذّر تحميل الطلبات المعلقة.');

  const orders = (ordersRes.data ?? []) as unknown as DashboardOrder[];
  const recentOrders = (recentRes.data ?? []) as unknown as DashboardOrder[];
  const products = (productsRes.data ?? []) as LowStockProduct[];

  const salesSeries = Array.from({ length: 7 }, (_, index) => {
    const date = startOfDay(addDays(from, index));
    return { date, day: date, total: 0, orders: 0 };
  });

  let todayOrders = 0;
  let todayRevenue = 0;

  for (const order of orders) {
    const createdAt = new Date(order.created_at);
    if (Number.isNaN(createdAt.getTime())) continue;

    if (isSameDay(createdAt, today)) {
      todayOrders += 1;
      if (order.status !== 'cancelled') {
        todayRevenue += Number(order.total) || 0;
      }
    }

    const point = salesSeries.find((item) => isSameDay(item.date, createdAt));
    if (point) {
      point.orders += 1;
      if (order.status !== 'cancelled') {
        point.total += Number(order.total) || 0;
      }
    }
  }

  return {
    orders,
    recentOrders,
    products,
    pendingConsultations: consultsRes.count ?? 0,
    openTickets: ticketsRes.count ?? 0,
    todayOrders,
    todayRevenue,
    pendingOrders: pendingRes.count ?? 0,
    salesSeries: salesSeries.map(({ day, total, orders: count }) => ({
      day: day.toISOString(),
      total,
      orders: count,
    })),
  };
}

export async function fetchProducts(pharmacyId?: number): Promise<Product[]> {
  const tenantId = scopeId(pharmacyId);
  const { data, error } = await supabase
    .from('products')
    .select('*')
    .eq('pharmacy_id', tenantId)
    .order('id', { ascending: false });

  if (error) fail(error, 'تعذّر تحميل المنتجات.');
  return (data ?? []) as Product[];
}

/**
 * يرفع صورة المنتج إلى Bucket عام داخل مسار الصيدلية النشطة فقط.
 * الصورة تُحفظ في Storage، وليس كرابط خارجي.
 */
export async function uploadProductImage(file: File, pharmacyId?: number): Promise<string> {
  if (!file.type.startsWith('image/')) {
    throw new Error('اختر ملف صورة صالحاً (JPG أو PNG أو WebP).');
  }
  if (file.size > 5 * 1024 * 1024) {
    throw new Error('حجم الصورة أكبر من 5 ميجابايت. اختر صورة أصغر.');
  }

  const tenantId = scopeId(pharmacyId);
  const rawExtension = file.name.split('.').pop()?.toLowerCase() ?? 'jpg';
  const extension = /^[a-z0-9]+$/.test(rawExtension)
    ? rawExtension
    : 'jpg';
  const path = `pharmacy/${tenantId}/products/${Date.now()}-${Math.random()
    .toString(36)
    .slice(2, 10)}.${extension}`;

  const { error } = await supabase.storage
    .from('product-images')
    .upload(path, file, {
      cacheControl: '31536000',
      contentType: file.type || 'image/jpeg',
      upsert: false,
    });

  if (error) {
    if (
      isPermissionError(error) ||
      /bucket.*not found|not found.*bucket/i.test(error.message)
    ) {
      throw new Error(
        'تعذّر رفع الصورة. شغّل ملفات ترحيل Pharmeasy في SQL Editor ثم أعد المحاولة.',
      );
    }
    fail(error, 'تعذّر رفع صورة المنتج.');
  }

  const { data } = supabase.storage
    .from('product-images')
    .getPublicUrl(path);
  return data.publicUrl;
}

export async function createProduct(input: ProductInput, pharmacyId?: number): Promise<Product> {
  const tenantId = scopeId(pharmacyId);
  const { data, error } = await supabase
    .from('products')
    .insert({
      pharmacy_id: tenantId,
      name: input.name.trim(),
      description: input.description.trim(),
      price: input.price,
      old_price: 0,
      category: input.category,
      stock: input.stock,
      requires_prescription: input.requires_prescription,
      rating: 0,
      sold: 0,
      image_url: input.image_url?.trim() || null,
      active: input.active,
    })
    .select('*')
    .single();

  if (error) fail(error, 'تعذّر إضافة المنتج.');
  return data as Product;
}

export async function updateProduct(
  id: number,
  patch: Partial<ProductInput>,
  pharmacyId?: number,
): Promise<Product> {
  const tenantId = scopeId(pharmacyId);
  const payload: Record<string, unknown> = { ...patch };
  if (typeof payload.name === 'string') payload.name = payload.name.trim();
  if (typeof payload.description === 'string') {
    payload.description = payload.description.trim();
  }
  if (typeof payload.image_url === 'string') {
    payload.image_url = payload.image_url.trim() || null;
  }

  const { data, error } = await supabase
    .from('products')
    .update(payload)
    .eq('id', id)
    .eq('pharmacy_id', tenantId)
    .select('*')
    .single();

  if (error) fail(error, 'تعذّر تحديث المنتج.');
  return data as Product;
}

export interface DeleteProductResult {
  softDeleted: boolean;
}

/**
 * Deletes a product when it has never appeared in an order.
 * Products referenced by order history are hidden instead, so past orders
 * keep their item names and totals intact.
 */
export async function deleteProduct(id: number, pharmacyId?: number): Promise<DeleteProductResult> {
  const tenantId = scopeId(pharmacyId);
  const { count, error } = await supabase
    .from('order_items')
    .select('*', { count: 'exact', head: true })
    .eq('product_id', id)
    .eq('pharmacy_id', tenantId);

  if (error) fail(error, 'تعذّر التحقق من ارتباط المنتج بالطلبات.');

  if ((count ?? 0) > 0) {
    const { error: hideError } = await supabase
      .from('products')
      .update({ active: false })
      .eq('id', id)
      .eq('pharmacy_id', tenantId);
    if (hideError) fail(hideError, 'تعذّر إخفاء المنتج.');
    return { softDeleted: true };
  }

  const { error: deleteError } = await supabase
    .from('products')
    .delete()
    .eq('id', id)
    .eq('pharmacy_id', tenantId);
  if (deleteError) fail(deleteError, 'تعذّر حذف المنتج.');
  return { softDeleted: false };
}

export async function fetchOrders(pharmacyId?: number): Promise<Order[]> {
  const tenantId = scopeId(pharmacyId);
  const { data, error } = await supabase
    .from('orders')
    .select(
      'id,user_id,pharmacy_id,status,subtotal,delivery_fee,total,address_id,address_text,payment_method,notes,created_at,updated_at,customer:profiles!orders_user_id_fkey(name,email,phone)',
    )
    .eq('pharmacy_id', tenantId)
    .order('created_at', { ascending: false });

  if (error) fail(error, 'تعذّر تحميل الطلبات.');
  return (data ?? []) as unknown as Order[];
}

export async function fetchOrder(id: number, pharmacyId?: number): Promise<Order> {
  const tenantId = scopeId(pharmacyId);
  const { data, error } = await supabase
    .from('orders')
    .select(
      '*,order_items(*),customer:profiles!orders_user_id_fkey(name,email,phone)',
    )
    .eq('id', id)
    .eq('pharmacy_id', tenantId)
    .single();

  if (error) fail(error, 'تعذّر تحميل تفاصيل الطلب.');
  return data as unknown as Order;
}

export async function updateOrderStatus(
  id: number,
  status: OrderStatus,
  reason = '',
): Promise<void> {
  const { error } = await supabase.rpc('set_order_status', {
    p_order_id: id,
    p_status: status,
    p_reason: reason,
  });

  if (error) {
    const message = error.message || '';
    if (message.includes('FORBIDDEN')) {
      throw new Error('ليس لديك صلاحية تغيير حالة هذا الطلب.');
    }
    if (message.includes('ORDER_NOT_FOUND')) {
      throw new Error('الطلب غير موجود.');
    }
    if (message.includes('INVALID_STATUS')) {
      throw new Error('حالة الطلب غير صالحة.');
    }
    if (message.includes('ORDER_ALREADY_CONFIRMED')) {
      throw new Error('لا يمكن إلغاء الطلب بعد تأكيده.');
    }
    if (message.includes('ORDER_ALREADY_CANCELLED')) {
      throw new Error('الطلب ملغي بالفعل.');
    }
    if (message.includes('INVALID_TRANSITION')) {
      throw new Error('تغيير الحالة غير مسموح به من الحالة الحالية.');
    }
    throw new Error(message || 'تعذّر تحديث حالة الطلب.');
  }
}

export async function deleteOrder(id: number, pharmacyId?: number): Promise<void> {
  const tenantId = scopeId(pharmacyId);
  const { data, error } = await supabase
    .from('orders')
    .delete()
    .eq('id', id)
    .eq('pharmacy_id', tenantId)
    .select('id');

  if (error) {
    if (isPermissionError(error)) {
      throw new Error(
        'حذف الطلبات غير مفعّل لهذا الحساب. تأكد أن الطلب ملغي وأن لديك صلاحية orders.cancel.',
      );
    }
    throw new Error(error.message || 'تعذّر حذف الطلب.');
  }

  if (!data || data.length === 0) {
    throw new Error('لم يتم حذف الطلب. تأكد أن الطلب ملغي ويخص الصيدلية النشطة.');
  }
}

/* ============================================================
   Phase 2 — consultations
   ============================================================ */

export async function fetchConsultations(pharmacyId?: number): Promise<Consultation[]> {
  const tenantId = scopeId(pharmacyId);
  const select =
    'id,user_id,pharmacy_id,pharmacist_name,topic,notes,scheduled_at,status,created_at,updated_at,pharmacist_id,last_message_at,last_message_preview,last_message_sender,user_unread_count,pharmacist_unread_count,customer:profiles!consultations_user_id_fkey(name,email,phone)';
  const { data, error } = await supabase
    .from('consultations')
    .select(select)
    .eq('pharmacy_id', tenantId)
    .order('last_message_at', { ascending: false, nullsFirst: false })
    .order('created_at', { ascending: false });

  if (!error) return (data ?? []) as unknown as Consultation[];

  // توافق مع قاعدة بيانات لم يُشغّل عليها ملف phase5_chat.sql بعد.
  const fallback = await supabase
    .from('consultations')
    .select(
      'id,user_id,pharmacist_name,topic,notes,scheduled_at,status,created_at,customer:profiles!consultations_user_id_fkey(name,email,phone)',
    )
    .eq('pharmacy_id', tenantId)
    .order('created_at', { ascending: false });

  if (fallback.error) fail(fallback.error, 'تعذّر تحميل الاستشارات.');
  return (fallback.data ?? []) as unknown as Consultation[];
}

export const CONSULTATION_MESSAGE_PAGE_SIZE = 200;

const CONSULTATION_MESSAGE_COLUMNS =
  'id,consultation_id,sender,body,created_at,kind,media_path,media_mime,media_name,media_size,duration_ms,width,height,read_by_user_at,read_by_pharmacist_at,client_id';

export async function fetchConsultationMessages(
  consultationId: number,
  before?: string,
): Promise<ConsultationMessage[]> {
  let query = supabase
    .from('consultation_messages')
    .select(CONSULTATION_MESSAGE_COLUMNS)
    .eq('consultation_id', consultationId)
    .order('created_at', { ascending: false })
    .limit(CONSULTATION_MESSAGE_PAGE_SIZE);

  if (before) query = query.lt('created_at', before);

  const { data, error } = await query;
  if (error) fail(error, 'تعذّر تحميل رسائل الاستشارة.');
  return ((data ?? []) as ConsultationMessage[]).slice().reverse();
}

export async function sendConsultationMessage(
  consultationId: number,
  body: string,
  options: {
    kind?: ConsultationMessageKind;
    mediaPath?: string | null;
    mediaMime?: string | null;
    mediaName?: string | null;
    mediaSize?: number | null;
    durationMs?: number | null;
    width?: number | null;
    height?: number | null;
  } = {},
): Promise<void> {
  const payload = {
    consultation_id: consultationId,
    sender: 'pharmacist' as const,
    body: body.trim(),
    kind: options.kind ?? 'text',
    media_path: options.mediaPath ?? null,
    media_mime: options.mediaMime ?? null,
    media_name: options.mediaName ?? null,
    media_size: options.mediaSize ?? null,
    duration_ms: options.durationMs ?? null,
    width: options.width ?? null,
    height: options.height ?? null,
    client_id: `${Date.now()}-${Math.random().toString(36).slice(2, 8)}`,
  };

  const { error } = await supabase
    .from('consultation_messages')
    .insert(payload);

  if (!error) return;

  if ((options.kind ?? 'text') === 'text' && !options.mediaPath) {
    const fallback = await supabase.from('consultation_messages').insert({
      consultation_id: consultationId,
      sender: 'pharmacist',
      body: body.trim(),
    });
    if (!fallback.error) return;
  }

  fail(error, 'تعذّر إرسال الرد.');
}

export async function sendConsultationMedia(
  consultationId: number,
  file: File,
  kind: 'image' | 'audio',
  durationMs?: number,
  pharmacyId?: number,
): Promise<void> {
  const tenantId = scopeId(pharmacyId);
  const safeName =
    file.name.replace(/[^A-Za-z0-9._-]/g, '_').trim() || 'attachment';
  const path = `pharmacy/${tenantId}/consultation/${consultationId}/${Date.now()}_${safeName}`;

  const { error: uploadError } = await supabase.storage
    .from('chat-media')
    .upload(path, file, {
      contentType: file.type || undefined,
      upsert: false,
    });

  if (uploadError) {
    fail(uploadError, 'تعذّر رفع المرفق إلى المحادثة.');
  }

  await sendConsultationMessage(
    consultationId,
    kind === 'image' ? 'صورة' : 'رسالة صوتية',
    {
      kind,
      mediaPath: path,
      mediaMime: file.type || (kind === 'image' ? 'image/jpeg' : 'audio/webm'),
      mediaName: file.name,
      mediaSize: file.size,
      durationMs: durationMs ?? null,
    },
  );
}

export async function getChatMediaUrl(path: string): Promise<string> {
  if (!path.trim()) throw new Error('مسار المرفق غير صالح.');
  const { data, error } = await supabase.storage
    .from('chat-media')
    .createSignedUrl(path, 3600);

  if (error || !data?.signedUrl) {
    fail(error, 'تعذّر فتح المرفق.');
  }
  return data.signedUrl;
}

export async function markConsultationRead(
  consultationId: number,
): Promise<void> {
  const { error } = await supabase.rpc('mark_consultation_read', {
    p_consultation_id: consultationId,
    p_as_pharmacist: true,
  });
  // القراءة لا يجب أن تمنع المحادثة قبل تطبيق ترحيل SQL.
  if (error) return;
}

export async function updateConsultationStatus(
  id: number,
  status: ConsultationStatus,
  note = '',
): Promise<void> {
  const { error } = await supabase.rpc('set_consultation_status', {
    p_consultation_id: id,
    p_status: status,
    p_note: note,
  });

  if (error) fail(error, 'تعذّر تحديث حالة الاستشارة.');
}

/* ============================================================
   Phase 2 — prescriptions
   ============================================================ */

export async function fetchPrescriptions(pharmacyId?: number): Promise<Prescription[]> {
  const tenantId = scopeId(pharmacyId);
  const { data, error } = await supabase
    .from('prescriptions')
    .select(
      '*,customer:profiles!prescriptions_user_id_fkey(name,email,phone)',
    )
    .eq('pharmacy_id', tenantId)
    .order('created_at', { ascending: false });

  if (error) fail(error, 'تعذّر تحميل الوصفات الطبية.');
  return (data ?? []) as unknown as Prescription[];
}

export async function createPrescriptionImageUrl(
  path: string,
): Promise<string> {
  const { data, error } = await supabase.storage
    .from('prescriptions')
    .createSignedUrl(path, 60 * 60);

  if (error) fail(error, 'تعذّر تحميل صورة الوصفة.');
  return data.signedUrl;
}

export interface PrescriptionStatusResult {
  notified: boolean;
  warning?: string;
}

export async function updatePrescriptionStatus(
  prescription: Prescription,
  status: PrescriptionStatus,
  note = '',
): Promise<PrescriptionStatusResult> {
  const { error } = await supabase.rpc('review_prescription', {
    p_prescription_id: prescription.id,
    p_status: status,
    p_note: note,
  });

  if (error) fail(error, 'تعذّر تحديث حالة الوصفة.');
  // RPC sends the tenant-scoped customer notification in the same transaction.
  return { notified: true };
}

/* ============================================================
   Phase 2 — support tickets
   ============================================================ */

export async function fetchSupportTickets(pharmacyId?: number): Promise<SupportTicket[]> {
  const tenantId = scopeId(pharmacyId);
  const { data, error } = await supabase
    .from('support_tickets')
    .select(
      '*,customer:profiles!support_tickets_user_id_fkey(name,email,phone)',
    )
    .eq('pharmacy_id', tenantId)
    .order('created_at', { ascending: false });

  if (error) fail(error, 'تعذّر تحميل تذاكر الدعم.');
  return (data ?? []) as unknown as SupportTicket[];
}

export async function updateSupportTicketStatus(
  id: number,
  status: TicketStatus,
  note = '',
): Promise<void> {
  const { error } = await supabase.rpc('set_support_ticket_status', {
    p_ticket_id: id,
    p_status: status,
    p_note: note,
  });

  if (error) fail(error, 'تعذّر تحديث حالة التذكرة.');
}

export async function replyToSupportTicket(
  ticket: SupportTicket,
  reply: string,
): Promise<void> {
  const body = reply.trim();
  if (!body) throw new Error('اكتب نص الرد أولاً.');

  const { error } = await supabase.rpc('reply_to_support_ticket', {
    p_ticket_id: ticket.id,
    p_body: body,
  });

  if (error) fail(error, 'تعذّر إرسال الرد على التذكرة.');
}

/* ============================================================
   Phase 2 — customers
   ============================================================ */

interface PagedResult {
  data: unknown;
  error: { message: string } | null;
}

async function fetchAllPages<T>(
  load: (from: number, to: number) => PromiseLike<PagedResult>,
  fallback: string,
): Promise<T[]> {
  const pageSize = 1000;
  const rows: T[] = [];

  for (let from = 0; from < 20_000; from += pageSize) {
    const { data, error } = await load(from, from + pageSize - 1);
    if (error) fail(error, fallback);
    const batch = (data ?? []) as T[];
    rows.push(...batch);
    if (batch.length < pageSize) break;
  }

  return rows;
}

interface RawCustomerOrder {
  user_id: number;
  status: OrderStatus;
  total: number;
  created_at: string;
}

function statsFromOrders(orders: RawCustomerOrder[]): CustomerStats {
  let deliveredCount = 0;
  let cancelledCount = 0;
  let totalSpent = 0;

  for (const order of orders) {
    if (order.status === 'delivered') deliveredCount += 1;
    if (order.status === 'cancelled') {
      cancelledCount += 1;
    } else {
      totalSpent += Number(order.total) || 0;
    }
  }

  return {
    orderCount: orders.length,
    deliveredCount,
    cancelledCount,
    totalSpent,
    lastOrderAt: orders[0]?.created_at ?? null,
  };
}

export async function fetchCustomers(pharmacyId?: number): Promise<CustomerSummary[]> {
  const tenantId = scopeId(pharmacyId);
  const [profiles, orders] = await Promise.all([
    fetchAllPages<Profile>(
      (from, to) =>
        supabase
          .from('profiles')
          .select('*')
          .eq('role', 'customer')
          .order('created_at', { ascending: false })
          .range(from, to),
      'تعذّر تحميل العملاء.',
    ),
    fetchAllPages<RawCustomerOrder>(
      (from, to) =>
        supabase
          .from('orders')
          .select('user_id,status,total,created_at')
          .eq('pharmacy_id', tenantId)
          .order('created_at', { ascending: false })
          .range(from, to),
      'تعذّر تحميل طلبات العملاء.',
    ),
  ]);

  const byUser = new Map<number, RawCustomerOrder[]>();
  for (const order of orders) {
    const list = byUser.get(order.user_id) ?? [];
    list.push(order);
    byUser.set(order.user_id, list);
  }

  return profiles.map((profile) => ({
    ...profile,
    ...statsFromOrders(byUser.get(profile.id) ?? []),
  }));
}

export async function fetchCustomerDetails(
  profileId: number,
  pharmacyId?: number,
): Promise<CustomerDetails> {
  const tenantId = scopeId(pharmacyId);
  const [profileRes, ordersRes, addressesRes] = await Promise.all([
    supabase.from('profiles').select('*').eq('id', profileId).single(),
    supabase
      .from('orders')
      .select(
        'id,status,total,created_at,address_text,payment_method,order_items(name,price,quantity)',
      )
      .eq('user_id', profileId)
      .eq('pharmacy_id', tenantId)
      .order('created_at', { ascending: false })
      .limit(50),
    supabase
      .from('addresses')
      .select('*')
      .eq('user_id', profileId)
      .order('is_default', { ascending: false })
      .order('created_at', { ascending: false }),
  ]);

  if (profileRes.error) fail(profileRes.error, 'تعذّر تحميل بيانات العميل.');
  if (ordersRes.error) fail(ordersRes.error, 'تعذّر تحميل طلبات العميل.');
  if (addressesRes.error) fail(addressesRes.error, 'تعذّر تحميل عناوين العميل.');

  const orders = (ordersRes.data ?? []) as unknown as CustomerOrder[];
  const stats = statsFromOrders(
    orders.map((order) => ({
      user_id: profileId,
      status: order.status,
      total: order.total,
      created_at: order.created_at,
    })),
  );

  return {
    profile: profileRes.data as Profile,
    orders,
    addresses: (addressesRes.data ?? []) as CustomerAddress[],
    stats,
  };
}

/* ============================================================
   Phase 2 — reports
   ============================================================ */

export async function fetchReportOrders(
  from: Date,
  to: Date,
  pharmacyId?: number,
): Promise<ReportOrder[]> {
  const tenantId = scopeId(pharmacyId);
  const end = new Date(to);
  end.setHours(23, 59, 59, 999);

  return fetchAllPages<ReportOrder>(
    (offset, limit) =>
      supabase
        .from('orders')
        .select(
          'id,user_id,status,subtotal,delivery_fee,total,created_at,customer:profiles!orders_user_id_fkey(name,email),order_items(name,price,quantity)',
        )
        .eq('pharmacy_id', tenantId)
        .gte('created_at', from.toISOString())
        .lte('created_at', end.toISOString())
        .order('created_at', { ascending: true })
        .range(offset, limit),
    'تعذّر تحميل تقارير الطلبات.',
  );
}

/* ============================================================
   Phase 2 — store settings (per pharmacy)
   ============================================================ */

export async function fetchStoreSettings(pharmacyId?: number): Promise<StoreSettings> {
  const tenantId = scopeId(pharmacyId);
  const [settingsRes, pharmacyRes] = await Promise.all([
    supabase
      .from('pharmacy_settings')
      .select('*')
      .eq('pharmacy_id', tenantId)
      .maybeSingle(),
    supabase
      .from('pharmacies')
      .select('phone,address_text,email,updated_at')
      .eq('id', tenantId)
      .maybeSingle(),
  ]);

  if (settingsRes.error) fail(settingsRes.error, 'تعذّر تحميل إعدادات الصيدلية.');
  if (pharmacyRes.error) fail(pharmacyRes.error, 'تعذّر تحميل بيانات الصيدلية.');

  const settings = settingsRes.data;
  const pharmacy = pharmacyRes.data;
  const stamp =
    settings?.updated_at && pharmacy?.updated_at && settings.updated_at > pharmacy.updated_at
      ? settings.updated_at
      : (settings?.updated_at ?? pharmacy?.updated_at ?? null);

  return {
    delivery_fee: Number(settings?.delivery_fee ?? 1000),
    free_delivery_threshold: Number(settings?.free_delivery_threshold ?? 10000),
    min_order_total: Number(settings?.min_order_total ?? 0),
    currency: settings?.currency ?? 'YER',
    pharmacy_phone: pharmacy?.phone ?? settings?.support_phone ?? '',
    pharmacy_address: pharmacy?.address_text ?? '',
    support_hours: settings?.support_hours ?? '',
    accepting_orders: settings?.accepting_orders ?? true,
    auto_confirm_orders: settings?.auto_confirm_orders ?? false,
    updated_at: stamp,
  };
}

export interface StoreSettingsInput {
  delivery_fee: number;
  free_delivery_threshold: number;
  pharmacy_phone: string;
  pharmacy_address: string;
  support_hours: string;
  min_order_total?: number;
  currency?: string;
  accepting_orders?: boolean;
  auto_confirm_orders?: boolean;
}

export async function saveStoreSettings(
  settings: StoreSettingsInput,
  pharmacyId?: number,
): Promise<void> {
  const tenantId = scopeId(pharmacyId);
  const { error } = await supabase.rpc('update_pharmacy_settings', {
    p_pharmacy_id: tenantId,
    p_patch: {
      delivery_fee: Number(settings.delivery_fee) || 0,
      free_delivery_threshold: Number(settings.free_delivery_threshold) || 0,
      min_order_total: Number(settings.min_order_total) || 0,
      accepting_orders: Boolean(settings.accepting_orders),
      support_phone: settings.pharmacy_phone || null,
      support_hours: settings.support_hours || null,
    },
  });

  if (error) {
    if (isPermissionError(error) || error.message.includes('FORBIDDEN')) {
      throw new Error('ليس لديك صلاحية حفظ إعدادات هذه الصيدلية.');
    }
    fail(error, 'تعذّر حفظ إعدادات الصيدلية.');
  }
}

export function lowStockProducts(products: LowStockProduct[]): LowStockProduct[] {
  return products
    .filter((product) => product.active && product.stock <= LOW_STOCK_THRESHOLD)
    .sort((a, b) => a.stock - b.stock);
}

/* ============================================================
   Phase 6 — notifications and live counters, tenant scoped.
   ============================================================ */

/**
 *_fetchAdminNotifications reads only the selected scope. Pharmacy users
 * cannot see platform notifications, and platform users cannot read a
 * tenant's private notification stream.
 */
export async function fetchAdminNotifications(
  limit = 30,
  scope: 'pharmacy' | 'platform' = 'pharmacy',
): Promise<AdminNotification[]> {
  let query = supabase
    .from('admin_notifications')
    .select('id,kind,title,body,entity_type,entity_id,is_read,created_at,pharmacy_id,scope')
    .eq('scope', scope)
    .order('created_at', { ascending: false })
    .limit(limit);

  if (scope === 'pharmacy') {
    query = query.eq('pharmacy_id', requireActivePharmacyId());
  } else {
    query = query.is('pharmacy_id', null);
  }

  const { data, error } = await query;
  if (error) throw new Error(error.message || 'تعذّر تحميل الإشعارات.');
  return (data ?? []) as AdminNotification[];
}

/** Tenant-scoped dashboard counters in one authorized RPC call. */
export async function fetchAdminCounts(pharmacyId?: number): Promise<AdminCounts> {
  const tenantId = scopeId(pharmacyId);
  const rpc = await supabase.rpc('pharmacy_dashboard_counts', {
    p_pharmacy_id: tenantId,
  });

  if (!rpc.error && rpc.data && typeof rpc.data === 'object') {
    const data = rpc.data as Record<string, unknown>;
    return {
      ...EMPTY_ADMIN_COUNTS,
      pending_orders: Number(data.pending_orders ?? 0),
      pending_consultations: Number(data.pending_consultations ?? 0),
      unread_messages: Number(data.unread_messages ?? 0),
      unread_notifications: Number(data.unread_notifications ?? 0),
      open_tickets: Number(data.open_tickets ?? 0),
      pending_prescriptions: Number(data.pending_prescriptions ?? 0),
    };
  }

  const [ordersRes, consultsRes, messagesRes, notificationsRes, ticketsRes, prescriptionsRes] =
    await Promise.all([
      supabase
        .from('orders')
        .select('*', { count: 'exact', head: true })
        .eq('pharmacy_id', tenantId)
        .eq('status', 'pending'),
      supabase
        .from('consultations')
        .select('*', { count: 'exact', head: true })
        .eq('pharmacy_id', tenantId)
        .eq('status', 'pending'),
      supabase
        .from('consultations')
        .select('pharmacist_unread_count')
        .eq('pharmacy_id', tenantId)
        .gt('pharmacist_unread_count', 0),
      supabase
        .from('admin_notifications')
        .select('*', { count: 'exact', head: true })
        .eq('pharmacy_id', tenantId)
        .eq('scope', 'pharmacy')
        .eq('is_read', false),
      supabase
        .from('support_tickets')
        .select('*', { count: 'exact', head: true })
        .eq('pharmacy_id', tenantId)
        .eq('status', 'open'),
      supabase
        .from('prescriptions')
        .select('*', { count: 'exact', head: true })
        .eq('pharmacy_id', tenantId)
        .eq('status', 'pending'),
    ]);

  const unreadMessages = (messagesRes.data ?? []).reduce(
    (sum, row) =>
      sum + Number((row as { pharmacist_unread_count?: number }).pharmacist_unread_count ?? 0),
    0,
  );

  return {
    pending_orders: ordersRes.count ?? 0,
    pending_consultations: consultsRes.count ?? 0,
    unread_messages: unreadMessages,
    unread_notifications: notificationsRes.error ? 0 : notificationsRes.count ?? 0,
    open_tickets: ticketsRes.count ?? 0,
    pending_prescriptions: prescriptionsRes.count ?? 0,
  };
}

/** Platform-wide counters, available only to platform administrators. */
export async function fetchPlatformCounts(): Promise<PlatformCounts> {
  const { data, error } = await supabase.rpc('platform_dashboard_counts');
  if (error) {
    if (isPermissionError(error) || error.message.includes('FORBIDDEN')) {
      throw new Error('هذا الحساب غير مصرّح له بعرض لوحة المنصة.');
    }
    throw new Error(error.message || 'تعذّر تحميل إحصاءات المنصة.');
  }
  return { ...EMPTY_PLATFORM_COUNTS, ...(data as Partial<PlatformCounts>) };
}

export async function markAdminNotificationsRead(
  ids?: number[],
  scope: 'pharmacy' | 'platform' = 'pharmacy',
): Promise<void> {
  const { error } = await supabase.rpc('mark_admin_notifications_read', {
    p_ids: ids && ids.length > 0 ? ids : null,
    p_kind: null,
  });
  if (!error) return;

  let query = supabase
    .from('admin_notifications')
    .update({ is_read: true })
    .eq('is_read', false)
    .eq('scope', scope);
  if (ids && ids.length > 0) query = query.in('id', ids);
  if (scope === 'pharmacy') {
    query = query.eq('pharmacy_id', requireActivePharmacyId());
  } else {
    query = query.is('pharmacy_id', null);
  }

  const fallbackError = (await query).error;
  if (fallbackError) {
    throw new Error(fallbackError.message || 'تعذّر تحديث حالة الإشعارات.');
  }
}

export function markAdminNotificationRead(
  id: number,
  scope: 'pharmacy' | 'platform' = 'pharmacy',
): Promise<void> {
  return markAdminNotificationsRead([id], scope);
}

/* ============================================================
   Platform administration — all operations are authorized by
   server-side RLS / SECURITY DEFINER RPCs.
   ============================================================ */

export interface PharmacyInput {
  slug: string;
  name: string;
  owner_profile_id: number;
  email?: string | null;
  phone?: string | null;
  address_text?: string;
  city_id?: number | null;
  district_id?: number | null;
}

export interface CategoryInput {
  id?: number;
  slug: string;
  name_ar: string;
  name_en?: string;
  description?: string;
  icon?: string | null;
  sort_order?: number;
  is_active?: boolean;
  parent_id?: number | null;
}

export interface CityInput {
  id?: number;
  name_ar: string;
  name_en?: string;
  is_active?: boolean;
}

export interface DistrictInput {
  id?: number;
  city_id: number;
  name_ar: string;
  name_en?: string;
  is_active?: boolean;
}

export async function fetchPlatformPharmacies(): Promise<Pharmacy[]> {
  const { data, error } = await supabase
    .from('pharmacies')
    .select('*')
    .order('created_at', { ascending: false });
  if (error) fail(error, 'تعذّر تحميل الصيدليات.');
  return (data ?? []) as Pharmacy[];
}

export async function fetchPlatformPharmacy(id: number): Promise<Pharmacy> {
  const { data, error } = await supabase
    .from('pharmacies')
    .select('*')
    .eq('id', id)
    .single();
  if (error) fail(error, 'تعذّر تحميل بيانات الصيدلية.');
  return data as Pharmacy;
}

export async function fetchPlatformProfiles(): Promise<Profile[]> {
  return fetchAllPages<Profile>(
    (from, to) =>
      supabase
        .from('profiles')
        .select('*')
        .order('created_at', { ascending: false })
        .range(from, to),
    'تعذّر تحميل المستخدمين.',
  );
}

export async function fetchPlatformAuditLogs(limit = 50): Promise<AuditLog[]> {
  const { data, error } = await supabase
    .from('audit_logs')
    .select('*')
    .order('created_at', { ascending: false })
    .limit(limit);
  if (error) fail(error, 'تعذّر تحميل سجل التدقيق.');
  return (data ?? []) as AuditLog[];
}

export async function fetchPlatformCategories(): Promise<CategoryRecord[]> {
  const { data, error } = await supabase
    .from('categories')
    .select('*')
    .order('sort_order', { ascending: true })
    .order('name_ar', { ascending: true });
  if (error) fail(error, 'تعذّر تحميل التصنيفات.');
  return (data ?? []) as CategoryRecord[];
}

export async function savePlatformCategory(input: CategoryInput): Promise<CategoryRecord> {
  const payload = {
    ...(input.id ? { id: input.id } : {}),
    slug: input.slug.trim(),
    name_ar: input.name_ar.trim(),
    name_en: input.name_en?.trim() ?? '',
    description: input.description?.trim() ?? '',
    icon: input.icon ?? null,
    sort_order: Number(input.sort_order ?? 0),
    is_active: input.is_active ?? true,
    parent_id: input.parent_id ?? null,
  };
  const { data, error } = await supabase
    .from('categories')
    .upsert(payload, { onConflict: 'id' })
    .select('*')
    .single();
  if (error) fail(error, 'تعذّر حفظ التصنيف.');
  return data as CategoryRecord;
}

export async function fetchPlatformCities(): Promise<CityRecord[]> {
  const { data, error } = await supabase
    .from('cities')
    .select('*')
    .order('name_ar', { ascending: true });
  if (error) fail(error, 'تعذّر تحميل المدن.');
  return (data ?? []) as CityRecord[];
}

export async function savePlatformCity(input: CityInput): Promise<CityRecord> {
  const payload = {
    ...(input.id ? { id: input.id } : {}),
    name_ar: input.name_ar.trim(),
    name_en: input.name_en?.trim() ?? '',
    is_active: input.is_active ?? true,
  };
  const { data, error } = await supabase
    .from('cities')
    .upsert(payload, { onConflict: 'id' })
    .select('*')
    .single();
  if (error) fail(error, 'تعذّر حفظ المدينة.');
  return data as CityRecord;
}

export async function fetchPlatformDistricts(cityId?: number): Promise<DistrictRecord[]> {
  let query = supabase
    .from('districts')
    .select('*')
    .order('name_ar', { ascending: true });
  if (cityId) query = query.eq('city_id', cityId);
  const { data, error } = await query;
  if (error) fail(error, 'تعذّر تحميل المديريات.');
  return (data ?? []) as DistrictRecord[];
}

export async function savePlatformDistrict(input: DistrictInput): Promise<DistrictRecord> {
  const payload = {
    ...(input.id ? { id: input.id } : {}),
    city_id: input.city_id,
    name_ar: input.name_ar.trim(),
    name_en: input.name_en?.trim() ?? '',
    is_active: input.is_active ?? true,
  };
  const { data, error } = await supabase
    .from('districts')
    .upsert(payload, { onConflict: 'id' })
    .select('*')
    .single();
  if (error) fail(error, 'تعذّر حفظ المديرية.');
  return data as DistrictRecord;
}

export async function fetchPlatformSettings(): Promise<PlatformSetting[]> {
  const { data, error } = await supabase
    .from('platform_settings')
    .select('*')
    .order('key', { ascending: true });
  if (error) fail(error, 'تعذّر تحميل إعدادات المنصة.');
  return (data ?? []) as PlatformSetting[];
}

export async function savePlatformSetting(key: string, value: unknown): Promise<void> {
  const { error } = await supabase.from('platform_settings').upsert({
    key: key.trim(),
    value: value as never,
  });
  if (error) fail(error, 'تعذّر حفظ إعداد المنصة.');
}

function platformRpcError(error: { message: string }, fallback: string): never {
  if (error.message.includes('FORBIDDEN')) {
    throw new Error('هذا الحساب غير مصرّح له بتنفيذ هذا الإجراء.');
  }
  if (error.message.includes('INVALID_SLUG')) {
    throw new Error('المعرّف اللاتيني للصيدلية غير صالح.');
  }
  if (error.message.includes('INVALID_NAME')) {
    throw new Error('اسم الصيدلية مطلوب.');
  }
  if (error.message.includes('INVALID_OWNER')) {
    throw new Error('حساب المالك غير موجود أو غير نشط.');
  }
  if (error.message.includes('DUPLICATE_SLUG')) {
    throw new Error('معرّف الصيدلية مستخدم بالفعل.');
  }
  if (error.message.includes('INVALID_TRANSITION')) {
    throw new Error('تغيير حالة الصيدلية غير مسموح من حالتها الحالية.');
  }
  throw new Error(error.message || fallback);
}

export async function createPharmacy(input: PharmacyInput): Promise<number> {
  const { data, error } = await supabase.rpc('create_pharmacy', {
    p_slug: input.slug,
    p_name: input.name,
    p_owner_profile_id: input.owner_profile_id,
    p_email: input.email ?? null,
    p_phone: input.phone ?? null,
    p_address_text: input.address_text ?? '',
    p_city_id: input.city_id ?? null,
    p_district_id: input.district_id ?? null,
  });
  if (error) platformRpcError(error, 'تعذّر إنشاء الصيدلية.');
  return Number(data);
}

export async function submitPharmacyForReview(pharmacyId: number): Promise<void> {
  const { error } = await supabase.rpc('submit_pharmacy_for_review', {
    p_pharmacy_id: pharmacyId,
  });
  if (error) platformRpcError(error, 'تعذّر إرسال الصيدلية للمراجعة.');
}

export async function reviewPharmacy(
  pharmacyId: number,
  decision: 'approved' | 'rejected',
  notes = '',
): Promise<void> {
  const { error } = await supabase.rpc('review_pharmacy', {
    p_pharmacy_id: pharmacyId,
    p_decision: decision,
    p_notes: notes,
  });
  if (error) platformRpcError(error, 'تعذّر مراجعة الصيدلية.');
}

export async function suspendPharmacy(pharmacyId: number, reason = ''): Promise<void> {
  const { error } = await supabase.rpc('suspend_pharmacy', {
    p_pharmacy_id: pharmacyId,
    p_reason: reason,
  });
  if (error) platformRpcError(error, 'تعذّر إيقاف الصيدلية.');
}

export async function reactivatePharmacy(pharmacyId: number, notes = ''): Promise<void> {
  const { error } = await supabase.rpc('reactivate_pharmacy', {
    p_pharmacy_id: pharmacyId,
    p_notes: notes,
  });
  if (error) platformRpcError(error, 'تعذّر إعادة تفعيل الصيدلية.');
}

export async function archivePharmacy(pharmacyId: number, reason = ''): Promise<void> {
  const { error } = await supabase.rpc('archive_pharmacy', {
    p_pharmacy_id: pharmacyId,
    p_reason: reason,
  });
  if (error) platformRpcError(error, 'تعذّر أرشفة الصيدلية.');
}

export async function transferPharmacyOwnership(
  pharmacyId: number,
  newOwnerProfileId: number,
): Promise<void> {
  const { error } = await supabase.rpc('transfer_pharmacy_ownership', {
    p_pharmacy_id: pharmacyId,
    p_new_owner_profile_id: newOwnerProfileId,
  });
  if (error) platformRpcError(error, 'تعذّر تغيير مالك الصيدلية.');
}

export async function updatePharmacyMember(
  pharmacyId: number,
  profileId: number,
  patch: { role?: string; permissions?: Record<string, boolean>; status?: string },
): Promise<void> {
  const { error } = await supabase.rpc('update_pharmacy_member', {
    p_pharmacy_id: pharmacyId,
    p_profile_id: profileId,
    p_role: patch.role ?? null,
    p_permissions: patch.permissions ? (patch.permissions as never) : null,
    p_status: patch.status ?? null,
  });
  if (error) platformRpcError(error, 'تعذّر تحديث عضو الصيدلية.');
}

/** Tenant-safe inventory adjustment through the audited backend RPC. */
export async function adjustProductStock(
  pharmacyId: number,
  productId: number,
  delta: number,
  reason: string,
  note = '',
): Promise<number> {
  const { data, error } = await supabase.rpc('adjust_inventory', {
    p_pharmacy_id: pharmacyId,
    p_product_id: productId,
    p_delta: delta,
    p_reason: reason,
    p_note: note,
  });
  if (error) {
    if (isPermissionError(error) || error.message.includes('FORBIDDEN')) {
      throw new Error('ليس لديك صلاحية تعديل المخزون.');
    }
    if (error.message.includes('INSUFFICIENT_STOCK')) {
      throw new Error('الكمية المتاحة غير كافية.');
    }
    throw new Error(error.message || 'تعذّر تعديل المخزون.');
  }
  return Number(data ?? 0);
}
