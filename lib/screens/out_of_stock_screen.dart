import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../core/app_theme.dart';
import '../models/models.dart';
import '../state/app_state.dart';
import '../widgets/app_widgets.dart';
import 'product_detail_screen.dart';
import 'product_showcase_screen.dart';

class OutOfStockScreen extends StatefulWidget {
  const OutOfStockScreen({super.key, this.product});

  final Product? product;

  @override
  State<OutOfStockScreen> createState() => _OutOfStockScreenState();
}

class _OutOfStockScreenState extends State<OutOfStockScreen> {
  bool _notified = false;

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final product = widget.product ??
        (state.products.isEmpty ? null : state.products.first);

    if (product == null) {
      return Scaffold(
        appBar: AppBar(title: const Text('المنتج غير متوفر')),
        body: const EmptyState(
          icon: Icons.inventory_2_outlined,
          title: 'المنتج غير متوفر',
          subtitle: 'لم نتمكن من العثور على تفاصيل هذا المنتج.',
        ),
      );
    }

    final alternatives = state.products
        .where((item) =>
            item.inStock &&
            item.category == product.category &&
            item.id != product.id)
        .take(4)
        .toList();

    return Scaffold(
      appBar: AppBar(title: const Text('المنتج غير متوفر')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(18, 4, 18, 26),
        children: [
          Container(
            height: 185,
            decoration: BoxDecoration(
              color: AppColors.bg,
              borderRadius: BorderRadius.circular(22),
              border: Border.all(color: AppColors.line),
            ),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(22),
              child: Stack(
                fit: StackFit.expand,
                children: [
                  ColorFiltered(
                    colorFilter: const ColorFilter.matrix([
                      0.72, 0, 0, 0, 30,
                      0, 0.72, 0, 0, 30,
                      0, 0, 0.72, 0, 30,
                      0, 0, 0, 1, 0,
                    ]),
                    child: ProductImage(
                      product: product,
                      fit: BoxFit.cover,
                      iconSize: 52,
                      radius: BorderRadius.zero,
                    ),
                  ),
                  const DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [Colors.transparent, Color(0x99000000)],
                      ),
                    ),
                  ),
                  Positioned(
                    top: 14,
                    right: 14,
                    child: Pill(
                      text: 'غير متوفر حالياً',
                      icon: Icons.remove_shopping_cart_rounded,
                      color: AppColors.danger,
                      background: AppColors.dangerSoft,
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),
          Text(product.name,
              style: const TextStyle(
                  fontSize: 19,
                  height: 1.4,
                  fontWeight: FontWeight.w700,
                  color: AppColors.ink)),
          const SizedBox(height: 5),
          Text('${product.category} • ${formatMoney(product.price)}',
              style:
                  const TextStyle(fontSize: 12, color: AppColors.gray)),
          const SizedBox(height: 18),
          AppCard(
            color: AppColors.warningSoft,
            border: const BorderSide(color: Color(0xFFF2DFAE)),
            child: const Row(
              children: [
                Icon(Icons.info_outline_rounded,
                    color: AppColors.warning, size: 21),
                SizedBox(width: 9),
                Expanded(
                  child: Text(
                    'نفدت الكمية من هذا المنتج مؤقتاً. يمكنك تفعيل التنبيه وسنخبرك فور توفره، أو اختيار بديل من نفس القسم.',
                    style: TextStyle(
                        fontSize: 11.5,
                        height: 1.65,
                        color: AppColors.warning),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          PrimaryButton(
            label: _notified ? 'تم تفعيل التنبيه ✓' : 'أعلمني عند التوفر',
            icon: _notified
                ? Icons.notifications_active_rounded
                : Icons.notifications_none_rounded,
            onPressed: _notified
                ? null
                : () {
                    setState(() => _notified = true);
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                          content: Text(
                              'سنخبرك فور توفر ${product.name} في الصيدلية')),
                    );
                  },
          ),
          const SizedBox(height: 10),
          OutlinedButton.icon(
            onPressed: () => Navigator.of(context).push(
              MaterialPageRoute(
                  builder: (_) => const ProductShowcaseScreen()),
            ),
            icon: const Icon(Icons.grid_view_rounded, size: 18),
            label: const Text('تصفح منتجات مشابهة'),
          ),
          if (alternatives.isNotEmpty) ...[
            const SizedBox(height: 24),
            const SectionHeader(title: 'بدائل متوفرة'),
            ...alternatives.map(
              (item) => Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: ProductCard(
                  product: item,
                  horizontal: true,
                  onTap: () => Navigator.of(context).pushReplacement(
                    MaterialPageRoute(
                      builder: (_) => ProductDetailScreen(product: item),
                    ),
                  ),
                  onAdd: () async {
                    await state.addToCart(item);
                    if (!context.mounted) return;
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                          content: Text('تمت إضافة ${item.name} إلى السلة')),
                    );
                  },
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}
