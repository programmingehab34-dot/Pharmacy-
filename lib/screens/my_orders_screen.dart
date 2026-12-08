import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../core/app_theme.dart';
import '../models/models.dart';
import '../state/app_state.dart';
import '../widgets/app_widgets.dart';
import 'cart_screen.dart';
import 'login_screen.dart';
import 'order_detail_screen.dart';
import 'order_tracking_screen.dart';

class MyOrdersScreen extends StatelessWidget {
  const MyOrdersScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();

    if (!state.isLoggedIn) {
      return Scaffold(
        appBar: AppBar(title: const Text('طلباتي')),
        body: EmptyState(
          icon: Icons.receipt_long_outlined,
          title: 'سجّل الدخول لعرض طلباتك',
          subtitle: 'ستظهر جميع طلباتك الحالية والسابقة هنا.',
          actionText: 'تسجيل الدخول',
          onAction: () => Navigator.of(context).push(
            MaterialPageRoute(builder: (_) => const LoginScreen()),
          ),
        ),
      );
    }

    return DefaultTabController(
      length: 2,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('طلباتي'),
          bottom: const TabBar(
            indicatorColor: AppColors.primary,
            labelColor: AppColors.primary,
            unselectedLabelColor: AppColors.gray,
            labelStyle: TextStyle(
                fontSize: 13, fontWeight: FontWeight.w700),
            tabs: [
              Tab(text: 'الطلبات الحالية'),
              Tab(text: 'الطلبات السابقة'),
            ],
          ),
        ),
        body: TabBarView(
          children: [
            _OrderList(
              orders: state.currentOrders,
              emptyTitle: 'لا توجد طلبات حالية',
              emptySubtitle:
                  'عند إنشاء طلب جديد سيظهر هنا مع حالة التوصيل.',
              showTrack: true,
            ),
            _OrderList(
              orders: state.pastOrders,
              emptyTitle: 'لا توجد طلبات سابقة',
              emptySubtitle: 'ستظهر طلباتك المكتملة هنا لإعادة طلبها.',
              showTrack: false,
            ),
          ],
        ),
      ),
    );
  }
}

class _OrderList extends StatelessWidget {
  final List<Order> orders;
  final String emptyTitle;
  final String emptySubtitle;
  final bool showTrack;

  const _OrderList({
    required this.orders,
    required this.emptyTitle,
    required this.emptySubtitle,
    required this.showTrack,
  });

  @override
  Widget build(BuildContext context) {
    if (orders.isEmpty) {
      return EmptyState(
        icon: Icons.receipt_long_outlined,
        title: emptyTitle,
        subtitle: emptySubtitle,
      );
    }
    return ListView.separated(
      padding: const EdgeInsets.fromLTRB(18, 16, 18, 26),
      itemCount: orders.length,
      separatorBuilder: (_, __) => const SizedBox(height: 12),
      itemBuilder: (context, index) => _OrderCard(
        order: orders[index],
        showTrack: showTrack,
      ),
    );
  }
}

class _OrderCard extends StatelessWidget {
  final Order order;
  final bool showTrack;

  const _OrderCard({required this.order, required this.showTrack});

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final firstItem = order.items.isEmpty ? null : order.items.first;
    return AppCard(
      onTap: () => Navigator.of(context).push(
        MaterialPageRoute(
          builder: (_) => OrderDetailScreen(orderId: order.id),
        ),
      ),
      child: Column(
        children: [
          Row(
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: AppColors.ice,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Icon(Icons.receipt_long_rounded,
                    color: AppColors.primary, size: 22),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('طلب #${order.id}',
                        style: const TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w700,
                            color: AppColors.ink)),
                    const SizedBox(height: 2),
                    Text(formatDateTime(order.createdAt),
                        style: const TextStyle(
                            fontSize: 10.5, color: AppColors.grayLight)),
                  ],
                ),
              ),
              StatusChip(status: order.status, compact: true),
            ],
          ),
          const SizedBox(height: 12),
          if (firstItem != null)
            Row(
              children: [
                Expanded(
                  child: Text(
                    '${firstItem.name}${order.items.length > 1 ? ' + ${order.items.length - 1} منتجات أخرى' : ''}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                        fontSize: 11.5, color: AppColors.gray),
                  ),
                ),
                Text('${order.itemCount} قطعة',
                    style: const TextStyle(
                        fontSize: 10.5, color: AppColors.grayLight)),
              ],
            ),
          const Divider(height: 20),
          Row(
            children: [
              const Text('الإجمالي',
                  style:
                      TextStyle(fontSize: 11.5, color: AppColors.gray)),
              const SizedBox(width: 5),
              Text(formatMoney(order.total),
                  style: const TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                      color: AppColors.primary)),
              const Spacer(),
              if (showTrack)
                OutlinedButton(
                  onPressed: () => Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (_) =>
                          OrderTrackingScreen(orderId: order.id),
                    ),
                  ),
                  style: OutlinedButton.styleFrom(
                    minimumSize: const Size(0, 34),
                    padding: const EdgeInsets.symmetric(horizontal: 12),
                    textStyle: const TextStyle(
                        fontSize: 11, fontWeight: FontWeight.w600),
                  ),
                  child: const Text('تتبع الطلب'),
                )
              else
                TextButton.icon(
                  onPressed: () async {
                    final product = state.products.firstWhere(
                      (item) => item.id == order.items.first.productId,
                      orElse: () => state.products.first,
                    );
                    await state.addToCart(product,
                        quantity: order.items.first.quantity);
                    if (!context.mounted) return;
                    Navigator.of(context).push(
                      MaterialPageRoute(
                          builder: (_) => const CartScreen()),
                    );
                  },
                  icon: const Icon(Icons.replay_rounded, size: 15),
                  label: const Text('إعادة الطلب',
                      style: TextStyle(fontSize: 11)),
                ),
            ],
          ),
        ],
      ),
    );
  }
}
