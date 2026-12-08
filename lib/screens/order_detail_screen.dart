import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../core/app_theme.dart';
import '../models/models.dart';
import '../state/app_state.dart';
import '../widgets/app_widgets.dart';
import 'cart_screen.dart';
import 'help_support_screen.dart';
import 'order_tracking_screen.dart';

class OrderDetailScreen extends StatelessWidget {
  const OrderDetailScreen({super.key, this.orderId});

  final int? orderId;

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final order = _resolveOrder(state);

    if (order == null) {
      return Scaffold(
        appBar: AppBar(title: const Text('تفاصيل الطلب')),
        body: const EmptyState(
          icon: Icons.receipt_long_outlined,
          title: 'الطلب غير موجود',
          subtitle: 'لم نتمكن من العثور على تفاصيل هذا الطلب.',
        ),
      );
    }

    final info = OrderStatusInfo.of(order.status);
    final paymentLabel = switch (order.paymentMethod) {
      'card' => 'بطاقة مدى / فيزا',
      'wallet' => 'المحفظة الإلكترونية',
      _ => 'الدفع عند الاستلام',
    };

    return Scaffold(
      appBar: AppBar(
        title: Text('طلب #${order.id}'),
        actions: [
          IconButton(
            onPressed: () => Navigator.of(context).push(
              MaterialPageRoute(
                  builder: (_) => const HelpSupportScreen()),
            ),
            icon: const Icon(Icons.support_agent_rounded),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(18, 4, 18, 26),
        children: [
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: info.soft,
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: info.color.withOpacity(0.18)),
            ),
            child: Row(
              children: [
                Container(
                  width: 48,
                  height: 48,
                  decoration: BoxDecoration(
                    color: info.color,
                    borderRadius: BorderRadius.circular(13),
                  ),
                  child:
                      Icon(info.icon, color: Colors.white, size: 24),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(info.label,
                          style: TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.w700,
                              color: info.color)),
                      const SizedBox(height: 3),
                      Text(formatDateTime(order.createdAt),
                          style: TextStyle(
                              fontSize: 10.5,
                              color: info.color.withOpacity(0.8))),
                    ],
                  ),
                ),
                if (order.status != 'delivered' &&
                    order.status != 'cancelled')
                  TextButton(
                    onPressed: () => Navigator.of(context).push(
                      MaterialPageRoute(
                        builder: (_) =>
                            OrderTrackingScreen(orderId: order.id),
                      ),
                    ),
                    child: Text('تتبع',
                        style: TextStyle(
                            fontSize: 11.5,
                            fontWeight: FontWeight.w700,
                            color: info.color)),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 18),
          const SectionHeader(title: 'منتجات الطلب'),
          AppCard(
            child: Column(
              children: [
                ...order.items.map(
                  (item) => Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: Row(
                      children: [
                        Container(
                          width: 42,
                          height: 42,
                          decoration: BoxDecoration(
                            color: AppColors.ice,
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: const Icon(Icons.medication_rounded,
                              color: AppColors.primary, size: 20),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(item.name,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                      fontSize: 12.5,
                                      fontWeight: FontWeight.w600)),
                              const SizedBox(height: 2),
                              Text('${formatMoney(item.price)} × ${item.quantity}',
                                  style: const TextStyle(
                                      fontSize: 10.5,
                                      color: AppColors.grayLight)),
                            ],
                          ),
                        ),
                        Text(formatMoney(item.lineTotal),
                            style: const TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w700)),
                      ],
                    ),
                  ),
                ),
                const Divider(height: 14),
                _row('المجموع الفرعي', formatMoney(order.subtotal)),
                _row(
                  'التوصيل',
                  order.deliveryFee == 0
                      ? 'مجاني'
                      : formatMoney(order.deliveryFee),
                  color: order.deliveryFee == 0
                      ? AppColors.success
                      : null,
                ),
                const Divider(height: 14),
                Row(
                  children: [
                    const Text('الإجمالي',
                        style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w700)),
                    const Spacer(),
                    Text(formatMoney(order.total),
                        style: const TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.w700,
                            color: AppColors.primary)),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 18),
          const SectionHeader(title: 'بيانات التوصيل'),
          AppCard(
            child: Column(
              children: [
                InfoRow(
                  icon: Icons.location_on_outlined,
                  label: 'العنوان',
                  value: order.addressText,
                ),
                const Divider(height: 14),
                InfoRow(
                  icon: Icons.payments_outlined,
                  label: 'طريقة الدفع',
                  value: paymentLabel,
                ),
                if (order.notes.trim().isNotEmpty) ...[
                  const Divider(height: 14),
                  InfoRow(
                    icon: Icons.sticky_note_2_outlined,
                    label: 'ملاحظات',
                    value: order.notes,
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(height: 20),
          Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: () => Navigator.of(context).push(
                    MaterialPageRoute(
                        builder: (_) => const HelpSupportScreen()),
                  ),
                  icon: const Icon(Icons.support_agent_rounded, size: 18),
                  label: const Text('الدعم'),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: PrimaryButton(
                  label: 'إعادة الطلب',
                  icon: Icons.replay_rounded,
                  onPressed: () => _reorder(context, state, order),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Order? _resolveOrder(AppState state) {
    if (state.orders.isEmpty) return null;
    if (orderId == null) return state.orders.first;
    for (final order in state.orders) {
      if (order.id == orderId) return order;
    }
    return state.orders.first;
  }

  Widget _row(String label, String value, {Color? color}) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 3),
      child: Row(
        children: [
          Text(label,
              style: const TextStyle(fontSize: 12, color: AppColors.gray)),
          const Spacer(),
          Text(value,
              style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: color ?? AppColors.ink)),
        ],
      ),
    );
  }

  Future<void> _reorder(
      BuildContext context, AppState state, Order order) async {
    for (final item in order.items) {
      if (state.products.isEmpty) break;
      final product = state.products.firstWhere(
        (product) => product.id == item.productId,
        orElse: () => state.products.first,
      );
      await state.addToCart(product, quantity: item.quantity);
    }
    if (!context.mounted) return;
    Navigator.of(context).push(
      MaterialPageRoute(builder: (_) => const CartScreen()),
    );
  }
}
