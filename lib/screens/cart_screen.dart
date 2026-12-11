import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../core/app_theme.dart';
import '../models/models.dart';
import '../state/app_state.dart';
import '../widgets/app_feedback.dart';
import '../widgets/app_widgets.dart';
import '../widgets/visuals.dart';
import 'checkout_screen.dart';
import 'login_screen.dart';
import 'product_showcase_screen.dart';

class CartScreen extends StatelessWidget {
  const CartScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();

    return Scaffold(
      appBar: AppBar(
        title: Text(
            'سلة التسوق${state.cartCount > 0 ? ' (${state.cartCount})' : ''}'),
        actions: [
          if (state.cart.isNotEmpty)
            TextButton(
              onPressed: () => _confirmClearCart(context, state),
              child: const Text(
                'تفريغ',
                style: TextStyle(fontSize: 12.5, color: AppColors.danger),
              ),
            ),
          const SizedBox(width: 8),
        ],
      ),
      body: const CartView(),
    );
  }
}

/// جسم السلة القابل لإعادة الاستخدام داخل شاشة مستقلة أو داخل تبويب "طلباتي".
class CartView extends StatelessWidget {
  final bool embedded;

  const CartView({super.key, this.embedded = false});

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    if (state.cart.isEmpty) {
      return EmptyState(
        icon: Icons.shopping_cart_rounded,
        title: 'سلتك فارغة',
        subtitle:
            'لم تقم بإضافة أي منتج بعد. تصفح الأقسام وأضف ما تحتاجه من أدوية ومنتجات العناية.',
        actionText: 'تسوق الآن',
        onAction: () => Navigator.of(context).push(
          MaterialPageRoute(builder: (_) => const ProductShowcaseScreen()),
        ),
      );
    }

    return Column(
      children: [
        Expanded(
          child: RefreshIndicator(
            onRefresh: () => _refreshCart(context, state),
            child: ListView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.fromLTRB(18, 4, 18, 20),
              children: [
                if (embedded) ...[
                  _EmbeddedCartHeader(state: state),
                  const SizedBox(height: 12),
                ],
                if (state.lastError != null) ...[
                  StatusBanner(
                    message:
                        'تعذر تحديث بيانات السلة. تحقق من اتصالك ثم حاول مجدداً.',
                    actionLabel: 'تحديث',
                    onAction: () => _refreshCart(context, state),
                  ),
                  const SizedBox(height: 12),
                ],
                _CartHero(
                  state: state,
                  freeThreshold: state.freeDeliveryThreshold,
                ),
                const SizedBox(height: 16),
                ...state.cart.map(
                  (item) => Padding(
                    padding: const EdgeInsets.only(bottom: 11),
                    child: _CartTile(
                      item: item,
                      state: state,
                      hostContext: context,
                    ),
                  ),
                ),
                const SizedBox(height: 4),
                TextButton.icon(
                  onPressed: () => Navigator.of(context).push(
                    MaterialPageRoute(
                        builder: (_) => const ProductShowcaseScreen()),
                  ),
                  icon: const Icon(Icons.add_rounded, size: 18),
                  label: const Text('أضف منتجات أخرى'),
                ),
              ],
            ),
          ),
        ),
        _CartSummary(state: state),
      ],
    );
  }
}

Future<void> _refreshCart(BuildContext context, AppState state) async {
  final ok = await state.refreshCart();
  if (!context.mounted) return;
  if (ok) {
    AppFeedback.success(context, 'تم تحديث السلة');
  } else {
    AppFeedback.error(
      context,
      state.lastError ?? 'تعذر تحديث السلة، حاول مرة أخرى',
    );
  }
}

class _EmbeddedCartHeader extends StatelessWidget {
  final AppState state;

  const _EmbeddedCartHeader({required this.state});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Container(
          width: 38,
          height: 38,
          decoration: BoxDecoration(
            color: AppColors.ice,
            borderRadius: BorderRadius.circular(12),
          ),
          child: const Icon(Icons.shopping_bag_rounded,
              size: 20, color: AppColors.primary),
        ),
        const SizedBox(width: 9),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'سلة التسوق',
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w800,
                  color: AppColors.ink,
                ),
              ),
              Text(
                '${state.cartCount} قطعة • ${state.cart.length} منتج',
                style: const TextStyle(
                  fontSize: 11.5,
                  color: AppColors.grayLight,
                ),
              ),
            ],
          ),
        ),
        TextButton.icon(
          onPressed: () => _confirmClearCart(context, state),
          icon: const Icon(Icons.delete_sweep_outlined, size: 17),
          label: const Text('تفريغ'),
          style: TextButton.styleFrom(
            foregroundColor: AppColors.danger,
            textStyle: const TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
      ],
    );
  }
}

class _CartSummary extends StatelessWidget {
  final AppState state;

  const _CartSummary({required this.state});

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      top: false,
      child: Container(
        padding: const EdgeInsets.fromLTRB(18, 12, 18, 12),
        decoration: BoxDecoration(
          color: Colors.white,
          border: const Border(top: BorderSide(color: AppColors.line)),
          boxShadow: [
            BoxShadow(
              color: AppColors.navy.withOpacity(0.06),
              blurRadius: 22,
              offset: const Offset(0, -6),
            ),
          ],
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              children: [
                const Icon(Icons.verified_user_rounded,
                    size: 16, color: AppColors.successText),
                const SizedBox(width: 6),
                const Text(
                  'الدفع عند الاستلام',
                  style: TextStyle(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w700,
                    color: AppColors.successText,
                  ),
                ),
                const Spacer(),
                Text(
                  'بدون رسوم خفية',
                  style: TextStyle(
                    fontSize: 10.5,
                    color: AppColors.gray.withOpacity(0.9),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            Container(
              padding: const EdgeInsets.fromLTRB(12, 9, 12, 10),
              decoration: BoxDecoration(
                color: AppColors.ice.withOpacity(0.55),
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: AppColors.iceDeep),
              ),
              child: Column(
                children: [
                  _totalRow(
                    'المجموع الفرعي',
                    formatMoney(state.cartSubtotal),
                  ),
                  _totalRow(
                    'التوصيل',
                    state.deliveryFee == 0
                        ? 'مجاني'
                        : formatMoney(state.deliveryFee),
                    valueColor: state.deliveryFee == 0
                        ? AppColors.successText
                        : null,
                  ),
                  const Padding(
                    padding: EdgeInsets.symmetric(vertical: 6),
                    child: Divider(height: 1),
                  ),
                  Row(
                    children: [
                      const Text(
                        'الإجمالي',
                        style: TextStyle(
                          fontSize: 14.5,
                          fontWeight: FontWeight.w800,
                          color: AppColors.ink,
                        ),
                      ),
                      const Spacer(),
                      Text(
                        formatMoney(state.cartTotal),
                        style: const TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.w800,
                          color: AppColors.primaryDark,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),
            PrimaryButton(
              label: 'متابعة إتمام الطلب',
              icon: Icons.arrow_back_rounded,
              onPressed: () => _startCheckout(context, state),
            ),
          ],
        ),
      ),
    );
  }

  Widget _totalRow(String label, String value, {Color? valueColor}) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 3),
      child: Row(
        children: [
          Text(
            label,
            style: const TextStyle(fontSize: 12.5, color: AppColors.gray),
          ),
          const Spacer(),
          Text(
            value,
            style: TextStyle(
              fontSize: 12.5,
              fontWeight: FontWeight.w600,
              color: valueColor ?? AppColors.ink,
            ),
          ),
        ],
      ),
    );
  }
}

void _startCheckout(BuildContext context, AppState state) {
  if (!state.isLoggedIn) {
    AppFeedback.info(context, 'سجّل الدخول أولاً لإتمام الطلب');
    Navigator.of(context).push(
      MaterialPageRoute(builder: (_) => const LoginScreen()),
    );
    return;
  }
  Navigator.of(context).push(
    MaterialPageRoute(builder: (_) => const CheckoutScreen()),
  );
}

Future<void> _confirmClearCart(BuildContext context, AppState state) async {
  final confirmed = await showDialog<bool>(
    context: context,
    builder: (dialogContext) => AlertDialog(
      title: const Text('تفريغ السلة'),
      content: const Text('هل تريد إزالة كل المنتجات من السلة؟'),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(dialogContext).pop(false),
          child: const Text('إلغاء'),
        ),
        TextButton(
          onPressed: () => Navigator.of(dialogContext).pop(true),
          child: const Text(
            'تفريغ',
            style: TextStyle(color: AppColors.danger),
          ),
        ),
      ],
    ),
  );
  if (confirmed != true) return;

  final ok = await state.clearCart();
  if (!context.mounted) return;
  if (ok) {
    AppFeedback.success(context, 'تم تفريغ السلة');
  } else {
    AppFeedback.error(
      context,
      state.lastError ?? 'تعذر تفريغ السلة، حاول مرة أخرى',
    );
  }
}

class _CartHero extends StatelessWidget {
  final AppState state;
  final double freeThreshold;

  const _CartHero({required this.state, required this.freeThreshold});

  @override
  Widget build(BuildContext context) {
    final subtotal = state.cartSubtotal;
    final hasThreshold = freeThreshold > 0;
    final free = hasThreshold && subtotal >= freeThreshold;
    final remaining = hasThreshold
        ? (freeThreshold - subtotal).clamp(0.0, freeThreshold).toDouble()
        : 0.0;
    final progress = hasThreshold
        ? (subtotal / freeThreshold).clamp(0.0, 1.0).toDouble()
        : 1.0;

    return Container(
      padding: const EdgeInsets.all(17),
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        gradient: AppGradients.night,
        borderRadius: BorderRadius.circular(24),
        boxShadow: AppShadows.floating,
      ),
      child: Stack(
        children: [
          Positioned(
            top: -52,
            left: -34,
            child: GlowOrb(size: 150, opacity: 0.08),
          ),
          Positioned(
            bottom: -60,
            right: -26,
            child: GlowOrb(
              size: 145,
              color: AppColors.gold,
              opacity: 0.14,
            ),
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    width: 46,
                    height: 46,
                    decoration: BoxDecoration(
                      color: Colors.white.withOpacity(0.12),
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(
                          color: Colors.white.withOpacity(0.16)),
                    ),
                    child: const Icon(Icons.shopping_bag_rounded,
                        color: Colors.white, size: 23),
                  ),
                  const SizedBox(width: 11),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'سلتك جاهزة',
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 16,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          '${state.cartCount} قطعة • ${state.cart.length} منتج',
                          style: TextStyle(
                            color: Colors.white.withOpacity(0.70),
                            fontSize: 11.5,
                          ),
                        ),
                      ],
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 9, vertical: 6),
                    decoration: BoxDecoration(
                      color: Colors.white.withOpacity(0.11),
                      borderRadius: BorderRadius.circular(99),
                      border: Border.all(
                          color: Colors.white.withOpacity(0.14)),
                    ),
                    child: const Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(Icons.payments_rounded,
                            size: 13, color: AppColors.goldLight),
                        SizedBox(width: 4),
                        Text(
                          'عند الاستلام',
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
              if (hasThreshold) ...[
                Row(
                  children: [
                    Icon(
                      free
                          ? Icons.check_circle_rounded
                          : Icons.local_shipping_rounded,
                      size: 15,
                      color: free ? AppColors.success : AppColors.goldLight,
                    ),
                    const SizedBox(width: 6),
                    Text(
                      free ? 'توصيل مجاني مفعّل' : 'التوصيل المجاني',
                      style: TextStyle(
                        color: Colors.white.withOpacity(0.78),
                        fontSize: 11.5,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const Spacer(),
                    Text(
                      free ? '🎉' : 'باقي ${formatMoney(remaining)}',
                      style: TextStyle(
                        color: free
                            ? AppColors.success
                            : AppColors.goldLight,
                        fontSize: 11.5,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 7),
                ClipRRect(
                  borderRadius: BorderRadius.circular(99),
                  child: SizedBox(
                    height: 7,
                    child: LayoutBuilder(
                      builder: (context, constraints) => Stack(
                        children: [
                          Positioned.fill(
                            child: ColoredBox(
                              color: Colors.white.withOpacity(0.12),
                            ),
                          ),
                          Positioned(
                            top: 0,
                            bottom: 0,
                            right: 0,
                            width: constraints.maxWidth * progress,
                            child: Container(
                              decoration: const BoxDecoration(
                                gradient: LinearGradient(
                                  colors: [
                                    AppColors.goldLight,
                                    AppColors.gold,
                                  ],
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ] else
                Row(
                  children: [
                    const Icon(Icons.bolt_rounded,
                        size: 15, color: AppColors.goldLight),
                    const SizedBox(width: 5),
                    Text(
                      'توصيل سريع من صيدلية العلا',
                      style: TextStyle(
                        color: Colors.white.withOpacity(0.72),
                        fontSize: 11.5,
                      ),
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

class _CartTile extends StatelessWidget {
  final CartItem item;
  final AppState state;
  final BuildContext hostContext;

  const _CartTile({
    required this.item,
    required this.state,
    required this.hostContext,
  });

  @override
  Widget build(BuildContext context) {
    return AppCard(
      padding: const EdgeInsets.all(11),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 74,
            height: 74,
            child: ProductImage(
              product: item.product,
              radius: BorderRadius.circular(13),
              iconSize: 33,
            ),
          ),
          const SizedBox(width: 11),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: Text(
                        item.product.name,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 13.5,
                          height: 1.35,
                          fontWeight: FontWeight.w600,
                          color: AppColors.ink,
                        ),
                      ),
                    ),
                    Tooltip(
                      message: 'إزالة من السلة',
                      child: InkWell(
                        onTap: () =>
                            _removeCartItem(hostContext, state, item),
                        borderRadius: BorderRadius.circular(8),
                        child: const Padding(
                          padding: EdgeInsets.all(3),
                          child: Icon(
                            Icons.delete_outline_rounded,
                            size: 18,
                            color: AppColors.grayLight,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 3),
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        item.product.category,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 12,
                          color: AppColors.grayLight,
                        ),
                      ),
                    ),
                    if (item.product.stock > 0 &&
                        item.quantity > item.product.stock)
                      Text(
                        'المتاح ${item.product.stock} فقط',
                        style: const TextStyle(
                          fontSize: 10.5,
                          fontWeight: FontWeight.w700,
                          color: AppColors.dangerText,
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 8),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            formatMoney(item.lineTotal),
                            style: const TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w700,
                              color: AppColors.primary,
                            ),
                          ),
                          Text(
                            'سعر القطعة ${formatMoney(item.product.price)}',
                            style: const TextStyle(
                              fontSize: 10.5,
                              color: AppColors.grayLight,
                            ),
                          ),
                        ],
                      ),
                    ),
                    QuantityStepper(
                      small: true,
                      value: item.quantity,
                      onMinus: () =>
                          _decrementCartItem(hostContext, state, item),
                      onPlus: () =>
                          _incrementCartItem(hostContext, state, item),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

Future<void> _incrementCartItem(
  BuildContext context,
  AppState state,
  CartItem item,
) async {
  if (item.product.stock <= 0) {
    AppFeedback.warning(
      context,
      '${item.product.name} غير متوفر حالياً، جرّب بديلاً آخر',
    );
    return;
  }
  if (item.quantity >= item.product.stock) {
    AppFeedback.warning(
      context,
      'الكمية المتاحة من ${item.product.name} هي ${item.product.stock} فقط',
    );
    return;
  }

  final ok = await state.setCartQuantity(item, item.quantity + 1);
  if (!context.mounted) return;
  if (!ok) {
    AppFeedback.error(
      context,
      state.lastError ?? 'تعذر تحديث الكمية، حاول مرة أخرى',
    );
  }
}

Future<void> _decrementCartItem(
  BuildContext context,
  AppState state,
  CartItem item,
) async {
  final next = item.quantity - 1;
  final ok = await state.setCartQuantity(item, next);
  if (!context.mounted) return;
  if (!ok) {
    AppFeedback.error(
      context,
      state.lastError ?? 'تعذر تحديث الكمية، حاول مرة أخرى',
    );
    return;
  }
  if (next <= 0) {
    AppFeedback.info(
      context,
      'أُزيل ${item.product.name} من السلة',
      actionLabel: 'تراجع',
      onAction: () => _restoreCartItem(context, state, item),
    );
  }
}

Future<void> _removeCartItem(
  BuildContext context,
  AppState state,
  CartItem item,
) async {
  final ok = await state.removeCartItem(item);
  if (!context.mounted) return;
  if (!ok) {
    AppFeedback.error(
      context,
      state.lastError ?? 'تعذر حذف المنتج، حاول مرة أخرى',
    );
    return;
  }
  AppFeedback.info(
    context,
    'أُزيل ${item.product.name} من السلة',
    actionLabel: 'تراجع',
    onAction: () => _restoreCartItem(context, state, item),
  );
}

Future<void> _restoreCartItem(
  BuildContext context,
  AppState state,
  CartItem item,
) async {
  final ok = await state.addToCart(item.product, quantity: item.quantity);
  if (!context.mounted) return;
  if (ok) {
    AppFeedback.success(context, 'تمت استعادة ${item.product.name} إلى السلة');
  } else {
    AppFeedback.error(
      context,
      state.lastError ?? 'تعذر استعادة المنتج، حاول مرة أخرى',
    );
  }
}
