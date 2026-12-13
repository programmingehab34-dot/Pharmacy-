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

/* ============================================================
   Phase 2 — consultations, prescriptions, support, customers,
   reports and store settings.
   ============================================================ */

export type ConsultationStatus =
  | 'pending'
  | 'accepted'
  | 'completed'
  | 'cancelled';

export type ConsultationMessageKind =
  | 'text'
  | 'image'
  | 'audio'
  | 'file'
  | 'system';

export interface Consultation {
  id: number;
  user_id: number;
  pharmacist_name: string;
  topic: string;
  notes: string;
  scheduled_at: string | null;
  status: ConsultationStatus;
  created_at: string;
  customer: Customer | null;
  pharmacist_id?: number | null;
  last_message_at?: string | null;
  last_message_preview?: string;
  last_message_sender?: 'user' | 'pharmacist' | null;
  user_unread_count?: number;
  pharmacist_unread_count?: number;
  updated_at?: string;
}

export interface ConsultationMessage {
  id: number;
  consultation_id: number;
  sender: 'user' | 'pharmacist';
  body: string;
  created_at: string;
  kind?: ConsultationMessageKind;
  media_path?: string | null;
  media_mime?: string | null;
  media_name?: string | null;
  media_size?: number | null;
  duration_ms?: number | null;
  width?: number | null;
  height?: number | null;
  read_by_user_at?: string | null;
  read_by_pharmacist_at?: string | null;
  client_id?: string | null;
}

export type PrescriptionStatus =
  | 'pending'
  | 'reviewing'
  | 'approved'
  | 'rejected'
  | 'ready';

export interface Prescription {
  id: number;
  user_id: number;
  notes: string;
  image_url: string | null;
  image_path: string | null;
  status: PrescriptionStatus;
  created_at: string;
  customer: Customer | null;
}

export type TicketStatus = 'open' | 'in_progress' | 'closed';

export interface SupportTicket {
  id: number;
  user_id: number;
  subject: string;
  message: string;
  status: TicketStatus;
  created_at: string;
  customer: Customer | null;
}

export interface CustomerStats {
  orderCount: number;
  deliveredCount: number;
  cancelledCount: number;
  totalSpent: number;
  lastOrderAt: string | null;
}

export interface CustomerSummary extends Profile, CustomerStats {}

export interface CustomerAddress {
  id: number;
  user_id: number;
  label: string;
  city: string;
  district: string;
  street: string;
  building: string;
  phone: string;
  is_default: boolean;
  created_at: string;
}

export interface CustomerOrder {
  id: number;
  status: OrderStatus;
  total: number;
  created_at: string;
  address_text: string;
  payment_method: PaymentMethod;
  order_items: Array<Pick<OrderItem, 'name' | 'price' | 'quantity'>>;
}

export interface CustomerDetails {
  profile: Profile;
  orders: CustomerOrder[];
  addresses: CustomerAddress[];
  stats: CustomerStats;
}

export interface ReportOrderItem {
  name: string;
  price: number;
  quantity: number;
}

export interface ReportOrder {
  id: number;
  user_id: number;
  status: OrderStatus;
  subtotal: number;
  delivery_fee: number;
  total: number;
  created_at: string;
  customer: Pick<Customer, 'name' | 'email'> | null;
  order_items: ReportOrderItem[];
}

export interface StoreSettings {
  delivery_fee: number;
  free_delivery_threshold: number;
  currency: string;
  pharmacy_phone: string;
  pharmacy_address: string;
  support_hours: string;
  updated_at: string | null;
}

/* ============================================================
   Phase 6 — admin notifications and live dashboard counters.
   ============================================================ */

export type AdminNotificationKind =
  | 'order'
  | 'consultation'
  | 'message'
  | 'audio'
  | 'notification'
  | 'intervention';

export type AdminEntityType =
  | 'order'
  | 'consultation'
  | 'support'
  | 'prescription'
  | null;

export interface AdminNotification {
  id: number;
  kind: AdminNotificationKind;
  title: string;
  body: string;
  entity_type: AdminEntityType;
  entity_id: number | null;
  is_read: boolean;
  created_at: string;
}

export interface AdminCounts {
  pending_orders: number;
  pending_consultations: number;
  unread_messages: number;
  unread_notifications: number;
  open_tickets: number;
  pending_prescriptions: number;
}

export const EMPTY_ADMIN_COUNTS: AdminCounts = {
  pending_orders: 0,
  pending_consultations: 0,
  unread_messages: 0,
  unread_notifications: 0,
  open_tickets: 0,
  pending_prescriptions: 0,
};

