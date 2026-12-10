import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../core/app_theme.dart';
import '../state/app_state.dart';
import '../widgets/app_widgets.dart';
import '../widgets/visuals.dart';
import 'address_screen.dart';
import 'admin_dashboard_screen.dart';
import 'edit_profile_screen.dart';
import 'help_support_screen.dart';
import 'login_screen.dart';
import 'med_reminders_screen.dart';
import 'my_orders_screen.dart';
import 'notifications_screen.dart';
import 'order_tracking_screen.dart';
import 'return_complaint_screen.dart';
import 'upload_prescription_screen.dart';

class ProfileScreen extends StatelessWidget {
  const ProfileScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final user = state.user;

    return Scaffold(
      appBar: AppBar(
        title: const Text('حسابي'),
        actions: [
          IconButton(
            onPressed: () => Navigator.of(context).push(
              MaterialPageRoute(builder: (_) => const NotificationsScreen()),
            ),
            icon: Badge(
              isLabelVisible: state.unreadNotifications > 0,
              label: Text('${state.unreadNotifications}'),
              backgroundColor: AppColors.coral,
              child: const Icon(Icons.notifications_none_rounded),
            ),
          ),
          IconButton(
            onPressed: () => Navigator.of(context).push(
              MaterialPageRoute(
                  builder: (_) => state.isAdmin
                      ? const AdminDashboardScreen()
                      : const HelpSupportScreen()),
            ),
            icon: Icon(state.isAdmin
                ? Icons.admin_panel_settings_rounded
                : Icons.help_outline_rounded),
          ),
          const SizedBox(width: 6),
        ],
      ),
      body: user == null
          ? EmptyState(
              icon: Icons.person_outline_rounded,
              title: 'مرحباً بك في العلا فارما',
              subtitle:
                  'سجّل الدخول للوصول إلى طلباتك وعناوينك وتذكيرات أدويتك.',
              actionText: 'تسجيل الدخول',
              onAction: () => Navigator.of(context).push(
                MaterialPageRoute(builder: (_) => const LoginScreen()),
              ),
            )
          : ListView(
              padding: const EdgeInsets.fromLTRB(18, 4, 18, 26),
              children: [
                Container(
                  padding: const EdgeInsets.all(17),
                  clipBehavior: Clip.antiAlias,
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(22),
                    gradient: AppGradients.night,
                    boxShadow: AppShadows.floating,
                  ),
                  child: Stack(
                    children: [
                      Positioned(
                        top: -44,
                        left: -30,
                        child: GlowOrb(size: 135, opacity: 0.08),
                      ),
                      Positioned(
                        bottom: -52,
                        right: -24,
                        child: GlowOrb(
                          size: 135,
                          color: AppColors.gold,
                          opacity: 0.12,
                        ),
                      ),
                      Column(
                        children: [
                          Row(
                            children: [
                              Container(
                                padding: const EdgeInsets.all(2),
                                decoration: const BoxDecoration(
                                    color: Colors.white, shape: BoxShape.circle),
                                child: AppAvatar(name: user.name, size: 58),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(user.name,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: const TextStyle(
                                            color: Colors.white,
                                            fontSize: 17,
                                            fontWeight: FontWeight.w700)),
                                    const SizedBox(height: 3),
                                    Text(user.email,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: const TextStyle(
                                            color: Colors.white70,
                                            fontSize: 11)),
                                    const SizedBox(height: 2),
                                    Text(user.phone,
                                        style: const TextStyle(
                                            color: Colors.white70,
                                            fontSize: 11)),
                                  ],
                                ),
                              ),
                              InkWell(
                                onTap: () => Navigator.of(context).push(
                                  MaterialPageRoute(
                                      builder: (_) => const EditProfileScreen()),
                                ),
                                borderRadius: BorderRadius.circular(10),
                                child: Container(
                                  padding: const EdgeInsets.symmetric(
                                      horizontal: 10, vertical: 6),
                                  decoration: BoxDecoration(
                                    color: Colors.white.withOpacity(0.16),
                                    borderRadius: BorderRadius.circular(10),
                                  ),
                                  child: const Row(
                                    children: [
                                      Icon(Icons.edit_outlined,
                                          size: 13, color: Colors.white),
                                      SizedBox(width: 4),
                                      Text('تعديل',
                                          style: TextStyle(
                                              color: Colors.white,
                                              fontSize: 10.5,
                                              fontWeight: FontWeight.w600)),
                                    ],
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 14),
                          Container(
                            padding: const EdgeInsets.symmetric(vertical: 11),
                            decoration: BoxDecoration(
                              color: Colors.white.withOpacity(0.12),
                              borderRadius: BorderRadius.circular(14),
                            ),
                            child: Row(
                              children: [
                                _stat('${state.orders.length}', 'الطلبات'),
                                _divider(),
                                _stat('${state.addresses.length}', 'العناوين'),
                                _divider(),
                                _stat('${state.activeReminders}', 'التذكيرات'),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 20),
                const SectionHeader(title: 'طلباتي'),
                AppCard(
                  padding: const EdgeInsets.symmetric(
                      horizontal: 12, vertical: 4),
                  child: Column(
                    children: [
                      SettingsTile(
                        icon: Icons.receipt_long_outlined,
                        title: 'كل الطلبات',
                        subtitle:
                            '${state.currentOrders.length} طلب حالي • ${state.pastOrders.length} طلب مكتمل',
                        onTap: () => Navigator.of(context).push(
                          MaterialPageRoute(
                              builder: (_) => const MyOrdersScreen()),
                        ),
                      ),
                      const Divider(),
                      SettingsTile(
                        icon: Icons.local_shipping_outlined,
                        title: 'تتبع الطلب الحالي',
                        subtitle: state.currentOrders.isEmpty
                            ? 'لا يوجد طلب قيد التوصيل'
                            : 'طلب #${state.currentOrders.first.id}',
                        onTap: () => Navigator.of(context).push(
                          MaterialPageRoute(
                              builder: (_) => const OrderTrackingScreen()),
                        ),
                      ),
                      const Divider(),
                      SettingsTile(
                        icon: Icons.description_outlined,
                        title: 'الوصفات الطبية',
                        subtitle: 'رفع ومتابعة الروشتات',
                        onTap: () => Navigator.of(context).push(
                          MaterialPageRoute(
                              builder: (_) =>
                                  const UploadPrescriptionScreen()),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 18),
                const SectionHeader(title: 'إعدادات الحساب'),
                AppCard(
                  padding: const EdgeInsets.symmetric(
                      horizontal: 12, vertical: 4),
                  child: Column(
                    children: [
                      SettingsTile(
                        icon: Icons.location_on_outlined,
                        title: 'عناوين التوصيل',
                        subtitle: '${state.addresses.length} عنوان محفوظ',
                        onTap: () => Navigator.of(context).push(
                          MaterialPageRoute(
                              builder: (_) => const AddressScreen()),
                        ),
                      ),
                      const Divider(),
                      SettingsTile(
                        icon: Icons.alarm_outlined,
                        title: 'تذكير الأدوية',
                        subtitle: '${state.activeReminders} تذكير نشط',
                        onTap: () => Navigator.of(context).push(
                          MaterialPageRoute(
                              builder: (_) => const MedRemindersScreen()),
                        ),
                      ),
                      const Divider(),
                      SettingsTile(
                        icon: Icons.notifications_none_rounded,
                        title: 'الإشعارات',
                        subtitle:
                            '${state.unreadNotifications} إشعار غير مقروء',
                        onTap: () => Navigator.of(context).push(
                          MaterialPageRoute(
                              builder: (_) => const NotificationsScreen()),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 18),
                const SectionHeader(title: 'المساعدة'),
                AppCard(
                  padding: const EdgeInsets.symmetric(
                      horizontal: 12, vertical: 4),
                  child: Column(
                    children: [
                      SettingsTile(
                        icon: Icons.help_outline_rounded,
                        title: 'مركز المساعدة والدعم',
                        onTap: () => Navigator.of(context).push(
                          MaterialPageRoute(
                              builder: (_) => const HelpSupportScreen()),
                        ),
                      ),
                      const Divider(),
                      SettingsTile(
                        icon: Icons.report_problem_outlined,
                        title: 'الشكاوى والإرجاع',
                        onTap: () => Navigator.of(context).push(
                          MaterialPageRoute(
                              builder: (_) => const ReturnComplaintScreen()),
                        ),
                      ),
                      if (state.isAdmin) ...[
                        const Divider(),
                        SettingsTile(
                          icon: Icons.dashboard_customize_outlined,
                          title: 'لوحة إدارة الصيدلية',
                          subtitle: 'الطلبات، المخزون، التقارير',
                          iconColor: AppColors.coral,
                          iconBackground: AppColors.coralSoft,
                          onTap: () => Navigator.of(context).push(
                            MaterialPageRoute(
                                builder: (_) => const AdminDashboardScreen()),
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
                const SizedBox(height: 18),
                OutlinedButton.icon(
                  onPressed: () => _logout(context, state),
                  icon: const Icon(Icons.logout_rounded,
                      size: 18, color: AppColors.danger),
                  label: const Text('تسجيل الخروج',
                      style: TextStyle(color: AppColors.danger)),
                  style: OutlinedButton.styleFrom(
                    side: BorderSide(
                        color: AppColors.danger.withOpacity(0.3)),
                  ),
                ),
                const SizedBox(height: 16),
                const Center(
                  child: Text('العلا فارما • الإصدار 2.0.0',
                      style: TextStyle(
                          fontSize: 10.5, color: AppColors.grayLight)),
                ),
              ],
            ),
    );
  }

  Widget _stat(String value, String label) {
    return Expanded(
      child: Column(
        children: [
          Text(value,
              style: const TextStyle(
                  color: Colors.white,
                  fontSize: 17,
                  fontWeight: FontWeight.w700)),
          const SizedBox(height: 1),
          Text(label,
              style: const TextStyle(color: Colors.white70, fontSize: 10.5)),
        ],
      ),
    );
  }

  Widget _divider() {
    return Container(
      width: 1,
      height: 28,
      color: Colors.white.withOpacity(0.18),
    );
  }

  Future<void> _logout(BuildContext context, AppState state) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('تسجيل الخروج'),
        content: const Text('هل تريد تسجيل الخروج من حسابك؟'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('إلغاء'),
          ),
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text('خروج',
                style: TextStyle(color: AppColors.danger)),
          ),
        ],
      ),
    );
    if (confirmed != true) return;
    await state.logout();
    if (!context.mounted) return;
    Navigator.of(context).popUntil((route) => route.isFirst);
  }
}
