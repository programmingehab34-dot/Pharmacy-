import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../core/app_theme.dart';
import '../models/models.dart';
import '../state/app_state.dart';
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
    final freeThreshold = state.freeDeliveryThreshold;

    return Scaffold(
      appBar: AppBar(
        title: Text('سلة التسوق${state.cartCount > 0 ? ' (${state.cartCount})' : ''}'),
        actions: [
          if (state.cart.isNotEmpty)
            TextButton(
              onPressed: () => _confirmClear(context, state),
              child: const Text('تفريغ',
                  style:
                      TextStyle(fontSize: 12.5, color: AppColors.danger)),
            ),
          const SizedBox(width: 8),
        ],
      ),
      body: state.cart.isEmpty
          ? EmptyState(
              icon: Icons.shopping_bag_outlined,
              title: 'سلتك فارغة',
              subtitle:
                  'لم تقم بإضافة أي منتج بعد. تصفح الأقسام وأضف ما تحتاجه من أدوية ومنتجات العناية.',
              actionText: 'تسوق الآن',
              onAction: () => Navigator.of(context).push(
                MaterialPageRoute(
                    builder: (_) => const ProductShowcaseScreen()),
              ),
            )
          : ListView(
              padding: const EdgeInsets.fromLTRB(18, 4, 18, 20),
              children: [
                _CartHero(state: state, freeThreshold: freeThreshold),
                const SizedBox(height: 16),
                ...state.cart.map(
                  (item) => Padding(
                    padding: const EdgeInsets.only(bottom: 11),
                    child: _CartTile(item: item),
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
      bottomNavigationBar: state.cart.isEmpty
          ? null
          : SafeArea(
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
                          _totalRow('المجموع الفرعي',
                              formatMoney(state.cartSubtotal)),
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
                              const Text('الإجمالي',
                                  style: TextStyle(
                                      fontSize: 14.5,
                                      fontWeight: FontWeight.w800,
                                      color: AppColors.ink)),
                              const Spacer(),
                              Text(formatMoney(state.cartTotal),
                                  style: const TextStyle(
                                      fontSize: 20,
                                      fontWeight: FontWeight.w800,
                                      color: AppColors.primaryDark)),
                            ],
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 12),
                    PrimaryButton(
                      label: 'متابعة إتمام الطلب',
                      icon: Icons.arrow_back_rounded,
                      onPressed: () {
                        if (!state.isLoggedIn) {
                          Navigator.of(context).push(
                            MaterialPageRoute(
                                builder: (_) => const LoginScreen()),
                          );
                          return;
                        }
                        Navigator.of(context).push(
                          MaterialPageRoute(
                              builder: (_) => const CheckoutScreen()),
                        );
                      },
                    ),
                  ],
                ),
              ),
            ),
    );
  }

  Widget _totalRow(String label, String value, {Color? valueColor}) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 3),
      child: Row(
        children: [
          Text(label,
              style: const TextStyle(fontSize: 12.5, color: AppColors.gray)),
          const Spacer(),
          Text(value,
              style: TextStyle(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w600,
                  color: valueColor ?? AppColors.ink)),
        ],
      ),
    );
  }

  Future<void> _confirmClear(BuildContext context, AppState state) async {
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
            child: const Text('تفريغ',
                style: TextStyle(color: AppColors.danger)),
          ),
        ],
      ),
    );
    if (confirmed == true) {
      await state.clearCart();
    }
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

  const _CartTile({required this.item});

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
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
                      child: Text(item.product.name,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                              fontSize: 13.5,
                              height: 1.35,
                              fontWeight: FontWeight.w600,
                              color: AppColors.ink)),
                    ),
                    InkWell(
                      onTap: () => state.removeCartItem(item),
                      borderRadius: BorderRadius.circular(8),
                      child: const Padding(
                        padding: EdgeInsets.all(3),
                        child: Icon(Icons.delete_outline_rounded,
                            size: 18, color: AppColors.grayLight),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 3),
                Row(
                  children: [
                    Expanded(
                      child: Text(item.product.category,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                              fontSize: 12, color: AppColors.grayLight)),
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
                  children: [
                    Text(formatMoney(item.lineTotal),
                        style: const TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w700,
                            color: AppColors.primary)),
                    const Spacer(),
                    QuantityStepper(
                      small: true,
                      value: item.quantity,
                      onMinus: () => state.setCartQuantity(
                          item, item.quantity - 1),
                      onPlus: () {
                        if (item.product.stock <= 0) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text(
                                  '${item.product.name} غير متوفر حالياً، جرّب بديلاً آخر'),
                            ),
                          );
                          return;
                        }
                        if (item.quantity >= item.product.stock) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text(
                                  'الكمية المتاحة من ${item.product.name} هي ${item.product.stock} فقط'),
                            ),
                          );
                          return;
                        }
                        state.setCartQuantity(item, item.quantity + 1);
                      },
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
