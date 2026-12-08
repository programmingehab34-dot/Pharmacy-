import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../core/app_theme.dart';
import '../models/models.dart';
import '../state/app_state.dart';
import '../widgets/app_widgets.dart';

class AdminReportsScreen extends StatelessWidget {
  const AdminReportsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();

    return Scaffold(
      appBar: AppBar(
        title: const Text('التقارير والإحصائيات'),
        actions: [
          IconButton(
            onPressed: () => ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(
                  content: Text('تم تصدير التقرير بصيغة PDF (تجريبي)')),
            ),
            icon: const Icon(Icons.download_rounded),
          ),
          const SizedBox(width: 6),
        ],
      ),
      body: FutureBuilder<List<Order>>(
        future: state.fetchAllOrders(),
        builder: (context, snapshot) {
          final orders = snapshot.data ?? const <Order>[];
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          final now = DateTime.now();
          final todayOrders = orders.where((order) =>
              _sameDay(_parse(order.createdAt), now)).toList();
          final weekOrders = orders.where((order) =>
              now.difference(_parse(order.createdAt)).inDays < 7).toList();
          final revenue =
              orders.fold<double>(0, (sum, order) => sum + order.total);
          final todayRevenue = todayOrders.fold<double>(
              0, (sum, order) => sum + order.total);
          final avg = orders.isEmpty ? 0.0 : revenue / orders.length;
          final delivered =
              orders.where((order) => order.status == 'delivered').length;

          final topProducts = <String, (int, double)>{};
          for (final order in orders) {
            for (final item in order.items) {
              final current = topProducts[item.name] ?? (0, 0.0);
              topProducts[item.name] =
                  (current.$1 + item.quantity, current.$2 + item.lineTotal);
            }
          }
          final top = topProducts.entries.toList()
            ..sort((a, b) => b.value.$1.compareTo(a.value.$1));

          final days = List.generate(7, (index) {
            final day = now.subtract(Duration(days: 6 - index));
            final value = orders
                .where((order) => _sameDay(_parse(order.createdAt), day))
                .fold<double>(0, (sum, order) => sum + order.total);
            return (day, value);
          });
          final maxValue = days.fold<double>(
              1, (max, item) => item.$2 > max ? item.$2 : max);

          return ListView(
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
                    const Text('إجمالي الإيرادات',
                        style: TextStyle(
                            color: Colors.white70, fontSize: 11)),
                    const SizedBox(height: 4),
                    Text(formatMoney(revenue),
                        style: const TextStyle(
                            color: Colors.white,
                            fontSize: 26,
                            fontWeight: FontWeight.w700)),
                    const SizedBox(height: 10),
                    Row(
                      children: [
                        Pill(
                          text: 'اليوم: ${formatMoney(todayRevenue)}',
                          color: Colors.white,
                          background: Colors.white.withOpacity(0.16),
                        ),
                        const SizedBox(width: 7),
                        Pill(
                          text: '${weekOrders.length} طلب هذا الأسبوع',
                          color: Colors.white,
                          background: Colors.white.withOpacity(0.16),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 14),
              Row(
                children: [
                  Expanded(
                    child: _ReportStat(
                      icon: Icons.shopping_bag_outlined,
                      value: '${orders.length}',
                      label: 'إجمالي الطلبات',
                      color: AppColors.primary,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: _ReportStat(
                      icon: Icons.check_circle_outline_rounded,
                      value: '$delivered',
                      label: 'طلبات مكتملة',
                      color: AppColors.success,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: _ReportStat(
                      icon: Icons.trending_up_rounded,
                      value: formatMoney(avg),
                      label: 'متوسط الطلب',
                      color: AppColors.coral,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 20),
              const SectionHeader(title: 'مبيعات آخر 7 أيام'),
              AppCard(
                child: SizedBox(
                  height: 160,
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: days.map((item) {
                      final ratio = item.$2 / maxValue;
                      return Expanded(
                        child: Padding(
                          padding:
                              const EdgeInsets.symmetric(horizontal: 4),
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.end,
                            children: [
                              Text(
                                item.$2 == 0
                                    ? ''
                                    : '${(item.$2 / 1000).toStringAsFixed(0)}k',
                                style: const TextStyle(
                                    fontSize: 8,
                                    color: AppColors.grayLight),
                              ),
                              const SizedBox(height: 3),
                              Container(
                                height: 18 + ratio * 100,
                                decoration: BoxDecoration(
                                  gradient: LinearGradient(
                                    begin: Alignment.topCenter,
                                    end: Alignment.bottomCenter,
                                    colors: item.$2 == 0
                                        ? [AppColors.line, AppColors.line]
                                        : [
                                            AppColors.primaryLight,
                                            AppColors.primary
                                          ],
                                  ),
                                  borderRadius:
                                      BorderRadius.circular(6),
                                ),
                              ),
                              const SizedBox(height: 5),
                              Text(
                                _weekday(item.$1),
                                style: const TextStyle(
                                    fontSize: 8.5,
                                    fontWeight: FontWeight.w600,
                                    color: AppColors.gray),
                              ),
                            ],
                          ),
                        ),
                      );
                    }).toList(),
                  ),
                ),
              ),
              const SizedBox(height: 20),
              const SectionHeader(title: 'الأكثر مبيعاً'),
              if (top.isEmpty)
                const AppCard(
                  child: Text('لا توجد مبيعات مسجلة بعد.',
                      style: TextStyle(
                          fontSize: 12, color: AppColors.gray)),
                )
              else
                AppCard(
                  child: Column(
                    children: [
                      for (var i = 0; i < top.take(5).length; i++) ...[
                        if (i > 0) const Divider(height: 18),
                        Row(
                          children: [
                            Container(
                              width: 24,
                              height: 24,
                              decoration: BoxDecoration(
                                color: i == 0
                                    ? AppColors.coralSoft
                                    : AppColors.ice,
                                shape: BoxShape.circle,
                              ),
                              alignment: Alignment.center,
                              child: Text('${i + 1}',
                                  style: TextStyle(
                                      fontSize: 10,
                                      fontWeight: FontWeight.w700,
                                      color: i == 0
                                          ? AppColors.coral
                                          : AppColors.primary)),
                            ),
                            const SizedBox(width: 9),
                            Expanded(
                              child: Column(
                                crossAxisAlignment:
                                    CrossAxisAlignment.start,
                                children: [
                                  Text(top[i].key,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: const TextStyle(
                                          fontSize: 11.5,
                                          fontWeight:
                                              FontWeight.w600)),
                                  Text(
                                      '${top[i].value.$1} عبوة مباعة',
                                      style: const TextStyle(
                                          fontSize: 9,
                                          color: AppColors.grayLight)),
                                ],
                              ),
                            ),
                            Text(formatMoney(top[i].value.$2),
                                style: const TextStyle(
                                    fontSize: 11,
                                    fontWeight: FontWeight.w700,
                                    color: AppColors.primary)),
                          ],
                        ),
                      ],
                    ],
                  ),
                ),
              const SizedBox(height: 20),
              const SectionHeader(title: 'ملخص حسب الحالة'),
              AppCard(
                child: Column(
                  children: [
                    _statusRow('بانتظار التأكيد', 'pending', orders),
                    const Divider(height: 16),
                    _statusRow('قيد التجهيز', 'preparing', orders),
                    const Divider(height: 16),
                    _statusRow('في الطريق', 'shipped', orders),
                    const Divider(height: 16),
                    _statusRow('تم التسليم', 'delivered', orders),
                    const Divider(height: 16),
                    _statusRow('ملغي', 'cancelled', orders),
                  ],
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _statusRow(String label, String status, List<Order> orders) {
    final count =
        orders.where((order) => order.status == status).length;
    final ratio = orders.isEmpty ? 0.0 : count / orders.length;
    final info = OrderStatusInfo.of(status);
    return Column(
      children: [
        Row(
          children: [
            Icon(info.icon, size: 15, color: info.color),
            const SizedBox(width: 6),
            Expanded(
              child: Text(label,
                  style: const TextStyle(
                      fontSize: 11.5, color: AppColors.ink)),
            ),
            Text('$count',
                style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: info.color)),
          ],
        ),
        const SizedBox(height: 5),
        ClipRRect(
          borderRadius: BorderRadius.circular(4),
          child: LinearProgressIndicator(
            value: ratio,
            minHeight: 5,
            backgroundColor: AppColors.bg,
            valueColor: AlwaysStoppedAnimation(info.color),
          ),
        ),
      ],
    );
  }

  static DateTime _parse(String iso) {
    return DateTime.tryParse(iso) ?? DateTime.now();
  }

  static bool _sameDay(DateTime a, DateTime b) =>
      a.year == b.year && a.month == b.month && a.day == b.day;

  static String _weekday(DateTime date) {
    const names = [
      'الاثنين',
      'الثلاثاء',
      'الأربعاء',
      'الخميس',
      'الجمعة',
      'السبت',
      'الأحد'
    ];
    return names[date.weekday - 1];
  }
}

class _ReportStat extends StatelessWidget {
  final IconData icon;
  final String value;
  final String label;
  final Color color;

  const _ReportStat({
    required this.icon,
    required this.value,
    required this.label,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return AppCard(
      padding: const EdgeInsets.all(11),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 19, color: color),
          const SizedBox(height: 7),
          Text(value,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w700,
                  color: AppColors.ink)),
          Text(label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                  fontSize: 8.5, color: AppColors.grayLight)),
        ],
      ),
    );
  }
}
