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
import 'login_screen.dart';
import 'order_detail_screen.dart';
import 'order_tracking_screen.dart';
import 'product_showcase_screen.dart';

const _orderFlow = [
  'pending',
  'confirmed',
  'preparing',
  'shipped',
  'delivered',
];

double _progressFor(String status) {
  if (status == 'cancelled') return 0;
  final index = _orderFlow.indexOf(status);
  if (index < 0) return 0.15;
  return (index + 1) / _orderFlow.length;
}

Product? _productFor(List<Product> products, int productId) {
  for (final product in products) {
    if (product.id == productId) return product;
  }
  return null;
}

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
          bottom: TabBar(
            indicatorColor: AppColors.primary,
            labelColor: AppColors.primary,
            unselectedLabelColor: AppColors.gray,
            labelStyle: const TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w700,
            ),
            tabs: [
              const Tab(text: 'الطلبات'),
              Tab(
                text:
                    'السلة${state.cartCount > 0 ? ' (${state.cartCount})' : ''}',
              ),
            ],
          ),
        ),
        body: TabBarView(
          children: [
            _OrdersTab(state: state),
            const CartView(embedded: true),
          ],
        ),
      ),
    );
  }
}

class _OrdersTab extends StatelessWidget {
  final AppState state;

  const _OrdersTab({required this.state});

  @override
  Widget build(BuildContext context) {
    final active = state.currentOrders;
    final past = state.pastOrders;

    if (state.orders.isEmpty) {
      if (state.lastError != null) {
        return ErrorStateView(
          title: 'تعذر تحميل طلباتك',
          message: state.lastError!,
          onRetry: () => _refreshOrders(context, state),
        );
      }
      return RefreshIndicator(
        onRefresh: () => _refreshOrders(context, state),
        child: LayoutBuilder(
          builder: (context, constraints) => SingleChildScrollView(
            physics: const AlwaysScrollableScrollPhysics(),
            child: SizedBox(
              height: constraints.maxHeight,
              child: EmptyState(
                icon: Icons.receipt_long_outlined,
                title: 'لا توجد طلبات بعد',
                subtitle:
                    'ابدأ التسوق من صيدلية العلا، وستظهر هنا حالة طلباتك وتفاصيل التوصيل.',
                actionText: 'تسوق الآن',
                onAction: () => Navigator.of(context).push(
                  MaterialPageRoute(
                    builder: (_) => const ProductShowcaseScreen(),
                  ),
                ),
              ),
            ),
          ),
        ),
      );
    }

    return RefreshIndicator(
      onRefresh: () => _refreshOrders(context, state),
      child: ListView(
        padding: const EdgeInsets.fromLTRB(18, 16, 18, 26),
        physics: const AlwaysScrollableScrollPhysics(),
        children: [
          if (state.lastError != null) ...[
            StatusBanner(
              message:
                  'تعذر تحديث بعض بيانات الطلبات. قد لا تكون الحالة محدثة الآن.',
              actionLabel: 'تحديث',
              onAction: () => _refreshOrders(context, state),
            ),
            const SizedBox(height: 14),
          ],
          if (active.isNotEmpty) ...[
            _CurrentOrdersHero(
              orders: active,
              liveConnected: state.liveConnected,
            ),
            const SizedBox(height: 14),
            _OrdersGroupHeader(
              title: 'الطلبات الحالية',
              count: active.length,
              icon: Icons.local_shipping_rounded,
              color: AppColors.primary,
            ),
            const SizedBox(height: 10),
            for (var i = 0; i < active.length; i++) ...[
              _OrderCard(order: active[i], showTrack: true),
              if (i != active.length - 1) const SizedBox(height: 12),
            ],
          ],
          if (active.isNotEmpty && past.isNotEmpty)
            const SizedBox(height: 20),
          if (past.isNotEmpty) ...[
            _OrdersGroupHeader(
              title: 'الطلبات السابقة',
              count: past.length,
              icon: Icons.history_rounded,
              color: AppColors.gray,
            ),
            const SizedBox(height: 10),
            for (var i = 0; i < past.length; i++) ...[
              _OrderCard(order: past[i], showTrack: false),
              if (i != past.length - 1) const SizedBox(height: 12),
            ],
          ],
        ],
      ),
    );
  }
}

Future<void> _refreshOrders(BuildContext context, AppState state) async {
  final ok = await state.refreshOrders();
  if (!context.mounted) return;
  if (ok) {
    AppFeedback.success(context, 'تم تحديث طلباتك');
  } else {
    AppFeedback.error(
      context,
      state.lastError ?? 'تعذر تحديث الطلبات، حاول مرة أخرى',
    );
  }
}

class _OrdersGroupHeader extends StatelessWidget {
  final String title;
  final int count;
  final IconData icon;
  final Color color;

  const _OrdersGroupHeader({
    required this.title,
    required this.count,
    required this.icon,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Icon(icon, size: 17, color: color),
        const SizedBox(width: 6),
        Text(
          title,
          style: const TextStyle(
            fontSize: 13.5,
            fontWeight: FontWeight.w800,
            color: AppColors.ink,
          ),
        ),
        const Spacer(),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
          decoration: BoxDecoration(
            color: AppColors.ice,
            borderRadius: BorderRadius.circular(99),
          ),
          child: Text(
            '$count',
            style: const TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w800,
              color: AppColors.primary,
            ),
          ),
        ),
      ],
    );
  }
}

class _CurrentOrdersHero extends StatelessWidget {
  final List<Order> orders;
  final bool liveConnected;

  const _CurrentOrdersHero({
    required this.orders,
    required this.liveConnected,
  });

  @override
  Widget build(BuildContext context) {
    final latest = orders.first;
    final info = OrderStatusInfo.of(latest.status);
    final progress = _progressFor(latest.status);
    final stage = (progress * _orderFlow.length).round();

    return Container(
      padding: const EdgeInsets.all(16),
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        gradient: AppGradients.night,
        borderRadius: BorderRadius.circular(22),
        boxShadow: AppShadows.floating,
      ),
      child: Stack(
        children: [
          Positioned(
            top: -54,
            left: -34,
            child: GlowOrb(size: 150, opacity: 0.08),
          ),
          Positioned(
            bottom: -62,
            right: -28,
            child: GlowOrb(
              size: 145,
              color: AppColors.gold,
              opacity: 0.13,
            ),
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    width: 44,
                    height: 44,
                    decoration: BoxDecoration(
                      color: Colors.white.withOpacity(0.12),
                      borderRadius: BorderRadius.circular(13),
                      border: Border.all(
                          color: Colors.white.withOpacity(0.16)),
                    ),
                    child: const Icon(Icons.local_shipping_rounded,
                        color: Colors.white, size: 22),
                  ),
                  const SizedBox(width: 11),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'طلباتك الحالية',
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 16,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          '${orders.length} طلب قيد المتابعة',
                          style: TextStyle(
                            color: Colors.white.withOpacity(0.70),
                            fontSize: 11.5,
                          ),
                        ),
                      ],
                    ),
                  ),
                  if (liveConnected)
                    const LiveBadge()
                  else
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 9, vertical: 5),
                      decoration: BoxDecoration(
                        color: Colors.white.withOpacity(0.11),
                        borderRadius: BorderRadius.circular(99),
                        border: Border.all(
                            color: Colors.white.withOpacity(0.14)),
                      ),
                      child: const Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(Icons.cloud_off_rounded,
                              size: 13, color: AppColors.goldLight),
                          SizedBox(width: 4),
                          Text(
                            'غير متصل',
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: 10.5,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ],
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 15),
              Row(
                children: [
                  Text(
                    'أحدث طلب #${latest.id}',
                    style: TextStyle(
                      color: Colors.white.withOpacity(0.78),
                      fontSize: 11.5,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const Spacer(),
                  Icon(info.icon, size: 14, color: AppColors.goldLight),
                  const SizedBox(width: 5),
                  Text(
                    info.label,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 11.5,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 7),
              _ProgressBar(
                value: progress,
                color: AppColors.goldLight,
                track: Colors.white.withOpacity(0.12),
              ),
              const SizedBox(height: 9),
              Row(
                children: [
                  Text(
                    stage == 0 ? 'تم الإلغاء' : 'المرحلة $stage من 5',
                    style: TextStyle(
                      color: Colors.white.withOpacity(0.60),
                      fontSize: 10.5,
                    ),
                  ),
                  const Spacer(),
                  TextButton(
                    onPressed: () => Navigator.of(context).push(
                      MaterialPageRoute(
                        builder: (_) =>
                            OrderTrackingScreen(orderId: latest.id),
                      ),
                    ),
                    style: TextButton.styleFrom(
                      foregroundColor: AppColors.goldLight,
                      minimumSize: const Size(0, 30),
                      padding: const EdgeInsets.symmetric(horizontal: 6),
                      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                      textStyle: const TextStyle(
                          fontSize: 11.5, fontWeight: FontWeight.w700),
                    ),
                    child: const Text('تتبع الآن'),
                  ),
                ],
              ),
            ],
          ),
        ],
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
    final product = firstItem == null
        ? null
        : _productFor(state.products, firstItem.productId);
    final info = OrderStatusInfo.of(order.status);
    final cancelled = order.status == 'cancelled';

    return AppCard(
      padding: const EdgeInsets.all(13),
      onTap: () => Navigator.of(context).push(
        MaterialPageRoute(
          builder: (_) => OrderDetailScreen(orderId: order.id),
        ),
      ),
      child: Column(
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SizedBox(
                width: 52,
                height: 52,
                child: product != null
                    ? ProductImage(
                        product: product,
                        width: 52,
                        height: 52,
                        radius: BorderRadius.circular(13),
                        iconSize: 25,
                      )
                    : Container(
                        decoration: BoxDecoration(
                          color: AppColors.ice,
                          borderRadius: BorderRadius.circular(13),
                        ),
                        child: const Icon(Icons.receipt_long_rounded,
                            color: AppColors.primary, size: 23),
                      ),
              ),
              const SizedBox(width: 11),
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
                            fontSize: 11.5, color: AppColors.grayLight)),
                  ],
                ),
              ),
              const SizedBox(width: 6),
              StatusChip(status: order.status, compact: true),
            ],
          ),
          const SizedBox(height: 11),
          Row(
            children: [
              Icon(info.icon, size: 14, color: info.textColor),
              const SizedBox(width: 5),
              Text(info.label,
                  style: TextStyle(
                      fontSize: 11.5,
                      fontWeight: FontWeight.w700,
                      color: info.textColor)),
              const Spacer(),
              Text(
                cancelled
                    ? 'أُعيد للمخزون'
                    : 'المرحلة ${(_progressFor(order.status) * _orderFlow.length).round()} من 5',
                style: const TextStyle(
                    fontSize: 10.5, color: AppColors.grayLight),
              ),
            ],
          ),
          const SizedBox(height: 6),
          _ProgressBar(
            value: _progressFor(order.status),
            color: cancelled ? AppColors.danger : info.color,
            track: AppColors.line,
          ),
          if (firstItem != null) ...[
            const SizedBox(height: 9),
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
                const SizedBox(width: 8),
                Text('${order.itemCount} قطعة',
                    style: const TextStyle(
                        fontSize: 11.5, color: AppColors.grayLight)),
              ],
            ),
          ],
          const Divider(height: 18),
          Row(
            children: [
              const Text('الإجمالي',
                  style: TextStyle(fontSize: 12, color: AppColors.gray)),
              const SizedBox(width: 5),
              Flexible(
                child: Text(
                  formatMoney(order.total),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                      fontSize: 14.5,
                      fontWeight: FontWeight.w800,
                      color: AppColors.primaryDark),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Wrap(
            alignment: WrapAlignment.end,
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: 6,
            runSpacing: 6,
            children: [
              if (order.status == 'pending')
                OutlinedButton.icon(
                  onPressed: () => _cancelOrder(context, state, order),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: AppColors.danger,
                    side: BorderSide(color: AppColors.danger.withOpacity(0.45)),
                    minimumSize: const Size(0, 34),
                    padding: const EdgeInsets.symmetric(horizontal: 9),
                    textStyle: const TextStyle(
                        fontSize: 11, fontWeight: FontWeight.w700),
                  ),
                  icon: const Icon(Icons.cancel_outlined, size: 14),
                  label: const Text('إلغاء الطلب'),
                )
              else if (order.status != 'cancelled')
                TextButton.icon(
                  onPressed: () =>
                      AppFeedback.warning(context, kOrderConfirmedCancelMessage),
                  style: TextButton.styleFrom(
                    foregroundColor: AppColors.gray,
                    minimumSize: const Size(0, 34),
                    padding: const EdgeInsets.symmetric(horizontal: 8),
                    textStyle: const TextStyle(
                        fontSize: 11, fontWeight: FontWeight.w700),
                  ),
                  icon: const Icon(Icons.lock_outline_rounded, size: 14),
                  label: const Text('الإلغاء مقفل'),
                ),
              TextButton(
                onPressed: () => Navigator.of(context).push(
                  MaterialPageRoute(
                    builder: (_) => OrderDetailScreen(orderId: order.id),
                  ),
                ),
                style: TextButton.styleFrom(
                  minimumSize: const Size(0, 34),
                  padding: const EdgeInsets.symmetric(horizontal: 8),
                  textStyle: const TextStyle(
                      fontSize: 11, fontWeight: FontWeight.w700),
                ),
                child: const Text('التفاصيل'),
              ),
              if (showTrack)
                OutlinedButton.icon(
                  onPressed: () => Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (_) =>
                          OrderTrackingScreen(orderId: order.id),
                    ),
                  ),
                  style: OutlinedButton.styleFrom(
                    minimumSize: const Size(0, 34),
                    padding: const EdgeInsets.symmetric(horizontal: 9),
                    textStyle: const TextStyle(
                        fontSize: 11, fontWeight: FontWeight.w700),
                  ),
                  icon: const Icon(Icons.near_me_rounded, size: 14),
                  label: const Text('تتبع'),
                )
              else
                TextButton.icon(
                  onPressed: () => _reorder(context, state, order),
                  style: TextButton.styleFrom(
                    minimumSize: const Size(0, 34),
                    padding: const EdgeInsets.symmetric(horizontal: 6),
                  ),
                  icon: const Icon(Icons.replay_rounded, size: 15),
                  label: const Text('إعادة',
                      style: TextStyle(
                          fontSize: 11, fontWeight: FontWeight.w700)),
                ),
            ],
          ),
        ],
      ),
    );
  }
}

class _ProgressBar extends StatelessWidget {
  final double value;
  final Color color;
  final Color track;

  const _ProgressBar({
    required this.value,
    required this.color,
    required this.track,
  });

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(99),
      child: LinearProgressIndicator(
        value: value,
        minHeight: 6,
        backgroundColor: track,
        valueColor: AlwaysStoppedAnimation<Color>(color),
      ),
    );
  }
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
        'هل تريد إلغاء الطلب #${order.id}؟ يمكن الإلغاء فقط قبل تأكيد الصيدلية.',
    icon: Icons.cancel_outlined,
    confirmLabel: 'إلغاء الطلب',
  );
  if (!confirmed || !context.mounted) return;
  final ok = await state.updateOrderStatus(order.id!, 'cancelled');
  if (!context.mounted) return;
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
    final product = _productFor(state.products, item.productId);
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
    AppFeedback.success(
      context,
      'تمت إضافة منتجات الطلب إلى السلة',
    );
  }
  Navigator.of(context).push(
    MaterialPageRoute(builder: (_) => const CartScreen()),
  );
}
