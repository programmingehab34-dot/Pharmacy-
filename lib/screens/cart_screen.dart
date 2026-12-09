import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../core/app_theme.dart';
import '../models/models.dart';
import '../state/app_state.dart';
import '../widgets/app_widgets.dart';
import 'checkout_screen.dart';
import 'login_screen.dart';
import 'product_showcase_screen.dart';

class CartScreen extends StatelessWidget {
  const CartScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final freeThreshold = state.freeDeliveryThreshold;
    final showFreeDeliveryHint = freeThreshold > 0 &&
        state.deliveryFee > 0 &&
        state.cartSubtotal < freeThreshold;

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
                if (showFreeDeliveryHint)
                  Container(
                    margin: const EdgeInsets.only(bottom: 14),
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: AppColors.warningSoft,
                      borderRadius: BorderRadius.circular(13),
                      border: Border.all(color: const Color(0xFFF2DFAE)),
                    ),
                    child: Row(
                      children: [
                        const Icon(Icons.local_shipping_rounded,
                            size: 20, color: AppColors.warning),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            'أضف بقيمة ${formatMoney(freeThreshold - state.cartSubtotal)} للحصول على توصيل مجاني',
                            style: const TextStyle(
                                fontSize: 11.5, color: AppColors.warning),
                          ),
                        ),
                      ],
                    ),
                  ),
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
                padding: const EdgeInsets.fromLTRB(18, 14, 18, 12),
                decoration: const BoxDecoration(
                  color: Colors.white,
                  border: Border(top: BorderSide(color: AppColors.line)),
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    _totalRow('المجموع الفرعي', formatMoney(state.cartSubtotal)),
                    _totalRow(
                      'التوصيل',
                      state.deliveryFee == 0
                          ? 'مجاني'
                          : formatMoney(state.deliveryFee),
                      valueColor: state.deliveryFee == 0
                          ? AppColors.success
                          : null,
                    ),
                    const Padding(
                      padding: EdgeInsets.symmetric(vertical: 8),
                      child: Divider(),
                    ),
                    Row(
                      children: [
                        const Text('الإجمالي',
                            style: TextStyle(
                                fontSize: 14.5,
                                fontWeight: FontWeight.w700,
                                color: AppColors.ink)),
                        const Spacer(),
                        Text(formatMoney(state.cartTotal),
                            style: const TextStyle(
                                fontSize: 19,
                                fontWeight: FontWeight.w700,
                                color: AppColors.primary)),
                      ],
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
          Container(
            width: 74,
            height: 74,
            decoration: BoxDecoration(
              color: AppColors.ice,
              borderRadius: BorderRadius.circular(13),
            ),
            child: Icon(AppCategories.iconFor(item.product.category),
                size: 33, color: AppColors.primary),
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
                Text(item.product.category,
                    style: const TextStyle(
                        fontSize: 10.5, color: AppColors.grayLight)),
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
                      onPlus: () => state.setCartQuantity(
                          item, item.quantity + 1),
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
