import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../core/app_theme.dart';
import '../models/models.dart';
import '../state/app_state.dart';
import '../widgets/app_widgets.dart';
import 'help_support_screen.dart';
import 'order_detail_screen.dart';

class OrderTrackingScreen extends StatelessWidget {
  const OrderTrackingScreen({super.key, this.orderId});

  final int? orderId;

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final order = _resolveOrder(state);

    if (order == null) {
      return Scaffold(
        appBar: AppBar(title: const Text('تتبع الطلب')),
        body: const EmptyState(
          icon: Icons.local_shipping_outlined,
          title: 'لا يوجد طلب للتتبع',
          subtitle:
              'بعد إنشاء طلب جديد ستتمكن من متابعة حالته لحظة بلحظة من هنا.',
        ),
      );
    }

    final activeIndex = _stepIndex(order.status);
    const labels = [
      'تم استلام الطلب',
      'تم تأكيد الطلب',
      'قيد التجهيز',
      'في الطريق إليك',
      'تم التسليم',
    ];
    const icons = [
      Icons.receipt_long_rounded,
      Icons.verified_rounded,
      Icons.inventory_2_rounded,
      Icons.local_shipping_rounded,
      Icons.check_circle_rounded,
    ];

    return Scaffold(
      appBar: AppBar(
        title: Text('تتبع طلب #${order.id}'),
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
          _MapPreview(status: order.status),
          const SizedBox(height: 16),
          AppCard(
            child: Row(
              children: [
                Container(
                  width: 48,
                  height: 48,
                  decoration: BoxDecoration(
                    color: AppColors.ice,
                    borderRadius: BorderRadius.circular(13),
                  ),
                  child: const Icon(Icons.schedule_rounded,
                      color: AppColors.primary, size: 24),
                ),
                const SizedBox(width: 11),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text('الوقت المتوقع للتوصيل',
                          style: TextStyle(
                              fontSize: 11, color: AppColors.gray)),
                      const SizedBox(height: 2),
                      Text(
                        order.status == 'delivered'
                            ? 'تم تسليم الطلب بنجاح'
                            : 'خلال 30 - 45 دقيقة',
                        style: const TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w700,
                            color: AppColors.ink),
                      ),
                    ],
                  ),
                ),
                StatusChip(status: order.status, compact: true),
              ],
            ),
          ),
          const SizedBox(height: 20),
          const SectionHeader(title: 'حالة الطلب'),
          AppCard(
            child: Column(
              children: List.generate(labels.length, (index) {
                final done = index <= activeIndex;
                final isCurrent = index == activeIndex;
                return IntrinsicHeight(
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Column(
                        children: [
                          Container(
                            width: 34,
                            height: 34,
                            decoration: BoxDecoration(
                              color: done
                                  ? AppColors.primary
                                  : AppColors.bg,
                              shape: BoxShape.circle,
                              border: Border.all(
                                  color: done
                                      ? AppColors.primary
                                      : AppColors.line,
                                  width: 1.5),
                            ),
                            child: Icon(icons[index],
                                size: 17,
                                color: done
                                    ? Colors.white
                                    : AppColors.grayLight),
                          ),
                          if (index < labels.length - 1)
                            Expanded(
                              child: Container(
                                width: 2,
                                margin:
                                    const EdgeInsets.symmetric(vertical: 3),
                                color: index < activeIndex
                                    ? AppColors.primary
                                    : AppColors.line,
                              ),
                            ),
                        ],
                      ),
                      const SizedBox(width: 11),
                      Expanded(
                        child: Padding(
                          padding:
                              const EdgeInsets.only(top: 7, bottom: 14),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(labels[index],
                                  style: TextStyle(
                                      fontSize: 13,
                                      fontWeight: isCurrent
                                          ? FontWeight.w700
                                          : FontWeight.w600,
                                      color: done
                                          ? AppColors.ink
                                          : AppColors.grayLight)),
                              if (isCurrent)
                                const Padding(
                                  padding: EdgeInsets.only(top: 2),
                                  child: Text('الحالة الحالية',
                                      style: TextStyle(
                                          fontSize: 10,
                                          color: AppColors.primary)),
                                ),
                            ],
                          ),
                        ),
                      ),
                      if (isCurrent)
                        const Pill(
                            text: 'الآن',
                            color: AppColors.primary,
                            background: AppColors.ice),
                    ],
                  ),
                );
              }),
            ),
          ),
          const SizedBox(height: 20),
          const SectionHeader(title: 'بيانات التوصيل'),
          AppCard(
            child: Column(
              children: [
                InfoRow(
                    icon: Icons.location_on_outlined,
                    label: 'العنوان',
                    value: order.addressText),
                const Divider(height: 14),
                InfoRow(
                    icon: Icons.inventory_2_outlined,
                    label: 'عدد المنتجات',
                    value: '${order.itemCount} قطعة'),
                const Divider(height: 14),
                InfoRow(
                    icon: Icons.payments_outlined,
                    label: 'الإجمالي',
                    value: formatMoney(order.total)),
              ],
            ),
          ),
          const SizedBox(height: 18),
          Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: () => Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (_) =>
                          OrderDetailScreen(orderId: order.id),
                    ),
                  ),
                  icon: const Icon(Icons.receipt_long_outlined, size: 18),
                  label: const Text('تفاصيل الطلب'),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: PrimaryButton(
                  label: 'تواصل معنا',
                  icon: Icons.chat_bubble_outline_rounded,
                  onPressed: () => Navigator.of(context).push(
                    MaterialPageRoute(
                        builder: (_) => const HelpSupportScreen()),
                  ),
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
    if (orderId == null) {
      return state.currentOrders.isEmpty
          ? state.orders.first
          : state.currentOrders.first;
    }
    for (final order in state.orders) {
      if (order.id == orderId) return order;
    }
    return state.orders.first;
  }

  int _stepIndex(String status) {
    switch (status) {
      case 'pending':
        return 0;
      case 'confirmed':
        return 1;
      case 'preparing':
        return 2;
      case 'shipped':
        return 3;
      case 'delivered':
        return 4;
      default:
        return 0;
    }
  }
}

class _MapPreview extends StatelessWidget {
  final String status;

  const _MapPreview({required this.status});

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 165,
      decoration: BoxDecoration(
        color: AppColors.ice,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColors.iceDeep),
      ),
      child: Stack(
        children: [
          Positioned.fill(
            child: CustomPaint(painter: _MapPainter()),
          ),
          const Positioned(
            right: 26,
            top: 22,
            child: _MapPoint(
                icon: Icons.local_pharmacy_rounded, label: 'الصيدلية'),
          ),
          const Positioned(
            left: 26,
            bottom: 22,
            child: _MapPoint(icon: Icons.home_rounded, label: 'المنزل'),
          ),
          Positioned(
            left: 92,
            top: 62,
            child: Container(
              width: 42,
              height: 42,
              decoration: BoxDecoration(
                color: AppColors.coral,
                shape: BoxShape.circle,
                border: Border.all(color: Colors.white, width: 3),
                boxShadow: [
                  BoxShadow(
                    color: AppColors.coral.withOpacity(0.35),
                    blurRadius: 10,
                    offset: const Offset(0, 4),
                  ),
                ],
              ),
              child: const Icon(Icons.delivery_dining_rounded,
                  color: Colors.white, size: 23),
            ),
          ),
          Positioned(
            top: 12,
            left: 12,
            child: Container(
              padding:
                  const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(9),
                border: Border.all(color: AppColors.line),
              ),
              child: Row(
                children: [
                  const Icon(Icons.navigation_rounded,
                      size: 13, color: AppColors.primary),
                  const SizedBox(width: 4),
                  Text(
                    status == 'delivered'
                        ? 'وصل الطلب'
                        : 'المندوب في الطريق',
                    style: const TextStyle(
                        fontSize: 10,
                        fontWeight: FontWeight.w600,
                        color: AppColors.primary),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _MapPoint extends StatelessWidget {
  final IconData icon;
  final String label;

  const _MapPoint({required this.icon, required this.label});

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Container(
          width: 40,
          height: 40,
          decoration: BoxDecoration(
            color: Colors.white,
            shape: BoxShape.circle,
            border: Border.all(color: AppColors.primary, width: 2),
          ),
          child: Icon(icon, color: AppColors.primary, size: 20),
        ),
        const SizedBox(height: 3),
        Text(label,
            style: const TextStyle(
                fontSize: 9.5,
                fontWeight: FontWeight.w600,
                color: AppColors.ink)),
      ],
    );
  }
}

class _MapPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final linePaint = Paint()
      ..color = AppColors.primary.withOpacity(0.18)
      ..strokeWidth = 2
      ..style = PaintingStyle.stroke;
    final roadPaint = Paint()
      ..color = Colors.white
      ..strokeWidth = 10
      ..style = PaintingStyle.stroke;

    final path = Path()
      ..moveTo(size.width - 46, 62)
      ..cubicTo(size.width * 0.55, size.height * 0.15, size.width * 0.42,
          size.height * 0.85, 46, size.height - 62);

    canvas.drawPath(path, roadPaint);
    canvas.drawPath(path, linePaint);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
