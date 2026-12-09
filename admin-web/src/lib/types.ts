export type Role = 'customer' | 'admin';

export interface Profile {
  id: number;
  auth_id: string;
  name: string;
  email: string;
  phone: string;
  role: Role;
  created_at: string;
}

export interface Product {
  id: number;
  name: string;
  description: string;
  price: number;
  old_price: number;
  category: string;
  stock: number;
  requires_prescription: boolean;
  rating: number;
  sold: number;
  image_url: string | null;
  active: boolean;
  created_at: string;
  updated_at: string;
}

export interface ProductInput {
  name: string;
  description: string;
  price: number;
  category: string;
  stock: number;
  requires_prescription: boolean;
  active: boolean;
  image_url: string | null;
}

export type OrderStatus =
  | 'pending'
  | 'confirmed'
  | 'preparing'
  | 'shipped'
  | 'delivered'
  | 'cancelled';

export type PaymentMethod = 'cash' | 'card' | 'wallet';

export interface OrderItem {
  id: number;
  order_id: number;
  product_id: number;
  name: string;
  price: number;
  quantity: number;
}

export interface Customer {
  name: string;
  email: string;
  phone: string;
}

export interface Order {
  id: number;
  user_id: number;
  status: OrderStatus;
  subtotal: number;
  delivery_fee: number;
  total: number;
  address_id: number | null;
  address_text: string;
  payment_method: PaymentMethod;
  notes: string;
  created_at: string;
  updated_at: string;
  customer: Customer | null;
  order_items?: OrderItem[];
}

export interface DashboardOrder {
  id: number;
  status: OrderStatus;
  total: number;
  created_at: string;
  customer: Pick<Customer, 'name' | 'email'> | null;
}

export interface LowStockProduct {
  id: number;
  name: string;
  stock: number;
  category: string;
  active: boolean;
}

export interface DashboardData {
  orders: DashboardOrder[];
  recentOrders: DashboardOrder[];
  products: LowStockProduct[];
  pendingConsultations: number;
  openTickets: number;
  todayOrders: number;
  todayRevenue: number;
  pendingOrders: number;
  salesSeries: Array<{ day: string; total: number; orders: number }>;
}
