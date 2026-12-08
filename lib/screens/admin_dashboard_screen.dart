import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../core/app_theme.dart';
import '../models/models.dart';
import '../state/app_state.dart';
import '../widgets/app_widgets.dart';
import 'admin_consults_screen.dart';
import 'admin_inventory_screen.dart';
import 'admin_orders_screen.dart';
import 'admin_reports_screen.dart';
import 'admin_shifts_screen.dart';
import 'login_screen.dart';

class AdminDashboardScreen extends StatelessWidget {
  const AdminDashboardScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();

    if (!state.isAdmin) {
      return Scaffold(
        appBar: AppBar(title: const Text('لوحة الإدارة')),
        body: EmptyState(
          icon: Icons.admin_panel_settings_outlined,
          title: 'صلاحية غير كافية',
          subtitle:
              'هذه الشاشة مخصصة لمدير الصيدلية. سجّل الدخول بحساب المدير للمتابعة.',
          actionText: 'تسجيل دخول المدير',
          onAction: () => Navigator.of(context).push(
            MaterialPageRoute(builder: (_) => const LoginScreen()),
          ),
        ),
      );
    }

    return Scaffold(
      appBar: AppBar(
        title: const Text('لوحة الإدارة'),
        actions: [
          IconButton(
            onPressed: () => Navigator.of(context).push(
              MaterialPageRoute(
                  builder: (_) => const AdminReportsScreen()),
            ),
            icon: const Icon(Icons.insights_rounded),
          ),
          const SizedBox(width: 6),
        ],
      ),
      body: FutureBuilder<List<Order>>(
        future: state.fetchAllOrders(),
        builder: (context, snapshot) {
          final orders = snapshot.data ?? const <Order>[];
          final revenue =
              orders.fold<double>(0, (sum, order) => sum + order.total);
          final pending = orders
              .where((order) =>
                  order.status == 'pending' ||
                  order.status == 'confirmed' ||
                  order.status == 'preparing')
              .length;
          final lowStock =
              state.products.where((product) => product.stock <= 5).toList();

          return RefreshIndicator(
            onRefresh: state.refreshAll,
            child: ListView(
              padding: const EdgeInsets.fromLTRB(18, 4, 18, 26),
              children: [
                Container(
                  padding: const EdgeInsets.all(18),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(22),
                    gradient: const LinearGradient(
                      begin: Alignment.topRight,
                      end: Alignment.bottomLeft,
                      colors: [AppColors.primaryLight, AppColors.primaryDark],
                    ),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          const Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text('مرحباً بك مجدداً 👋',
                                    style: TextStyle(
                                        color: Colors.white70,
                                        fontSize: 11)),
                                SizedBox(height: 3),
                                Text('إدارة صيدلية العلا',
                                    style: TextStyle(
                                        color: Colors.white,
                                        fontSize: 19,
                                        fontWeight: FontWeight.w700)),
                              ],
                            ),
                          ),
                          Container(
                            width: 48,
                            height: 48,
                            decoration: BoxDecoration(
                              color: Colors.white.withOpacity(0.15),
                              borderRadius: BorderRadius.circular(14),
                            ),
                            child: const Icon(Icons.local_pharmacy_rounded,
                                color: Colors.white, size: 24),
                          ),
                        ],
                      ),
                      const SizedBox(height: 16),
                      Row(
                        children: [
                          _heroStat('${orders.length}', 'إجمالي الطلبات'),
                          _heroDivider(),
                          _heroStat('$pending', 'قيد المعالجة'),
                          _heroDivider(),
                          _heroStat(formatMoney(revenue), 'المبيعات'),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 18),
                Row(
                  children: [
                    Expanded(
                      child: _MiniStat(
                        icon: Icons.receipt_long_rounded,
                        label: 'الطلبات',
                        value: '${orders.length}',
                        color: AppColors.primary,
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: _MiniStat(
                        icon: Icons.inventory_2_rounded,
                        label: 'المنتجات',
                        value: '${state.products.length}',
                        color: AppColors.success,
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: _MiniStat(
                        icon: Icons.warning_amber_rounded,
                        label: 'مخزون منخفض',
                        value: '${lowStock.length}',
                        color: AppColors.coral,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 20),
                const SectionHeader(title: 'إدارة سريعة'),
                GridView.count(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  crossAxisCount: 2,
                  crossAxisSpacing: 10,
                  mainAxisSpacing: 10,
                  childAspectRatio: 1.55,
                  children: [
                    _AdminTile(
                      icon: Icons.receipt_long_rounded,
                      title: 'الطلبات',
                      subtitle: 'تحديث الحالات',
                      color: AppColors.primary,
                      onTap: () => _push(context, const AdminOrdersScreen()),
                    ),
                    _AdminTile(
                      icon: Icons.inventory_2_rounded,
                      title: 'المخزون',
                      subtitle: 'الكميات والأسعار',
                      color: AppColors.success,
                      onTap: () =>
                          _push(context, const AdminInventoryScreen()),
                    ),
                    _AdminTile(
                      icon: Icons.support_agent_rounded,
                      title: 'الاستشارات',
                      subtitle: 'طلبات المرضى',
                      color: AppColors.warning,
                      onTap: () =>
                          _push(context, const AdminConsultsScreen()),
                    ),
                    _AdminTile(
                      icon: Icons.groups_rounded,
                      title: 'المناوبات',
                      subtitle: 'جدول الفريق',
                      color: AppColors.coral,
                      onTap: () =>
                          _push(context, const AdminShiftsScreen()),
                    ),
                  ],
                ),
                const SizedBox(height: 20),
                SectionHeader(
                  title: 'أحدث الطلبات',
                  actionText: 'عرض الكل',
                  onAction: () =>
                      _push(context, const AdminOrdersScreen()),
                ),
                if (snapshot.connectionState == ConnectionState.waiting)
                  const Padding(
                    padding: EdgeInsets.all(20),
                    child: Center(child: CircularProgressIndicator()),
                  )
                else if (orders.isEmpty)
                  const AppCard(
                    child: Text('لا توجد طلبات بعد.',
                        style: TextStyle(
                            fontSize: 12.5, color: AppColors.gray)),
                  )
                else
                  AppCard(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 12, vertical: 4),
                    child: Column(
                      children: [
                        for (var i = 0;
                            i < orders.take(4).length;
                            i++) ...[
                          if (i > 0) const Divider(),
                          Padding(
                            padding:
                                const EdgeInsets.symmetric(vertical: 8),
                            child: Row(
                              children: [
                                Container(
                                  width: 38,
                                  height: 38,
                                  decoration: BoxDecoration(
                                    color: AppColors.ice,
                                    borderRadius:
                                        BorderRadius.circular(10),
                                  ),
                                  child: const Icon(
                                      Icons.receipt_long_rounded,
                                      size: 18,
                                      color: AppColors.primary),
                                ),
                                const SizedBox(width: 9),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text('طلب #${orders[i].id}',
                                          style: const TextStyle(
                                              fontSize: 12.5,
                                              fontWeight:
                                                  FontWeight.w600)),
                                      Text(
                                          '${orders[i].itemCount} منتج • ${formatMoney(orders[i].total)}',
                                          style: const TextStyle(
                                              fontSize: 10,
                                              color:
                                                  AppColors.grayLight)),
                                    ],
                                  ),
                                ),
                                StatusChip(
                                    status: orders[i].status,
                                    compact: true),
                              ],
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                if (lowStock.isNotEmpty) ...[
                  const SizedBox(height: 20),
                  const SectionHeader(title: 'تحتاج إعادة تعبئة'),
                  ...lowStock.take(4).map(
                        (product) => Padding(
                          padding: const EdgeInsets.only(bottom: 9),
                          child: AppCard(
                            padding: const EdgeInsets.all(11),
                            child: Row(
                              children: [
                                Container(
                                  width: 38,
                                  height: 38,
                                  decoration: BoxDecoration(
                                    color: AppColors.warningSoft,
                                    borderRadius:
                                        BorderRadius.circular(10),
                                  ),
                                  child: Icon(
                                      AppCategories.iconFor(
                                          product.category),
                                      size: 19,
                                      color: AppColors.warning),
                                ),
                                const SizedBox(width: 9),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(product.name,
                                          maxLines: 1,
                                          overflow:
                                              TextOverflow.ellipsis,
                                          style: const TextStyle(
                                              fontSize: 12,
                                              fontWeight:
                                                  FontWeight.w600)),
                                      Text(
                                          'المتبقي: ${product.stock} عبوة',
                                          style: TextStyle(
                                              fontSize: 10,
                                              color: product.stock == 0
                                                  ? AppColors.danger
                                                  : AppColors.warning)),
                                    ],
                                  ),
                                ),
                                TextButton(
                                  onPressed: () => _push(
                                      context,
                                      const AdminInventoryScreen()),
                                  child: const Text('تعبئة',
                                      style:
                                          TextStyle(fontSize: 11)),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                ],
              ],
            ),
          );
        },
      ),
    );
  }

  void _push(BuildContext context, Widget screen) {
    Navigator.of(context).push(
      MaterialPageRoute(builder: (_) => screen),
    );
  }

  Widget _heroStat(String value, String label) {
    return Expanded(
      child: Column(
        children: [
          Text(value,
              style: const TextStyle(
                  color: Colors.white,
                  fontSize: 14,
                  fontWeight: FontWeight.w700)),
          const SizedBox(height: 1),
          Text(label,
              style: const TextStyle(color: Colors.white70, fontSize: 9.5)),
        ],
      ),
    );
  }

  Widget _heroDivider() {
    return Container(
      width: 1,
      height: 26,
      color: Colors.white.withOpacity(0.2),
    );
  }
}

class _MiniStat extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;
  final Color color;

  const _MiniStat({
    required this.icon,
    required this.label,
    required this.value,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return AppCard(
      padding: const EdgeInsets.all(11),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 20, color: color),
          const SizedBox(height: 8),
          Text(value,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w700,
                  color: AppColors.ink)),
          Text(label,
              maxLines: 1,
              style: const TextStyle(
                  fontSize: 9.5, color: AppColors.grayLight)),
        ],
      ),
    );
  }
}

class _AdminTile extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final Color color;
  final VoidCallback onTap;

  const _AdminTile({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.color,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return AppCard(
      onTap: onTap,
      padding: const EdgeInsets.all(13),
      child: Row(
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: color.withOpacity(0.12),
              borderRadius: BorderRadius.circular(11),
            ),
            child: Icon(icon, color: color, size: 20),
          ),
          const SizedBox(width: 9),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(title,
                    style: const TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w700,
                        color: AppColors.ink)),
                Text(subtitle,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                        fontSize: 9.5, color: AppColors.grayLight)),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
