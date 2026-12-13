import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../core/app_theme.dart';
import '../core/order_messages.dart';
import '../models/models.dart';
import '../state/app_state.dart';
import '../widgets/app_dialogs.dart';
import '../widgets/app_feedback.dart';
import '../widgets/app_widgets.dart';
import '../widgets/visuals.dart';
import 'cart_screen.dart';
import 'help_support_screen.dart';
import 'order_tracking_screen.dart';

class OrderDetailScreen extends StatefulWidget {
  const OrderDetailScreen({super.key, this.orderId});

  final int? orderId;

  @override
  State<OrderDetailScreen> createState() => _OrderDetailScreenState();
}

class _OrderDetailScreenState extends State<OrderDetailScreen> {
  bool _fetching = false;
  bool _attempted = false;
  bool _cancelling = false;
  String? _fetchError;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _ensureOrder());
  }

  Future<void> _ensureOrder() async {
    if (!mounted) return;
    final orderId = widget.orderId;
    if (orderId == null) return;
    final state = context.read<AppState>();
    if (state.orders.any((order) => order.id == orderId)) {
      if (mounted) {
        setState(() {
          _attempted = true;
          _fetchError = null;
        });
      }
      return;
    }
    if (_fetching) return;

    setState(() {
      _attempted = true;
      _fetching = true;
      _fetchError = null;
    });

    final order = await state.fetchOrder(orderId);
    if (!mounted) return;
    setState(() {
      _fetching = false;
      _fetchError = order == null
          ? (state.lastError ??
              'لم نتمكن من تحميل تفاصيل الطلب. تحقق من اتصالك وحاول مجدداً.')
          : null;
    });
  }

  Order? _resolveOrder(AppState state) {
    if (widget.orderId == null) {
      if (state.orders.isEmpty) return null;
      return state.orders.first;
    }
    for (final order in state.orders) {
      if (order.id == widget.orderId) return order;
    }
    return null;
  }

  Product? _productFor(AppState state, int productId) {
    for (final product in state.products) {
      if (product.id == productId) return product;
    }
    return null;
  }

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final order = _resolveOrder(state);

    if (order == null) {
      final waiting =
          widget.orderId != null && (_fetching || !_attempted);
      if (waiting) {
        return Scaffold(
          appBar: AppBar(title: const Text('تفاصيل الطلب')),
          body: ListView(
            padding: const EdgeInsets.fromLTRB(18, 4, 18, 26),
            children: const [
              ShimmerBox(
                height: 88,
                radius: BorderRadius.all(Radius.circular(18)),
              ),
              SizedBox(height: 18),
              ShimmerBox(
                height: 258,
                radius: BorderRadius.all(Radius.circular(20)),
              ),
              SizedBox(height: 18),
              ShimmerBox(
                height: 150,
                radius: BorderRadius.all(Radius.circular(20)),
              ),
            ],
          ),
        );
      }
      if (_fetchError != null) {
        return Scaffold(
          appBar: AppBar(title: const Text('تفاصيل الطلب')),
          body: SafeArea(
            child: ErrorStateView(
              title: 'تعذر تحميل الطلب',
              message: _fetchError!,
              retryLabel: 'إعادة المحاولة',
              onRetry: _ensureOrder,
            ),
          ),
        );
      }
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
              MaterialPageRoute(builder: (_) => const HelpSupportScreen()),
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
              gradient: LinearGradient(
                begin: Alignment.topRight,
                end: Alignment.bottomLeft,
                colors: [info.soft, Colors.white],
              ),
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: info.color.withOpacity(0.18)),
              boxShadow: AppShadows.card,
            ),
            child: Row(
              children: [
                Container(
                  width: 48,
                  height: 48,
                  decoration: BoxDecoration(
                    color: info.color,
                    borderRadius: BorderRadius.circular(13),
                    boxShadow: [
                      BoxShadow(
                        color: info.color.withOpacity(0.24),
                        blurRadius: 14,
                        offset: const Offset(0, 6),
                      ),
                    ],
                  ),
                  child: Icon(info.icon, color: Colors.white, size: 24),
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
                              color: info.textColor)),
                      const SizedBox(height: 3),
                      Text(formatDateTime(order.createdAt),
                          style: const TextStyle(
                              fontSize: 12, color: AppColors.gray)),
                    ],
                  ),
                ),
                if (order.status != 'delivered' &&
                    order.status != 'cancelled')
                  TextButton(
                    onPressed: () => Navigator.of(context).push(
                      MaterialPageRoute(
                        builder: (_) => OrderTrackingScreen(orderId: order.id),
                      ),
                    ),
                    child: Text('تتبع',
                        style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                            color: info.textColor)),
                  ),
              ],
            ),
          ),
          if (order.status == 'cancelled') ...[
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              decoration: BoxDecoration(
                color: AppColors.dangerSoft,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(
                    color: AppColors.danger.withOpacity(0.16)),
              ),
              child: const Row(
                children: [
                  Icon(Icons.undo_rounded,
                      size: 17, color: AppColors.dangerText),
                  SizedBox(width: 7),
                  Expanded(
                    child: Text(
                      'تم إلغاء الطلب وإعادة الكميات إلى المخزون.',
                      style: TextStyle(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w600,
                        color: AppColors.dangerText,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
          const SizedBox(height: 18),
          const SectionHeader(title: 'منتجات الطلب'),
          AppCard(
            child: Column(
              children: [
                ...order.items.map(
                  (item) {
                    final product = _productFor(state, item.productId);
                    return Padding(
                      padding: const EdgeInsets.only(bottom: 11),
                      child: Row(
                        children: [
                          SizedBox(
                            width: 44,
                            height: 44,
                            child: product != null
                                ? ProductImage(
                                    product: product,
                                    width: 44,
                                    height: 44,
                                    radius: BorderRadius.circular(11),
                                    iconSize: 21,
                                  )
                                : Container(
                                    decoration: BoxDecoration(
                                      color: AppColors.ice,
                                      borderRadius: BorderRadius.circular(11),
                                    ),
                                    child: const Icon(
                                        Icons.medication_rounded,
                                        color: AppColors.primary,
                                        size: 20),
                                  ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(item.name,
                                    maxLines: 2,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                        fontSize: 12.5,
                                        height: 1.35,
                                        fontWeight: FontWeight.w600)),
                                const SizedBox(height: 2),
                                Text(
                                    '${formatMoney(item.price)} × ${item.quantity}',
                                    style: const TextStyle(
                                        fontSize: 10.5,
                                        color: AppColors.grayLight)),
                              ],
                            ),
                          ),
                          const SizedBox(width: 8),
                          Text(formatMoney(item.lineTotal),
                              style: const TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w700)),
                        ],
                      ),
                    );
                  },
                ),
                const Divider(height: 14),
                _row('المجموع الفرعي', formatMoney(order.subtotal)),
                _row(
                  'التوصيل',
                  order.deliveryFee == 0
                      ? 'مجاني'
                      : formatMoney(order.deliveryFee),
                  color: order.deliveryFee == 0
                      ? AppColors.successText
                      : null,
                ),
                const SizedBox(height: 6),
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                  decoration: BoxDecoration(
                    color: AppColors.ice.withOpacity(0.55),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: AppColors.iceDeep),
                  ),
                  child: Row(
                    children: [
                      const Text('الإجمالي',
                          style: TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w800,
                              color: AppColors.ink)),
                      const Spacer(),
                      Text(formatMoney(order.total),
                          style: const TextStyle(
                              fontSize: 19,
                              fontWeight: FontWeight.w800,
                              color: AppColors.primaryDark)),
                    ],
                  ),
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
          if (order.status == 'pending') ...[
            AppCard(
              color: AppColors.dangerSoft.withOpacity(0.45),
              border: BorderSide(color: AppColors.danger.withOpacity(0.18)),
              child: Row(
                children: [
                  Container(
                    width: 42,
                    height: 42,
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: const Icon(Icons.info_outline_rounded, color: AppColors.danger),
                  ),
                  const SizedBox(width: 10),
                  const Expanded(
                    child: Text(
                      'يمكنك إلغاء الطلب قبل تأكيد الصيدلية فقط. سيتم إرجاع الكميات للمخزون تلقائياً.',
                      style: TextStyle(fontSize: 11.5, height: 1.6, color: AppColors.dangerText),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 10),
            SizedBox(
              width: double.infinity,
              child: OutlinedButton.icon(
                onPressed: _cancelling ? null : () => _cancelOrder(context, state, order),
                icon: _cancelling
                    ? const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2))
                    : const Icon(Icons.cancel_outlined, size: 18),
                label: Text(_cancelling ? 'جارٍ إلغاء الطلب...' : 'إلغاء الطلب'),
                style: OutlinedButton.styleFrom(
                  foregroundColor: AppColors.danger,
                  side: const BorderSide(color: AppColors.danger),
                  minimumSize: const Size(0, 50),
                ),
              ),
            ),
            const SizedBox(height: 10),
          ] else if (order.status != 'cancelled') ...[
            // بعد التأكيد: الزر يظهر معطّلاً، والضغط عليه يوضّح السبب
            // بدل تركه بلا تفسير. القفل الحقيقي موجود في RPC بقاعدة البيانات.
            AppCard(
              color: AppColors.ice.withOpacity(0.5),
              border: BorderSide(color: AppColors.primary.withOpacity(0.12)),
              child: Row(
                children: [
                  Container(
                    width: 42,
                    height: 42,
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: const Icon(Icons.lock_clock_rounded, color: AppColors.primary),
                  ),
                  const SizedBox(width: 10),
                  const Expanded(
                    child: Text(
                      kOrderConfirmedCancelMessage,
                      style: TextStyle(fontSize: 11.5, height: 1.6, color: AppColors.gray),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 10),
            GestureDetector(
              onTap: () => AppFeedback.warning(context, kOrderConfirmedCancelMessage),
              child: SizedBox(
                width: double.infinity,
                child: OutlinedButton.icon(
                  onPressed: null,
                  icon: const Icon(Icons.lock_outline_rounded, size: 18),
                  label: const Text('الإلغاء غير متاح بعد التأكيد'),
                  style: OutlinedButton.styleFrom(
                    disabledForegroundColor: AppColors.gray,
                    side: BorderSide(color: AppColors.gray.withOpacity(0.35)),
                    minimumSize: const Size(0, 50),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 10),
          ],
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

  Future<void> _cancelOrder(
      BuildContext context, AppState state, Order order) async {
    if (order.status != 'pending') {
      AppFeedback.warning(context, kOrderConfirmedCancelMessage);
      return;
    }
    final confirmed = await AppDialogs.confirm(
      context,
      title: 'إلغاء الطلب؟',
      message:
          'سيتم إلغاء الطلب #${order.id}. يمكنك إلغاء الطلب فقط قبل تأكيد الصيدلية.',
      icon: Icons.cancel_outlined,
      confirmLabel: 'نعم، إلغاء الطلب',
    );
    if (!confirmed || !context.mounted) return;
    setState(() => _cancelling = true);
    final ok = await state.updateOrderStatus(order.id!, 'cancelled');
    if (!context.mounted) return;
    setState(() => _cancelling = false);
    if (ok) {
      AppFeedback.success(context, 'تم إلغاء الطلب #${order.id} بنجاح');
    } else {
      final message = state.lastError ?? kOrderConfirmedCancelMessage;
      // زامن الحالة من الخادم حتى يُقفل الزر إن كانت الصيدلية أكدت الطلب.
      state.refreshOrders().ignore();
      AppFeedback.error(context, message);
    }
  }

  Future<void> _reorder(
      BuildContext context, AppState state, Order order) async {
    var added = 0;
    for (final item in order.items) {
      final product = _productFor(state, item.productId);
      if (product == null) continue;
      final ok = await state.addToCart(product, quantity: item.quantity);
      if (ok) added++;
    }
    if (!context.mounted) return;
    if (added == 0) {
      AppFeedback.error(
        context,
        'تعذر إعادة الطلب: المنتجات غير متوفرة حالياً',
      );
      return;
    }
    if (added < order.items.length) {
      AppFeedback.warning(
        context,
        'تمت إضافة $added من ${order.items.length} منتجات؛ بعض المنتجات غير متوفرة',
      );
    } else {
      AppFeedback.success(context, 'تمت إضافة منتجات الطلب إلى السلة');
    }
    Navigator.of(context).push(
      MaterialPageRoute(builder: (_) => const CartScreen()),
    );
  }
}
