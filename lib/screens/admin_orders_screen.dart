import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../core/app_theme.dart';
import '../models/models.dart';
import '../state/app_state.dart';
import '../widgets/app_widgets.dart';

class AdminOrdersScreen extends StatefulWidget {
  const AdminOrdersScreen({super.key});

  @override
  State<AdminOrdersScreen> createState() => _AdminOrdersScreenState();
}

class _AdminOrdersScreenState extends State<AdminOrdersScreen> {
  List<Order> _orders = [];
  bool _loading = true;
  String _filter = 'all';

  static const _filters = <(String, String)>[
    ('all', 'الكل'),
    ('pending', 'جديدة'),
    ('preparing', 'قيد التجهيز'),
    ('shipped', 'في الطريق'),
    ('delivered', 'مكتملة'),
  ];

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final orders = await context.read<AppState>().fetchAllOrders();
    if (!mounted) return;
    setState(() {
      _orders = orders;
      _loading = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    final filtered = _filter == 'all'
        ? _orders
        : _orders.where((order) {
            if (_filter == 'pending') {
              return order.status == 'pending' ||
                  order.status == 'confirmed';
            }
            if (_filter == 'preparing') {
              return order.status == 'preparing';
            }
            return order.status == _filter;
          }).toList();

    return Scaffold(
      appBar: AppBar(
        title: const Text('إدارة الطلبات'),
        actions: [
          IconButton(
            onPressed: _load,
            icon: const Icon(Icons.refresh_rounded),
          ),
          const SizedBox(width: 6),
        ],
      ),
      body: Column(
        children: [
          SizedBox(
            height: 52,
            child: ListView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 18),
              children: _filters
                  .map(
                    (filter) => Padding(
                      padding: const EdgeInsets.only(left: 7),
                      child: ChoiceChip(
                        label: Text(filter.$2),
                        selected: _filter == filter.$1,
                        onSelected: (_) =>
                            setState(() => _filter = filter.$1),
                        showCheckmark: false,
                        labelStyle: TextStyle(
                          fontSize: 11.5,
                          fontWeight: FontWeight.w600,
                          color: _filter == filter.$1
                              ? Colors.white
                              : AppColors.ink,
                        ),
                        selectedColor: AppColors.primary,
                      ),
                    ),
                  )
                  .toList(),
            ),
          ),
          Expanded(
            child: _loading
                ? const Center(child: CircularProgressIndicator())
                : filtered.isEmpty
                    ? const EmptyState(
                        icon: Icons.receipt_long_outlined,
                        title: 'لا توجد طلبات',
                        subtitle:
                            'ستظهر هنا طلبات العملاء حسب الحالة التي تختارها.',
                      )
                    : RefreshIndicator(
                        onRefresh: _load,
                        child: ListView.separated(
                          padding:
                              const EdgeInsets.fromLTRB(18, 8, 18, 26),
                          itemCount: filtered.length,
                          separatorBuilder: (_, __) =>
                              const SizedBox(height: 11),
                          itemBuilder: (context, index) => _AdminOrderCard(
                            order: filtered[index],
                            onUpdated: _load,
                          ),
                        ),
                      ),
          ),
        ],
      ),
    );
  }
}

class _AdminOrderCard extends StatelessWidget {
  final Order order;
  final Future<void> Function() onUpdated;

  const _AdminOrderCard({required this.order, required this.onUpdated});

  @override
  Widget build(BuildContext context) {
    final paymentLabel = switch (order.paymentMethod) {
      'card' => 'بطاقة',
      'wallet' => 'محفظة',
      _ => 'نقدي',
    };

    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Container(
                width: 42,
                height: 42,
                decoration: BoxDecoration(
                  color: AppColors.ice,
                  borderRadius: BorderRadius.circular(11),
                ),
                child: const Icon(Icons.receipt_long_rounded,
                    color: AppColors.primary, size: 20),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('طلب #${order.id}',
                        style: const TextStyle(
                            fontSize: 13.5,
                            fontWeight: FontWeight.w700,
                            color: AppColors.ink)),
                    Text(
                        'عميل #${order.userId} • ${formatDateTime(order.createdAt)}',
                        style: const TextStyle(
                            fontSize: 9.5, color: AppColors.grayLight)),
                  ],
                ),
              ),
              StatusChip(status: order.status, compact: true),
            ],
          ),
          const Divider(height: 18),
          ...order.items.map(
            (item) => Padding(
              padding: const EdgeInsets.only(bottom: 4),
              child: Row(
                children: [
                  Expanded(
                    child: Text('${item.name} × ${item.quantity}',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                            fontSize: 11.5, color: AppColors.gray)),
                  ),
                  Text(formatMoney(item.lineTotal),
                      style: const TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w600)),
                ],
              ),
            ),
          ),
          const SizedBox(height: 8),
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: AppColors.bg,
              borderRadius: BorderRadius.circular(11),
            ),
            child: Column(
              children: [
                _row(Icons.location_on_outlined, order.addressText),
                const SizedBox(height: 5),
                _row(Icons.payments_outlined,
                    '$paymentLabel • ${formatMoney(order.total)}'),
                if (order.notes.trim().isNotEmpty) ...[
                  const SizedBox(height: 5),
                  _row(Icons.sticky_note_2_outlined, order.notes),
                ],
              ],
            ),
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: Text(
                  formatMoney(order.total),
                  style: const TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
                      color: AppColors.primary),
                ),
              ),
              if (order.status != 'delivered' &&
                  order.status != 'cancelled')
                TextButton(
                  onPressed: () => _cancel(context),
                  child: const Text('إلغاء',
                      style: TextStyle(
                          fontSize: 11, color: AppColors.danger)),
                ),
              if (_nextStatus(order.status) != null)
                FilledButton(
                  onPressed: () => _advance(context),
                  style: FilledButton.styleFrom(
                    minimumSize: const Size(0, 36),
                    padding:
                        const EdgeInsets.symmetric(horizontal: 14),
                    textStyle: const TextStyle(
                        fontSize: 11.5, fontWeight: FontWeight.w600),
                  ),
                  child: Text(_nextActionLabel(order.status)),
                ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _row(IconData icon, String text) {
    return Row(
      children: [
        Icon(icon, size: 14, color: AppColors.grayLight),
        const SizedBox(width: 6),
        Expanded(
          child: Text(text,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                  fontSize: 10.5, color: AppColors.gray)),
        ),
      ],
    );
  }

  static String? _nextStatus(String status) {
    switch (status) {
      case 'pending':
        return 'confirmed';
      case 'confirmed':
        return 'preparing';
      case 'preparing':
        return 'shipped';
      case 'shipped':
        return 'delivered';
      default:
        return null;
    }
  }

  static String _nextActionLabel(String status) {
    switch (status) {
      case 'pending':
        return 'قبول الطلب';
      case 'confirmed':
        return 'بدء التجهيز';
      case 'preparing':
        return 'شحن الطلب';
      case 'shipped':
        return 'تم التسليم';
      default:
        return 'تحديث';
    }
  }

  Future<void> _advance(BuildContext context) async {
    final next = _nextStatus(order.status);
    if (next == null) return;
    final state = context.read<AppState>();
    final ok = await state.updateOrderStatus(order.id!, next);
    if (!context.mounted) return;
    if (!ok) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
            content: Text(state.lastError ?? 'تعذر تحديث الطلب، حاول مرة أخرى')),
      );
      return;
    }
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
          content: Text(
              'تم تحديث الطلب #${order.id} إلى ${OrderStatusInfo.of(next).label}')),
    );
    await onUpdated();
  }

  Future<void> _cancel(BuildContext context) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('إلغاء الطلب'),
        content: Text('هل تريد إلغاء الطلب #${order.id}؟'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('رجوع'),
          ),
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text('إلغاء الطلب',
                style: TextStyle(color: AppColors.danger)),
          ),
        ],
      ),
    );
    if (confirmed != true) return;
    final state = context.read<AppState>();
    final ok = await state.updateOrderStatus(order.id!, 'cancelled');
    if (!context.mounted) return;
    if (!ok) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
            content: Text(state.lastError ?? 'تعذر إلغاء الطلب، حاول مرة أخرى')),
      );
      return;
    }
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('تم إلغاء الطلب #${order.id}')),
    );
    await onUpdated();
  }
}
