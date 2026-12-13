import 'dart:math' as math;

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
import 'help_support_screen.dart';
import 'order_detail_screen.dart';

class OrderTrackingScreen extends StatefulWidget {
  const OrderTrackingScreen({super.key, this.orderId});

  final int? orderId;

  @override
  State<OrderTrackingScreen> createState() => _OrderTrackingScreenState();
}

class _OrderTrackingScreenState extends State<OrderTrackingScreen>
    with SingleTickerProviderStateMixin {
  late final AnimationController _pulse = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 2200),
  )..repeat();

  bool _fetchingOrder = false;
  bool _fetchAttempted = false;
  bool _cancelling = false;
  String? _fetchError;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _ensureOrder());
  }

  @override
  void dispose() {
    _pulse.dispose();
    super.dispose();
  }

  Future<void> _ensureOrder() async {
    if (!mounted) return;
    final orderId = widget.orderId;
    if (orderId == null) return;
    final state = context.read<AppState>();
    if (state.orders.any((order) => order.id == orderId)) {
      if (mounted) {
        setState(() {
          _fetchAttempted = true;
          _fetchError = null;
        });
      }
      return;
    }
    if (_fetchingOrder) return;

    setState(() {
      _fetchAttempted = true;
      _fetchingOrder = true;
      _fetchError = null;
    });

    final order = await state.fetchOrder(orderId);
    if (!mounted) return;
    setState(() {
      _fetchingOrder = false;
      _fetchError = order == null
          ? (state.lastError ??
              'لم نتمكن من العثور على هذا الطلب. تحقق من اتصالك وحاول مجدداً.')
          : null;
    });
  }

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final order = _resolveOrder(state);

    if (order == null) {
      final waitingForFetch =
          widget.orderId != null && (_fetchingOrder || !_fetchAttempted);
      if (waitingForFetch) {
        return Scaffold(
          appBar: AppBar(title: const Text('تتبع الطلب')),
          body: ListView(
            padding: const EdgeInsets.fromLTRB(18, 4, 18, 26),
            children: const [
              ShimmerBox(
                height: 218,
                radius: BorderRadius.all(Radius.circular(26)),
              ),
              SizedBox(height: 16),
              ShimmerBox(
                height: 188,
                radius: BorderRadius.all(Radius.circular(22)),
              ),
              SizedBox(height: 16),
              ShimmerBox(
                height: 250,
                radius: BorderRadius.all(Radius.circular(20)),
              ),
            ],
          ),
        );
      }
      if (_fetchError != null) {
        return Scaffold(
          appBar: AppBar(title: const Text('تتبع الطلب')),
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
        appBar: AppBar(title: const Text('تتبع الطلب')),
        body: EmptyState(
          icon: Icons.local_shipping_outlined,
          title: 'لا يوجد طلب للتتبع',
          subtitle:
              'بعد إنشاء طلب جديد ستتمكن من متابعة حالته لحظة بلحظة من هنا.',
          actionText: 'تصفح المنتجات',
          onAction: () => Navigator.of(context).popUntil(
            (route) => route.isFirst,
          ),
        ),
      );
    }

    final activeIndex = _stepIndex(order.status);
    final cancelled = order.status == 'cancelled';
    final info = OrderStatusInfo.of(order.status);

    return Scaffold(
      appBar: AppBar(
        title: Text('تتبع طلب #${order.id}'),
        actions: [
          IconButton(
            tooltip: 'الدعم',
            onPressed: () => _openSupport(context),
            icon: const Icon(Icons.support_agent_rounded),
          ),
          const SizedBox(width: 4),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(18, 4, 18, 26),
        children: [
          _TrackingHero(
            order: order,
            info: info,
            activeIndex: activeIndex,
            cancelled: cancelled,
            liveConnected: state.liveConnected,
          ),
          const SizedBox(height: 16),
          _LiveMap(
            status: order.status,
            animation: _pulse,
          ),
          const SizedBox(height: 20),
          const SectionHeader(title: 'رحلة طلبك'),
          _Timeline(
            status: order.status,
            activeIndex: activeIndex,
            cancelled: cancelled,
          ),
          const SizedBox(height: 20),
          const SectionHeader(title: 'بيانات التوصيل'),
          AppCard(
            child: Column(
              children: [
                InfoRow(
                  icon: Icons.location_on_outlined,
                  label: 'العنوان',
                  value: order.addressText,
                ),
                const Divider(height: 16),
                InfoRow(
                  icon: Icons.payments_outlined,
                  label: 'طريقة الدفع',
                  value: order.paymentMethod == 'cash'
                      ? 'الدفع عند الاستلام'
                      : order.paymentMethod,
                ),
                const Divider(height: 16),
                InfoRow(
                  icon: Icons.inventory_2_outlined,
                  label: 'عدد المنتجات',
                  value: '${order.itemCount} قطعة',
                ),
                const Divider(height: 16),
                InfoRow(
                  icon: Icons.receipt_long_outlined,
                  label: 'الإجمالي',
                  value: formatMoney(order.total),
                  valueColor: AppColors.primary,
                ),
              ],
            ),
          ),
          if (order.items.isNotEmpty) ...[
            const SizedBox(height: 20),
            SectionHeader(
              title: 'منتجات الطلب',
              actionText: 'التفاصيل',
              onAction: () => _openDetails(context, order),
            ),
            _OrderItemsCard(order: order, products: state.products),
          ],
          const SizedBox(height: 20),
          _SupportCard(onTap: () => _openSupport(context)),
          if (order.status == 'pending') ...[
            const SizedBox(height: 18),
            OutlinedButton.icon(
              onPressed: _cancelling
                  ? null
                  : () => _cancelOrder(context, state, order),
              icon: _cancelling
                  ? const SizedBox(
                      width: 16,
                      height: 16,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Icon(Icons.cancel_outlined, size: 18),
              label: Text(
                _cancelling ? 'جارٍ إلغاء الطلب...' : 'إلغاء الطلب',
              ),
              style: OutlinedButton.styleFrom(
                foregroundColor: AppColors.danger,
                side: const BorderSide(color: AppColors.danger),
                minimumSize: const Size(double.infinity, 50),
              ),
            ),
          ] else if (order.status != 'cancelled') ...[
            const SizedBox(height: 18),
            AppCard(
              color: AppColors.ice.withOpacity(0.5),
              border: BorderSide(color: AppColors.primary.withOpacity(0.12)),
              child: Row(
                children: [
                  Container(
                    width: 40,
                    height: 40,
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: const Icon(Icons.lock_clock_rounded,
                        color: AppColors.primary),
                  ),
                  const SizedBox(width: 10),
                  const Expanded(
                    child: Text(
                      kOrderConfirmedCancelMessage,
                      style: TextStyle(
                          fontSize: 11.5,
                          height: 1.6,
                          color: AppColors.gray),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 10),
            GestureDetector(
              onTap: () => AppFeedback.warning(
                context,
                kOrderConfirmedCancelMessage,
              ),
              child: OutlinedButton.icon(
                onPressed: null,
                icon: const Icon(Icons.lock_outline_rounded, size: 18),
                label: const Text('الإلغاء غير متاح بعد التأكيد'),
                style: OutlinedButton.styleFrom(
                  disabledForegroundColor: AppColors.gray,
                  side: BorderSide(color: AppColors.gray.withOpacity(0.35)),
                  minimumSize: const Size(double.infinity, 50),
                ),
              ),
            ),
          ],
          const SizedBox(height: 18),
          Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: () => _openDetails(context, order),
                  icon: const Icon(Icons.receipt_long_outlined, size: 18),
                  label: const Text('تفاصيل الطلب'),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: PrimaryButton(
                  label: 'تواصل معنا',
                  icon: Icons.chat_bubble_outline_rounded,
                  onPressed: () => _openSupport(context),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Order? _resolveOrder(AppState state) {
    if (widget.orderId == null) {
      if (state.orders.isEmpty) return null;
      return state.currentOrders.isEmpty
          ? state.orders.first
          : state.currentOrders.first;
    }
    for (final order in state.orders) {
      if (order.id == widget.orderId) return order;
    }
    return null;
  }

  void _openSupport(BuildContext context) {
    Navigator.of(context).push(
      MaterialPageRoute(builder: (_) => const HelpSupportScreen()),
    );
  }

  void _openDetails(BuildContext context, Order order) {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => OrderDetailScreen(orderId: order.id),
      ),
    );
  }

  Future<void> _cancelOrder(
    BuildContext context,
    AppState state,
    Order order,
  ) async {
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

// ------------------------------------------------------------------ hero

class _TrackingHero extends StatelessWidget {
  final Order order;
  final OrderStatusInfo info;
  final int activeIndex;
  final bool cancelled;
  final bool liveConnected;

  const _TrackingHero({
    required this.order,
    required this.info,
    required this.activeIndex,
    required this.cancelled,
    required this.liveConnected,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(18),
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        gradient: cancelled
            ? const LinearGradient(
                begin: Alignment.topRight,
                end: Alignment.bottomLeft,
                colors: [Color(0xFF5C1D1D), Color(0xFF8E2B2B)],
              )
            : AppGradients.night,
        borderRadius: BorderRadius.circular(26),
        boxShadow: AppShadows.floating,
      ),
      child: Stack(
        children: [
          Positioned(
            top: -58,
            left: -42,
            child: GlowOrb(size: 170, opacity: 0.08),
          ),
          Positioned(
            bottom: -62,
            right: -30,
            child: GlowOrb(size: 170, color: AppColors.gold, opacity: 0.13),
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _StatusOrb(info: info, cancelled: cancelled),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Text('طلب #${order.id}',
                                style: TextStyle(
                                  color: Colors.white.withOpacity(0.72),
                                  fontSize: 12,
                                  fontWeight: FontWeight.w600,
                                )),
                            const SizedBox(width: 8),
                            if (liveConnected && !cancelled)
                              const LiveBadge()
                            else if (cancelled)
                              _DarkPill(
                                icon: Icons.cancel_rounded,
                                text: 'ملغي',
                                color: AppColors.dangerSoft,
                              ),
                          ],
                        ),
                        const SizedBox(height: 3),
                        Text(
                          info.label,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 21,
                            fontWeight: FontWeight.w800,
                            height: 1.25,
                          ),
                        ),
                        const SizedBox(height: 3),
                        Text(
                          _etaText(order.status),
                          style: TextStyle(
                            color: Colors.white.withOpacity(0.72),
                            fontSize: 12,
                            height: 1.5,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 18),
              if (!cancelled) _HeroProgress(activeIndex: activeIndex),
              const SizedBox(height: 14),
              Row(
                children: [
                  _HeroMetric(
                    icon: Icons.inventory_2_rounded,
                    label: 'القطع',
                    value: '${order.itemCount}',
                  ),
                  const SizedBox(width: 20),
                  _HeroMetric(
                    icon: Icons.payments_rounded,
                    label: 'الإجمالي',
                    value: formatMoney(order.total),
                  ),
                  const Spacer(),
                  _HeroMetric(
                    icon: Icons.schedule_rounded,
                    label: cancelled ? 'الحالة' : 'الوصول',
                    value: cancelled ? 'ملغي' : '30–45 د',
                  ),
                ],
              ),
            ],
          ),
        ],
      ),
    );
  }

  String _etaText(String status) {
    switch (status) {
      case 'pending':
        return 'بانتظار تأكيد الصيدلية، وسنبدأ التجهيز فوراً';
      case 'confirmed':
        return 'تم تأكيد طلبك، سيبدأ التجهيز بعد قليل';
      case 'preparing':
        return 'صيدلانيك يجهّز طلبك بعناية الآن';
      case 'shipped':
        return 'المندوب في الطريق إليك، توقّع الوصول قريباً';
      case 'delivered':
        return 'تم تسليم طلبك بنجاح. شكراً لثقتك بنا';
      case 'cancelled':
        return 'تم إلغاء هذا الطلب. تواصل معنا لأي استفسار';
      default:
        return 'نتابع طلبك لحظة بلحظة';
    }
  }
}

class _StatusOrb extends StatelessWidget {
  final OrderStatusInfo info;
  final bool cancelled;

  const _StatusOrb({required this.info, required this.cancelled});

  @override
  Widget build(BuildContext context) {
    return Stack(
      clipBehavior: Clip.none,
      children: [
        Container(
          width: 62,
          height: 62,
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topRight,
              end: Alignment.bottomLeft,
              colors: cancelled
                  ? const [Color(0xFFD96464), Color(0xFF9E2F2F)]
                  : [info.color, info.color.withOpacity(0.72)],
            ),
            shape: BoxShape.circle,
            border:
                Border.all(color: Colors.white.withOpacity(0.22), width: 1.5),
            boxShadow: [
              BoxShadow(
                color: info.color.withOpacity(0.40),
                blurRadius: 22,
                offset: const Offset(0, 9),
              ),
            ],
          ),
          child: Icon(info.icon, color: Colors.white, size: 28),
        ),
        Positioned(
          left: 1,
          bottom: 1,
          child: Container(
            width: 15,
            height: 15,
            decoration: BoxDecoration(
              color: cancelled ? AppColors.danger : AppColors.success,
              shape: BoxShape.circle,
              border: Border.all(color: Colors.white, width: 2),
            ),
          ),
        ),
      ],
    );
  }
}

class _DarkPill extends StatelessWidget {
  final IconData icon;
  final String text;
  final Color color;

  const _DarkPill({
    required this.icon,
    required this.text,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.12),
        borderRadius: BorderRadius.circular(99),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 12, color: color),
          const SizedBox(width: 4),
          Text(text,
              style: TextStyle(
                color: color,
                fontSize: 10.5,
                fontWeight: FontWeight.w700,
              )),
        ],
      ),
    );
  }
}

class _HeroProgress extends StatelessWidget {
  final int activeIndex;

  const _HeroProgress({required this.activeIndex});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: List.generate(5, (index) {
        final color = index < activeIndex
            ? AppColors.goldLight
            : index == activeIndex
                ? Colors.white
                : Colors.white.withOpacity(0.18);
        return Expanded(
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 420),
            curve: Curves.easeOutCubic,
            height: index == activeIndex ? 5 : 4,
            margin: EdgeInsetsDirectional.only(
              end: index == 4 ? 0 : 5,
            ),
            decoration: BoxDecoration(
              color: color,
              borderRadius: BorderRadius.circular(99),
              boxShadow: index == activeIndex
                  ? [
                      BoxShadow(
                        color: Colors.white.withOpacity(0.35),
                        blurRadius: 9,
                      ),
                    ]
                  : null,
            ),
          ),
        );
      }),
    );
  }
}

class _HeroMetric extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;

  const _HeroMetric({
    required this.icon,
    required this.label,
    required this.value,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 14, color: AppColors.goldLight),
        const SizedBox(width: 5),
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(label,
                style: TextStyle(
                  color: Colors.white.withOpacity(0.60),
                  fontSize: 10,
                )),
            Text(value,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                )),
          ],
        ),
      ],
    );
  }
}

// ------------------------------------------------------------------- map

Path _routePath(Size size) {
  return Path()
    ..moveTo(size.width * 0.80, size.height * 0.27)
    ..cubicTo(
      size.width * 0.68,
      size.height * 0.12,
      size.width * 0.64,
      size.height * 0.60,
      size.width * 0.49,
      size.height * 0.53,
    )
    ..cubicTo(
      size.width * 0.34,
      size.height * 0.46,
      size.width * 0.32,
      size.height * 0.79,
      size.width * 0.20,
      size.height * 0.79,
    );
}

class _LiveMap extends StatelessWidget {
  final String status;
  final Animation<double> animation;

  const _LiveMap({required this.status, required this.animation});

  @override
  Widget build(BuildContext context) {
    final target = _progressFor(status);
    return Container(
      height: 188,
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: AppColors.ice,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: AppColors.iceDeep),
        boxShadow: AppShadows.card,
      ),
      child: TweenAnimationBuilder<double>(
        tween: Tween<double>(begin: 0, end: target),
        duration: const Duration(milliseconds: 1100),
        curve: Curves.easeOutCubic,
        builder: (context, value, _) {
          return LayoutBuilder(
            builder: (context, constraints) {
              final size = Size(constraints.maxWidth, constraints.maxHeight);
              final metric = _routePath(size).computeMetrics().first;
              final tangent = metric.getTangentForOffset(
                metric.length * value,
              );
              final point = tangent?.position ??
                  Offset(size.width * 0.8, size.height * 0.27);
              return AnimatedBuilder(
                animation: animation,
                builder: (context, _) {
                  final bob = math.sin(animation.value * math.pi * 2) * 1.6;
                  return Stack(
                    children: [
                      Positioned.fill(
                        child: CustomPaint(
                          painter: _MapPainter(
                            showRoute: true,
                          ),
                        ),
                      ),
                      const Positioned(
                        top: 22,
                        right: 24,
                        child: _MapPin(
                          icon: Icons.local_pharmacy_rounded,
                          label: 'الصيدلية',
                          color: AppColors.primary,
                        ),
                      ),
                      const Positioned(
                        bottom: 20,
                        left: 22,
                        child: _MapPin(
                          icon: Icons.home_rounded,
                          label: 'المنزل',
                          color: AppColors.successText,
                        ),
                      ),
                      Positioned(
                        left: point.dx - 21,
                        top: point.dy - 21 + bob,
                        child: _CourierMarker(
                          delivered: status == 'delivered',
                        ),
                      ),
                      Positioned(
                        top: 12,
                        left: 12,
                        child: _MapStatusPill(status: status),
                      ),
                    ],
                  );
                },
              );
            },
          );
        },
      ),
    );
  }

  double _progressFor(String status) {
    switch (status) {
      case 'pending':
        return 0.06;
      case 'confirmed':
        return 0.18;
      case 'preparing':
        return 0.36;
      case 'shipped':
        return 0.72;
      case 'delivered':
        return 1;
      case 'cancelled':
        return 0.06;
      default:
        return 0.2;
    }
  }
}

class _CourierMarker extends StatelessWidget {
  final bool delivered;

  const _CourierMarker({required this.delivered});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 42,
      height: 42,
      decoration: BoxDecoration(
        color: delivered ? AppColors.success : AppColors.coralText,
        shape: BoxShape.circle,
        border: Border.all(color: Colors.white, width: 3),
        boxShadow: [
          BoxShadow(
            color: (delivered ? AppColors.success : AppColors.coral)
                .withOpacity(0.38),
            blurRadius: 14,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Icon(
        delivered ? Icons.check_rounded : Icons.delivery_dining_rounded,
        color: Colors.white,
        size: 22,
      ),
    );
  }
}

class _MapPin extends StatelessWidget {
  final IconData icon;
  final String label;
  final Color color;

  const _MapPin({
    required this.icon,
    required this.label,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Container(
          width: 38,
          height: 38,
          decoration: BoxDecoration(
            color: Colors.white,
            shape: BoxShape.circle,
            border: Border.all(color: color, width: 2),
            boxShadow: AppShadows.card,
          ),
          child: Icon(icon, color: color, size: 19),
        ),
        const SizedBox(height: 3),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
          decoration: BoxDecoration(
            color: Colors.white.withOpacity(0.92),
            borderRadius: BorderRadius.circular(6),
          ),
          child: Text(label,
              style: const TextStyle(
                fontSize: 10,
                fontWeight: FontWeight.w700,
                color: AppColors.ink,
              )),
        ),
      ],
    );
  }
}

class _MapStatusPill extends StatelessWidget {
  final String status;

  const _MapStatusPill({required this.status});

  @override
  Widget build(BuildContext context) {
    final (icon, text, color) = switch (status) {
      'delivered' => (
          Icons.check_circle_rounded,
          'وصل الطلب',
          AppColors.successText
        ),
      'shipped' => (
          Icons.navigation_rounded,
          'المندوب في الطريق',
          AppColors.coralText
        ),
      'cancelled' => (Icons.cancel_rounded, 'طلب ملغي', AppColors.dangerText),
      _ => (Icons.storefront_rounded, 'قيد التحضير', AppColors.primaryDark),
    };
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 6),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.94),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: AppColors.line),
        boxShadow: AppShadows.card,
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 14, color: color),
          const SizedBox(width: 5),
          Text(text,
              style: TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w700,
                color: color,
              )),
        ],
      ),
    );
  }
}

class _MapPainter extends CustomPainter {
  final bool showRoute;

  _MapPainter({this.showRoute = true});

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;

    final background = Paint()
      ..shader = const LinearGradient(
        begin: Alignment.topRight,
        end: Alignment.bottomLeft,
        colors: [Color(0xFFF7FBFF), Color(0xFFE6F2FC)],
      ).createShader(rect);
    canvas.drawRect(rect, background);

    final grid = Paint()
      ..color = AppColors.primary.withOpacity(0.055)
      ..strokeWidth = 1;
    for (double x = 0; x < size.width; x += 26) {
      canvas.drawLine(Offset(x, 0), Offset(x, size.height), grid);
    }
    for (double y = 0; y < size.height; y += 26) {
      canvas.drawLine(Offset(0, y), Offset(size.width, y), grid);
    }

    final blockPaint = Paint()..color = Colors.white.withOpacity(0.62);
    final blocks = <Rect>[
      Rect.fromLTWH(size.width * 0.06, size.height * 0.10, size.width * 0.20,
          size.height * 0.20),
      Rect.fromLTWH(size.width * 0.34, size.height * 0.06, size.width * 0.18,
          size.height * 0.16),
      Rect.fromLTWH(size.width * 0.63, size.height * 0.10, size.width * 0.22,
          size.height * 0.14),
      Rect.fromLTWH(size.width * 0.10, size.height * 0.48, size.width * 0.18,
          size.height * 0.18),
      Rect.fromLTWH(size.width * 0.46, size.height * 0.68, size.width * 0.20,
          size.height * 0.16),
      Rect.fromLTWH(size.width * 0.72, size.height * 0.58, size.width * 0.20,
          size.height * 0.18),
    ];
    for (final block in blocks) {
      canvas.drawRRect(
        RRect.fromRectAndRadius(block, const Radius.circular(8)),
        blockPaint,
      );
    }

    final roadPaint = Paint()
      ..color = Colors.white
      ..strokeWidth = 13
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;
    final roadEdge = Paint()
      ..color = AppColors.iceDeep.withOpacity(0.8)
      ..strokeWidth = 15
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;

    final road = Path()
      ..moveTo(0, size.height * 0.38)
      ..cubicTo(size.width * 0.28, size.height * 0.30, size.width * 0.58,
          size.height * 0.46, size.width, size.height * 0.36);
    canvas.drawPath(road, roadEdge);
    canvas.drawPath(road, roadPaint);

    final road2 = Path()
      ..moveTo(size.width * 0.62, 0)
      ..cubicTo(size.width * 0.56, size.height * 0.35, size.width * 0.74,
          size.height * 0.62, size.width * 0.66, size.height);
    canvas.drawPath(road2, roadEdge);
    canvas.drawPath(road2, roadPaint);

    if (!showRoute) return;
    final path = _routePath(size);
    final metric = path.computeMetrics().first;
    final dashPaint = Paint()
      ..color = AppColors.primary.withOpacity(0.55)
      ..strokeWidth = 3
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;
    for (double d = 0; d < metric.length; d += 15) {
      final end = math.min(d + 8, metric.length);
      canvas.drawPath(metric.extractPath(d, end), dashPaint);
    }

    final start = metric.getTangentForOffset(0)?.position;
    final end = metric.getTangentForOffset(metric.length)?.position;
    if (start != null) {
      canvas.drawCircle(
          start, 5, Paint()..color = AppColors.primary.withOpacity(0.35));
    }
    if (end != null) {
      canvas.drawCircle(
          end, 5, Paint()..color = AppColors.success.withOpacity(0.35));
    }
  }

  @override
  bool shouldRepaint(covariant _MapPainter oldDelegate) =>
      oldDelegate.showRoute != showRoute;
}

// --------------------------------------------------------------- timeline

class _Timeline extends StatelessWidget {
  final String status;
  final int activeIndex;
  final bool cancelled;

  const _Timeline({
    required this.status,
    required this.activeIndex,
    required this.cancelled,
  });

  static const _labels = [
    'تم استلام الطلب',
    'تم تأكيد الطلب',
    'قيد التجهيز',
    'في الطريق إليك',
    'تم التسليم',
  ];

  static const _icons = [
    Icons.receipt_long_rounded,
    Icons.verified_rounded,
    Icons.inventory_2_rounded,
    Icons.local_shipping_rounded,
    Icons.check_circle_rounded,
  ];

  @override
  Widget build(BuildContext context) {
    if (cancelled) {
      return AppCard(
        color: AppColors.dangerSoft,
        border: BorderSide(color: AppColors.danger.withOpacity(0.20)),
        child: Row(
          children: [
            Container(
              width: 42,
              height: 42,
              decoration: BoxDecoration(
                color: AppColors.danger,
                borderRadius: BorderRadius.circular(13),
              ),
              child: const Icon(Icons.cancel_rounded,
                  color: Colors.white, size: 22),
            ),
            const SizedBox(width: 11),
            const Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('تم إلغاء الطلب',
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                        color: AppColors.dangerText,
                      )),
                  SizedBox(height: 2),
                  Text('تواصل مع الدعم لمعرفة السبب أو إنشاء طلب جديد',
                      style: TextStyle(
                        fontSize: 12,
                        color: AppColors.gray,
                      )),
                ],
              ),
            ),
          ],
        ),
      );
    }

    return AppCard(
      child: Column(
        children: List.generate(_labels.length, (index) {
          final done = index < activeIndex;
          final current = index == activeIndex;
          final last = index == _labels.length - 1;
          final subtitle = done
              ? 'اكتملت هذه المرحلة'
              : current
                  ? (status == 'pending'
                      ? 'بانتظار تأكيد الصيدلية'
                      : status == 'delivered'
                          ? 'تم التسليم بنجاح'
                          : 'جارٍ التنفيذ الآن')
                  : 'بانتظار البدء';

          return IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Column(
                  children: [
                    _TimelineDot(
                      icon: _icons[index],
                      done: done,
                      current: current,
                    ),
                    if (!last)
                      Expanded(
                        child: AnimatedContainer(
                          duration: const Duration(milliseconds: 360),
                          width: 2.5,
                          margin: const EdgeInsets.symmetric(vertical: 4),
                          decoration: BoxDecoration(
                            color: index < activeIndex
                                ? AppColors.primary
                                : AppColors.line,
                            borderRadius: BorderRadius.circular(99),
                          ),
                        ),
                      ),
                  ],
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Padding(
                    padding: EdgeInsets.only(
                      top: 7,
                      bottom: last ? 0 : 18,
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: Text(
                                _labels[index],
                                style: TextStyle(
                                  fontSize: 13.5,
                                  fontWeight: current
                                      ? FontWeight.w800
                                      : FontWeight.w600,
                                  color: done || current
                                      ? AppColors.ink
                                      : AppColors.grayLight,
                                ),
                              ),
                            ),
                            if (current)
                              Container(
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 8, vertical: 3),
                                decoration: BoxDecoration(
                                  color: AppColors.ice,
                                  borderRadius: BorderRadius.circular(99),
                                ),
                                child: const Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    PulseDot(color: AppColors.primary, size: 6),
                                    SizedBox(width: 4),
                                    Text('الآن',
                                        style: TextStyle(
                                          fontSize: 10,
                                          fontWeight: FontWeight.w700,
                                          color: AppColors.primaryDark,
                                        )),
                                  ],
                                ),
                              ),
                          ],
                        ),
                        const SizedBox(height: 2),
                        Text(
                          subtitle,
                          style: TextStyle(
                            fontSize: 11.5,
                            color: current
                                ? AppColors.primary
                                : AppColors.grayLight,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          );
        }),
      ),
    );
  }
}

class _TimelineDot extends StatelessWidget {
  final IconData icon;
  final bool done;
  final bool current;

  const _TimelineDot({
    required this.icon,
    required this.done,
    required this.current,
  });

  @override
  Widget build(BuildContext context) {
    final filled = done || current;
    return AnimatedContainer(
      duration: const Duration(milliseconds: 360),
      curve: Curves.easeOutCubic,
      width: current ? 38 : 34,
      height: current ? 38 : 34,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: filled ? AppGradients.nightSoft : null,
        color: filled ? null : AppColors.white,
        border: Border.all(
          color: filled ? AppColors.primary : AppColors.line,
          width: 1.6,
        ),
        boxShadow: current
            ? [
                BoxShadow(
                  color: AppColors.primary.withOpacity(0.30),
                  blurRadius: 14,
                  offset: const Offset(0, 6),
                ),
              ]
            : null,
      ),
      child: Icon(
        done ? Icons.check_rounded : icon,
        size: current ? 18 : 16,
        color: filled ? Colors.white : AppColors.grayLight,
      ),
    );
  }
}

// ------------------------------------------------------------- order items

class _OrderItemsCard extends StatelessWidget {
  final Order order;
  final List<Product> products;

  const _OrderItemsCard({required this.order, required this.products});

  Product? _productFor(OrderItem item) {
    for (final product in products) {
      if (product.id == item.productId) return product;
    }
    return null;
  }

  @override
  Widget build(BuildContext context) {
    return AppCard(
      padding: const EdgeInsets.all(14),
      child: Column(
        children: [
          for (var i = 0; i < order.items.length; i++) ...[
            if (i > 0) const Divider(height: 18),
            Builder(
              builder: (context) {
                final item = order.items[i];
                final product = _productFor(item);
                return Row(
                  children: [
                    if (product != null)
                      SizedBox(
                        width: 44,
                        height: 44,
                        child: ProductImage(
                          product: product,
                          radius: BorderRadius.circular(11),
                          iconSize: 21,
                        ),
                      )
                    else
                      Container(
                        width: 44,
                        height: 44,
                        decoration: BoxDecoration(
                          color: AppColors.ice,
                          borderRadius: BorderRadius.circular(11),
                        ),
                        child: const Icon(Icons.medication_rounded,
                            color: AppColors.primary, size: 22),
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
                                fontWeight: FontWeight.w600,
                                color: AppColors.ink,
                              )),
                          const SizedBox(height: 2),
                          Text('${formatMoney(item.price)} × ${item.quantity}',
                              style: const TextStyle(
                                fontSize: 11.5,
                                color: AppColors.grayLight,
                              )),
                        ],
                      ),
                    ),
                    const SizedBox(width: 8),
                    Text(formatMoney(item.lineTotal),
                        style: const TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                          color: AppColors.primary,
                        )),
                  ],
                );
              },
            ),
          ],
        ],
      ),
    );
  }
}

class _SupportCard extends StatelessWidget {
  final VoidCallback onTap;

  const _SupportCard({required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        gradient: AppGradients.ice,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColors.iceDeep),
      ),
      child: Row(
        children: [
          Container(
            width: 46,
            height: 46,
            decoration: BoxDecoration(
              gradient: AppGradients.nightSoft,
              borderRadius: BorderRadius.circular(14),
              boxShadow: AppShadows.primary,
            ),
            child: const Icon(Icons.support_agent_rounded,
                color: Colors.white, size: 23),
          ),
          const SizedBox(width: 11),
          const Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('تحتاج مساعدة؟',
                    style: TextStyle(
                      fontSize: 13.5,
                      fontWeight: FontWeight.w700,
                      color: AppColors.primaryDark,
                    )),
                SizedBox(height: 2),
                Text('فريق الصيدلية جاهز للرد على استفساراتك',
                    style: TextStyle(
                      fontSize: 11.5,
                      height: 1.5,
                      color: AppColors.gray,
                    )),
              ],
            ),
          ),
          FilledButton(
            onPressed: onTap,
            style: FilledButton.styleFrom(
              minimumSize: const Size(0, 40),
              padding: const EdgeInsets.symmetric(horizontal: 14),
              textStyle: const TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w700,
              ),
            ),
            child: const Text('تواصل'),
          ),
        ],
      ),
    );
  }
}
