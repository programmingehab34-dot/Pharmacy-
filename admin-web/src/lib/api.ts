import { supabase, isPermissionError } from './supabase';
import { addDays, isSameDay, startOfDay } from './format';
import { LOW_STOCK_THRESHOLD } from './constants';
import type {
  DashboardData,
  DashboardOrder,
  LowStockProduct,
  Order,
  OrderStatus,
  Product,
  ProductInput,
  Profile,
} from './types';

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

export function lowStockProducts(products: LowStockProduct[]): LowStockProduct[] {
  return products
    .filter((product) => product.active && product.stock <= LOW_STOCK_THRESHOLD)
    .sort((a, b) => a.stock - b.stock);
}
