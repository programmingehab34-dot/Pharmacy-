import 'package:flutter/material.dart';

import 'address_screen.dart';
import 'admin_consults_screen.dart';
import 'admin_inventory_screen.dart';
import 'admin_orders_screen.dart';
import 'admin_reports_screen.dart';
import 'admin_shifts_screen.dart';
import 'ar_01_screen.dart';
import 'ar_02_screen.dart';
import 'ar_03_screen.dart';
import 'cart_screen.dart';
import 'checkout_screen.dart';
import 'design_system_screen.dart';
import 'edit_profile_screen.dart';
import 'help_support_screen.dart';
import 'login_screen.dart';
import 'med_reminders_screen.dart';
import 'notifications_screen.dart';
import 'offline_screen.dart';
import 'order_detail_screen.dart';
import 'order_tracking_screen.dart';
import 'payment_failed_screen.dart';
import 'pharmacist_call_screen.dart';
import 'prescription_review_screen.dart';
import 'register_screen.dart';
import 'product_showcase_screen.dart';
import 'profile_screen.dart';
import 'return_complaint_screen.dart';
import 'specialists_screen.dart';
import 'splash_screen.dart';
import 'upload_prescription_screen.dart';

/// شاشة فهرس تعرض كل واجهات التطبيق وتتيح الانتقال إليها.
class MenuScreen extends StatelessWidget {
  const MenuScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('كل الشاشات'),
        centerTitle: true,
        backgroundColor: const Color(0xFF1C6090),
        foregroundColor: Colors.white,
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          _section(context, 'المتجر والطلبات', [
            _item(context, 'عرض المنتجات', Icons.storefront, () => const ProductShowcaseScreen()),
            _item(context, 'عربة التسوق', Icons.shopping_cart_rounded, () => const CartScreen()),
            _item(context, 'إتمام الشراء', Icons.payment, () => const CheckoutScreen()),
            _item(context, 'فشل الدفع', Icons.error_outline, () => const PaymentFailedScreen()),
            _item(context, 'تتبع الطلب', Icons.local_shipping, () => const OrderTrackingScreen()),
            _item(context, 'تفاصيل الطلب', Icons.receipt_long, () => const OrderDetailScreen()),
            _item(context, 'الإرجاع والشكاوى', Icons.assignment_return, () => const ReturnComplaintScreen()),
            _item(context, 'العناوين', Icons.location_on, () => const AddressScreen()),
            _item(context, 'رفع وصفة طبية', Icons.upload_file, () => const UploadPrescriptionScreen()),
            _item(context, 'مراجعة الوصفة', Icons.fact_check, () => const PrescriptionReviewScreen()),
          ]),
          _section(context, 'الخدمات الطبية', [
            _item(context, 'الأطباء والتخصصات', Icons.medical_information, () => const SpecialistsScreen()),
            _item(context, 'اتصال بالصيدلي', Icons.call, () => const PharmacistCallScreen()),
            _item(context, 'تذكير الأدوية', Icons.alarm, () => const MedRemindersScreen()),
            _item(context, 'الإشعارات', Icons.notifications, () => const NotificationsScreen()),
            _item(context, 'المساعدة والدعم', Icons.help_outline, () => const HelpSupportScreen()),
          ]),
          _section(context, 'الحساب', [
            _item(context, 'تسجيل الدخول', Icons.login, () => const LoginScreen()),
            _item(context, 'إنشاء حساب', Icons.person_add, () => const RegisterScreen()),
            _item(context, 'الملف الشخصي', Icons.person, () => const ProfileScreen()),
            _item(context, 'تعديل الملف الشخصي', Icons.edit, () => const EditProfileScreen()),
          ]),
          _section(context, 'لوحة الإدارة', [
            _item(context, 'إدارة الطلبات', Icons.list_alt, () => const AdminOrdersScreen()),
            _item(context, 'إدارة المخزون', Icons.inventory_2, () => const AdminInventoryScreen()),
            _item(context, 'التقارير', Icons.bar_chart, () => const AdminReportsScreen()),
            _item(context, 'الاستشارات', Icons.forum, () => const AdminConsultsScreen()),
            _item(context, 'جداول العمل', Icons.calendar_month, () => const AdminShiftsScreen()),
          ]),
          _section(context, 'واجهات أخرى', [
            _item(context, 'الشاشة الترحيبية', Icons.auto_awesome, () => const SplashScreen()),
            _item(context, 'وضع عدم الاتصال', Icons.wifi_off, () => const OfflineScreen()),
            _item(context, 'نظام التصميم', Icons.palette, () => const DesignSystemScreen()),
            _item(context, 'ترحيب AR01', Icons.language, () => const AR01Screen()),
            _item(context, 'اللغة AR02', Icons.translate, () => const AR02Screen()),
            _item(context, 'المظهر AR03', Icons.color_lens, () => const AR03Screen()),
          ]),
        ],
      ),
    );
  }

  Widget _section(BuildContext context, String title, List<Widget> children) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 8),
          child: Text(
            title,
            style: const TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.bold,
              color: Color(0xFF1C6090),
            ),
          ),
        ),
        Card(
          elevation: 0,
          color: Colors.white,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          child: Column(children: children),
        ),
        const SizedBox(height: 8),
      ],
    );
  }

  Widget _item(
      BuildContext context, String title, IconData icon, Widget Function() builder) {
    return ListTile(
      leading: Icon(icon, color: const Color(0xFF1C6090)),
      title: Text(title),
      trailing: const Icon(Icons.arrow_forward_ios, size: 14),
      onTap: () => Navigator.of(context).push(
        MaterialPageRoute(builder: (_) => builder()),
      ),
    );
  }
}
