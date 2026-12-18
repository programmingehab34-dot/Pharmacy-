export type Role = 'customer' | 'admin';

export type AccountStatus = 'active' | 'suspended' | 'banned';
export type PlatformRole = 'super_admin' | 'platform_admin' | 'support';
export type PharmacyStatus =
  | 'draft'
  | 'pending_review'
  | 'approved'
  | 'rejected'
  | 'suspended'
  | 'archived';
export type MembershipStatus = 'invited' | 'active' | 'suspended' | 'removed';
export type PharmacyRole = 'owner' | 'manager' | 'pharmacist' | 'staff';

export interface Profile {
  id: number;
  auth_id: string;
  name: string;
  email: string;
  phone: string;
  role: Role;
  account_status?: AccountStatus;
  username?: string | null;
  preferred_language?: 'ar' | 'en';
  created_at: string;
}

export interface Pharmacy {
  id: number;
  slug: string;
  name: string;
  description?: string | null;
  status: PharmacyStatus;
  logo_url?: string | null;
  cover_url?: string | null;
  phone?: string | null;
  email?: string | null;
  address_text?: string | null;
  owner_profile_id?: number | null;
  created_at: string;
  updated_at?: string;
}

export interface PharmacyMembership {
  id: number;
  pharmacy_id: number;
  profile_id: number;
  role: PharmacyRole;
  permissions: Record<string, boolean>;
  status: MembershipStatus;
  pharmacy: Pharmacy | null;
}

export interface PlatformAdminRecord {
  id: number;
  profile_id: number;
  role: PlatformRole;
  is_active: boolean;
}

export interface AccessContext {
  profile: Profile | null;
  memberships: PharmacyMembership[];
  platformRoles: PlatformAdminRecord[];
  activePharmacyId: number | null;
}

export interface PlatformCounts {
  pharmacies_total: number;
  pharmacies_approved: number;
  pharmacies_pending: number;
  pharmacies_suspended: number;
  profiles_total: number;
  orders_total: number;
  orders_today: number;
  gmv_total: number;
  open_tickets: number;
  pending_prescriptions: number;
  unread_notifications: number;
}

export const EMPTY_PLATFORM_COUNTS: PlatformCounts = {
  pharmacies_total: 0,
  pharmacies_approved: 0,
  pharmacies_pending: 0,
  pharmacies_suspended: 0,
  profiles_total: 0,
  orders_total: 0,
  orders_today: 0,
  gmv_total: 0,
  open_tickets: 0,
  pending_prescriptions: 0,
  unread_notifications: 0,
};

export interface Product {
  id: number;
  pharmacy_id?: number | null;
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
  pharmacy_id?: number | null;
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
  pharmacy_id?: number | null;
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
  pharmacy_id?: number | null;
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
  pharmacy_id?: number | null;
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
  min_order_total: number;
  currency: string;
  pharmacy_phone: string;
  pharmacy_address: string;
  support_hours: string;
  accepting_orders: boolean;
  auto_confirm_orders: boolean;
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
  pharmacy_id?: number | null;
  scope?: 'pharmacy' | 'platform';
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


/* ============================================================
   Platform administration records.
   ============================================================ */

export interface AuditLog {
  id: number;
  pharmacy_id: number | null;
  actor_profile_id: number | null;
  actor_role: string | null;
  action: string;
  entity_type: string | null;
  entity_id: string | null;
  old_values: Record<string, unknown> | null;
  new_values: Record<string, unknown> | null;
  metadata: Record<string, unknown>;
  created_at: string;
}

export interface CategoryRecord {
  id: number;
  parent_id: number | null;
  slug: string;
  name_ar: string;
  name_en: string;
  description: string;
  icon: string | null;
  sort_order: number;
  is_active: boolean;
  created_at: string;
  updated_at: string;
}

export interface CityRecord {
  id: number;
  name_ar: string;
  name_en: string;
  is_active: boolean;
  created_at: string;
  updated_at: string;
}

export interface DistrictRecord {
  id: number;
  city_id: number;
  name_ar: string;
  name_en: string;
  is_active: boolean;
  created_at: string;
  updated_at: string;
}

export interface PlatformSetting {
  key: string;
  value: Record<string, unknown>;
  is_public: boolean;
  updated_by: number | null;
  updated_at: string;
}
