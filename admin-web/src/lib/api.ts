import { supabase, isPermissionError } from './supabase';
import { addDays, isSameDay, startOfDay } from './format';
import { LOW_STOCK_THRESHOLD, PRESCRIPTION_NOTIFICATIONS } from './constants';
import type {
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
  DashboardOrder,
  LowStockProduct,
  Order,
  OrderStatus,
  Prescription,
  PrescriptionStatus,
  Product,
  ProductInput,
  Profile,
  ReportOrder,
  StoreSettings,
  SupportTicket,
  TicketStatus,
} from './types';
import { EMPTY_ADMIN_COUNTS } from './types';

function fail(error: { message: string } | null, fallback: string): never {
  throw new Error(error?.message || fallback);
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

export async function fetchDashboard(): Promise<DashboardData> {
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
        .gte('created_at', from.toISOString())
        .order('created_at', { ascending: false }),
      supabase
        .from('orders')
        .select(
          'id,status,total,created_at,customer:profiles!orders_user_id_fkey(name,email)',
        )
        .order('created_at', { ascending: false })
        .limit(6),
      supabase
        .from('products')
        .select('id,name,stock,category,active')
        .order('stock', { ascending: true }),
      supabase
        .from('consultations')
        .select('*', { count: 'exact', head: true })
        .eq('status', 'pending'),
      supabase
        .from('support_tickets')
        .select('*', { count: 'exact', head: true })
        .eq('status', 'open'),
      supabase
        .from('orders')
        .select('*', { count: 'exact', head: true })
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

export async function fetchProducts(): Promise<Product[]> {
  const { data, error } = await supabase
    .from('products')
    .select('*')
    .order('id', { ascending: false });

  if (error) fail(error, 'تعذّر تحميل المنتجات.');
  return (data ?? []) as Product[];
}

/**
 * يرفع صورة المنتج إلى Bucket عام ويُرجع رابطها المباشر.
 * الصورة تُحفظ في Storage، وليس كرابط خارجي.
 */
export async function uploadProductImage(file: File): Promise<string> {
  if (!file.type.startsWith('image/')) {
    throw new Error('اختر ملف صورة صالحاً (JPG أو PNG أو WebP).');
  }
  if (file.size > 5 * 1024 * 1024) {
    throw new Error('حجم الصورة أكبر من 5 ميجابايت. اختر صورة أصغر.');
  }

  const rawExtension = file.name.split('.').pop()?.toLowerCase() ?? 'jpg';
  const extension = /^[a-z0-9]+$/.test(rawExtension)
    ? rawExtension
    : 'jpg';
  const path = `products/${Date.now()}-${Math.random()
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
        'تعذّر رفع الصورة. شغّل ملف supabase/phase3.sql في SQL Editor ثم أعد المحاولة.',
      );
    }
    fail(error, 'تعذّر رفع صورة المنتج.');
  }

  const { data } = supabase.storage
    .from('product-images')
    .getPublicUrl(path);
  return data.publicUrl;
}

export async function createProduct(input: ProductInput): Promise<Product> {
  const { data, error } = await supabase
    .from('products')
    .insert({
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
): Promise<Product> {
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
export async function deleteProduct(id: number): Promise<DeleteProductResult> {
  const { count, error } = await supabase
    .from('order_items')
    .select('*', { count: 'exact', head: true })
    .eq('product_id', id);

  if (error) fail(error, 'تعذّر التحقق من ارتباط المنتج بالطلبات.');

  if ((count ?? 0) > 0) {
    const { error: hideError } = await supabase
      .from('products')
      .update({ active: false })
      .eq('id', id);
    if (hideError) fail(hideError, 'تعذّر إخفاء المنتج.');
    return { softDeleted: true };
  }

  const { error: deleteError } = await supabase
    .from('products')
    .delete()
    .eq('id', id);
  if (deleteError) fail(deleteError, 'تعذّر حذف المنتج.');
  return { softDeleted: false };
}

export async function fetchOrders(): Promise<Order[]> {
  const { data, error } = await supabase
    .from('orders')
    .select(
      'id,user_id,status,subtotal,delivery_fee,total,address_id,address_text,payment_method,notes,created_at,updated_at,customer:profiles!orders_user_id_fkey(name,email,phone)',
    )
    .order('created_at', { ascending: false });

  if (error) fail(error, 'تعذّر تحميل الطلبات.');
  return (data ?? []) as unknown as Order[];
}

export async function fetchOrder(id: number): Promise<Order> {
  const { data, error } = await supabase
    .from('orders')
    .select(
      '*,order_items(*),customer:profiles!orders_user_id_fkey(name,email,phone)',
    )
    .eq('id', id)
    .single();

  if (error) fail(error, 'تعذّر تحميل تفاصيل الطلب.');
  return data as unknown as Order;
}

export async function updateOrderStatus(
  id: number,
  status: OrderStatus,
): Promise<void> {
  const { error } = await supabase.rpc('set_order_status', {
    p_order_id: id,
    p_status: status,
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
    throw new Error(message || 'تعذّر تحديث حالة الطلب.');
  }
}

export async function deleteOrder(id: number): Promise<void> {
  const { data, error } = await supabase
    .from('orders')
    .delete()
    .eq('id', id)
    .select('id');

  if (error) {
    if (isPermissionError(error)) {
      throw new Error(
        'حذف الطلبات غير مفعّل بعد. شغّل ملف supabase/admin_web.sql في محرر SQL داخل Supabase ثم أعد المحاولة.',
      );
    }
    throw new Error(error.message || 'تعذّر حذف الطلب.');
  }

  if (!data || data.length === 0) {
    throw new Error(
      'لم يتم حذف الطلب. تأكد أن الطلب ملغي، وأن سياسة الحذف في supabase/admin_web.sql مطبّقة.',
    );
  }
}

/* ============================================================
   Phase 2 — consultations
   ============================================================ */

export async function fetchConsultations(): Promise<Consultation[]> {
  const select =
    'id,user_id,pharmacist_name,topic,notes,scheduled_at,status,created_at,updated_at,pharmacist_id,last_message_at,last_message_preview,last_message_sender,user_unread_count,pharmacist_unread_count,customer:profiles!consultations_user_id_fkey(name,email,phone)';
  const { data, error } = await supabase
    .from('consultations')
    .select(select)
    .order('last_message_at', { ascending: false, nullsFirst: false })
    .order('created_at', { ascending: false });

  if (!error) return (data ?? []) as unknown as Consultation[];

  // توافق مع قاعدة بيانات لم يُشغّل عليها ملف phase5_chat.sql بعد.
  const fallback = await supabase
    .from('consultations')
    .select(
      'id,user_id,pharmacist_name,topic,notes,scheduled_at,status,created_at,customer:profiles!consultations_user_id_fkey(name,email,phone)',
    )
    .order('created_at', { ascending: false });

  if (fallback.error) fail(fallback.error, 'تعذّر تحميل الاستشارات.');
  return (fallback.data ?? []) as unknown as Consultation[];
}

export const CONSULTATION_MESSAGE_PAGE_SIZE = 200;

const CONSULTATION_MESSAGE_COLUMNS =
  'id,consultation_id,sender,body,created_at,kind,media_path,media_mime,media_name,media_size,duration_ms,width,height,read_by_user_at,read_by_pharmacist_at,client_id';

/**
 * أحدث صفحة من الرسائل، مرتّبة تصاعدياً للعرض.
 * `before` هو أقدم created_at في الصفحة السابقة (Cursor) لتحميل الأقدم.
 */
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
): Promise<void> {
  const { data: conversation, error: conversationError } = await supabase
    .from('consultations')
    .select('user_id')
    .eq('id', consultationId)
    .single();

  if (conversationError) {
    fail(conversationError, 'تعذّر تحديد المحادثة.');
  }

  const ownerId = String(conversation?.user_id ?? 'unknown');
  const safeName =
    file.name.replace(/[^A-Za-z0-9._-]/g, '_').trim() || 'attachment';
  const path = `${ownerId}/${consultationId}/${Date.now()}_${safeName}`;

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
): Promise<void> {
  const { error } = await supabase
    .from('consultations')
    .update({ status })
    .eq('id', id);

  if (error) fail(error, 'تعذّر تحديث حالة الاستشارة.');
}

/* ============================================================
   Phase 2 — prescriptions
   ============================================================ */

export async function fetchPrescriptions(): Promise<Prescription[]> {
  const { data, error } = await supabase
    .from('prescriptions')
    .select(
      '*,customer:profiles!prescriptions_user_id_fkey(name,email,phone)',
    )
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
): Promise<PrescriptionStatusResult> {
  const { error } = await supabase
    .from('prescriptions')
    .update({ status })
    .eq('id', prescription.id);

  if (error) fail(error, 'تعذّر تحديث حالة الوصفة.');

  const notification = PRESCRIPTION_NOTIFICATIONS[status];
  try {
    await notifyCustomer(
      prescription.user_id,
      notification.title,
      notification.body,
    );
    return { notified: true };
  } catch (notifyError) {
    return {
      notified: false,
      warning:
        notifyError instanceof Error
          ? notifyError.message
          : 'تم تحديث الحالة لكن تعذّر إرسال الإشعار للعميل.',
    };
  }
}

/* ============================================================
   Phase 2 — support tickets
   ============================================================ */

export async function fetchSupportTickets(): Promise<SupportTicket[]> {
  const { data, error } = await supabase
    .from('support_tickets')
    .select(
      '*,customer:profiles!support_tickets_user_id_fkey(name,email,phone)',
    )
    .order('created_at', { ascending: false });

  if (error) fail(error, 'تعذّر تحميل تذاكر الدعم.');
  return (data ?? []) as unknown as SupportTicket[];
}

export async function updateSupportTicketStatus(
  id: number,
  status: TicketStatus,
): Promise<void> {
  const { error } = await supabase
    .from('support_tickets')
    .update({ status })
    .eq('id', id);

  if (error) fail(error, 'تعذّر تحديث حالة التذكرة.');
}

export async function replyToSupportTicket(
  ticket: SupportTicket,
  reply: string,
): Promise<void> {
  const body = reply.trim();
  if (!body) throw new Error('اكتب نص الرد أولاً.');

  await notifyCustomer(
    ticket.user_id,
    `رد على تذكرتك: ${ticket.subject}`,
    body,
  );

  if (ticket.status === 'open') {
    await updateSupportTicketStatus(ticket.id, 'in_progress');
  }
}

/**
 * Sends an in-app notification to a customer.
 * The Flutter notifications screen reads these rows directly, so a support
 * reply or prescription decision reaches the customer without push services.
 */
export async function notifyCustomer(
  userId: number,
  title: string,
  body: string,
): Promise<void> {
  const { error } = await supabase.from('notifications').insert({
    user_id: userId,
    title,
    body,
  });

  if (error) {
    if (isPermissionError(error)) {
      throw new Error(
        'تعذّر إرسال الإشعار للعميل. شغّل ملف supabase/phase2.sql في محرر SQL داخل Supabase ثم أعد المحاولة.',
      );
    }
    fail(error, 'تعذّر إرسال الإشعار للعميل.');
  }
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

export async function fetchCustomers(): Promise<CustomerSummary[]> {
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
): Promise<CustomerDetails> {
  const [profileRes, ordersRes, addressesRes] = await Promise.all([
    supabase.from('profiles').select('*').eq('id', profileId).single(),
    supabase
      .from('orders')
      .select(
        'id,status,total,created_at,address_text,payment_method,order_items(name,price,quantity)',
      )
      .eq('user_id', profileId)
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
): Promise<ReportOrder[]> {
  const end = new Date(to);
  end.setHours(23, 59, 59, 999);

  return fetchAllPages<ReportOrder>(
    (offset, limit) =>
      supabase
        .from('orders')
        .select(
          'id,user_id,status,subtotal,delivery_fee,total,created_at,customer:profiles!orders_user_id_fkey(name,email),order_items(name,price,quantity)',
        )
        .gte('created_at', from.toISOString())
        .lte('created_at', end.toISOString())
        .order('created_at', { ascending: true })
        .range(offset, limit),
    'تعذّر تحميل تقارير الطلبات.',
  );
}

/* ============================================================
   Phase 2 — store settings
   ============================================================ */

type SettingsRow = {
  key: string;
  value: unknown;
  updated_at: string | null;
};

function numericSetting(
  values: Map<string, unknown>,
  key: string,
  fallback: number,
): number {
  const raw = values.get(key);
  const value = typeof raw === 'number' ? raw : Number(raw);
  return Number.isFinite(value) ? value : fallback;
}

function textSetting(
  values: Map<string, unknown>,
  key: string,
  fallback: string,
): string {
  const raw = values.get(key);
  if (typeof raw === 'string') return raw;
  if (raw === null || raw === undefined) return fallback;
  return String(raw);
}

export async function fetchStoreSettings(): Promise<StoreSettings> {
  const { data, error } = await supabase
    .from('app_settings')
    .select('key,value,updated_at');

  if (error) fail(error, 'تعذّر تحميل إعدادات المتجر.');

  const rows = (data ?? []) as SettingsRow[];
  const values = new Map<string, unknown>();
  let updatedAt: string | null = null;

  for (const row of rows) {
    values.set(row.key, row.value);
    if (row.updated_at && (!updatedAt || row.updated_at > updatedAt)) {
      updatedAt = row.updated_at;
    }
  }

  return {
    delivery_fee: numericSetting(values, 'delivery_fee', 1000),
    free_delivery_threshold: numericSetting(
      values,
      'free_delivery_threshold',
      10000,
    ),
    currency: textSetting(values, 'currency', 'YER'),
    pharmacy_phone: textSetting(values, 'pharmacy_phone', ''),
    pharmacy_address: textSetting(values, 'pharmacy_address', ''),
    support_hours: textSetting(values, 'support_hours', ''),
    updated_at: updatedAt,
  };
}

export async function saveStoreSettings(
  settings: Omit<StoreSettings, 'updated_at'>,
): Promise<void> {
  const now = new Date().toISOString();
  const rows = [
    { key: 'delivery_fee', value: settings.delivery_fee, updated_at: now },
    {
      key: 'free_delivery_threshold',
      value: settings.free_delivery_threshold,
      updated_at: now,
    },
    { key: 'currency', value: settings.currency, updated_at: now },
    {
      key: 'pharmacy_phone',
      value: settings.pharmacy_phone,
      updated_at: now,
    },
    {
      key: 'pharmacy_address',
      value: settings.pharmacy_address,
      updated_at: now,
    },
    {
      key: 'support_hours',
      value: settings.support_hours,
      updated_at: now,
    },
  ];

  const { error } = await supabase
    .from('app_settings')
    .upsert(rows, { onConflict: 'key' });

  if (error) {
    if (isPermissionError(error)) {
      throw new Error(
        'ليس لديك صلاحية حفظ الإعدادات. تأكد أن حسابك مدير وأن سياسات app_settings مطبقة.',
      );
    }
    fail(error, 'تعذّر حفظ إعدادات المتجر.');
  }
}

export function lowStockProducts(products: LowStockProduct[]): LowStockProduct[] {
  return products
    .filter((product) => product.active && product.stock <= LOW_STOCK_THRESHOLD)
    .sort((a, b) => a.stock - b.stock);
}

/* ============================================================
   Phase 6 — admin notifications and live counters.
   ============================================================ */

/**
 * تحميل آخر إشعارات الإدارة. يرمي خطأً إذا لم يُشغّل ترحيل
 * phase6_order_notifications_perf.sql بعد، حتى يستطيع الخطاف
 * التمييز بين "لا إشعارات" و"الجدول غير موجود" والرجوع للعدادات.
 */
export async function fetchAdminNotifications(
  limit = 30,
): Promise<AdminNotification[]> {
  const { data, error } = await supabase
    .from('admin_notifications')
    .select(
      'id,kind,title,body,entity_type,entity_id,is_read,created_at',
    )
    .order('created_at', { ascending: false })
    .limit(limit);

  if (error) {
    throw new Error(error.message || 'تعذّر تحميل إشعارات الإدارة.');
  }
  return (data ?? []) as AdminNotification[];
}

/**
 * عدادات اللوحة في طلب واحد عبر RPC. عند عدم تطبيق الترحيل بعد
 * نرجع لعدّ الجداول مباشرة حتى تبقى اللوحة صالحة للاستخدام.
 */
export async function fetchAdminCounts(): Promise<AdminCounts> {
  const rpc = await supabase.rpc('admin_dashboard_counts');
  if (!rpc.error && rpc.data && typeof rpc.data === 'object') {
    return {
      ...EMPTY_ADMIN_COUNTS,
      ...(rpc.data as Partial<AdminCounts>),
    };
  }

  const [ordersRes, consultsRes, messagesRes, notificationsRes, ticketsRes, prescriptionsRes] =
    await Promise.all([
      supabase
        .from('orders')
        .select('*', { count: 'exact', head: true })
        .eq('status', 'pending'),
      supabase
        .from('consultations')
        .select('*', { count: 'exact', head: true })
        .eq('status', 'pending'),
      supabase
        .from('consultations')
        .select('pharmacist_unread_count')
        .gt('pharmacist_unread_count', 0),
      supabase
        .from('admin_notifications')
        .select('*', { count: 'exact', head: true })
        .eq('is_read', false),
      supabase
        .from('support_tickets')
        .select('*', { count: 'exact', head: true })
        .eq('status', 'open'),
      supabase
        .from('prescriptions')
        .select('*', { count: 'exact', head: true })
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
    unread_notifications: notificationsRes.error
      ? 0
      : notificationsRes.count ?? 0,
    open_tickets: ticketsRes.count ?? 0,
    pending_prescriptions: prescriptionsRes.count ?? 0,
  };
}

/** تعليم إشعار أو مجموعة إشعارات كمقروءة، مع رجوع مباشر عند غياب RPC. */
export async function markAdminNotificationsRead(
  ids?: number[],
): Promise<void> {
  const rpc = await supabase.rpc('mark_admin_notifications_read', {
    p_ids: ids && ids.length > 0 ? ids : null,
    p_kind: null,
  });
  if (!rpc.error) return;

  let query = supabase
    .from('admin_notifications')
    .update({ is_read: true })
    .eq('is_read', false);
  if (ids && ids.length > 0) query = query.in('id', ids);

  const { error } = await query;
  if (error) {
    throw new Error(error.message || 'تعذّر تحديث حالة الإشعارات.');
  }
}

export function markAdminNotificationRead(id: number): Promise<void> {
  return markAdminNotificationsRead([id]);
}

