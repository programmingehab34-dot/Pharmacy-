import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../core/app_theme.dart';
import '../models/models.dart';
import '../state/app_state.dart';
import '../widgets/app_widgets.dart';
import '../widgets/visuals.dart';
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
        .take(6)
        .toList();

    return Scaffold(
      appBar: AppBar(title: const Text('المنتج غير متوفر')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(18, 4, 18, 26),
        children: [
          _OutOfStockHero(product: product),
          const SizedBox(height: 16),
          Container(
            padding: const EdgeInsets.all(13),
            decoration: BoxDecoration(
              gradient: AppGradients.coral,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: AppColors.coral.withOpacity(0.18)),
            ),
            child: const Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(Icons.info_outline_rounded,
                    color: AppColors.coralText, size: 20),
                SizedBox(width: 9),
                Expanded(
                  child: Text(
                    'نفدت الكمية من هذا المنتج مؤقتاً. يمكنك تفعيل التنبيه لنخبرك فور توفره، أو اختيار بديل متوفر من نفس القسم.',
                    style: TextStyle(
                      fontSize: 11.5,
                      height: 1.7,
                      color: AppColors.gray,
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          _NotifyCard(
            product: product,
            notified: _notified,
            onNotify: () {
              setState(() => _notified = true);
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content:
                      Text('سنخبرك فور توفر ${product.name} في الصيدلية'),
                ),
              );
            },
          ),
          if (_notified) ...[
            const SizedBox(height: 12),
            const StatusBanner(
              icon: Icons.notifications_active_rounded,
              message: 'تم تفعيل التنبيه. سنرسل لك إشعاراً فور توفر المنتج.',
              color: AppColors.successText,
              background: AppColors.successSoft,
            ),
          ],
          const SizedBox(height: 24),
          SectionHeader(
            title: 'بدائل متوفرة',
            actionText: alternatives.isEmpty ? null : 'عرض الكل',
            onAction: alternatives.isEmpty
                ? null
                : () => Navigator.of(context).push(
                      MaterialPageRoute(
                        builder: (_) => ProductShowcaseScreen(
                            category: product.category),
                      ),
                    ),
          ),
          if (alternatives.isEmpty)
            AppCard(
              color: AppColors.ice.withOpacity(0.45),
              child: Column(
                children: [
                  Container(
                    width: 54,
                    height: 54,
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: AppColors.iceDeep),
                    ),
                    child: const Icon(Icons.search_off_rounded,
                        color: AppColors.primary, size: 26),
                  ),
                  const SizedBox(height: 10),
                  const Text(
                    'لا توجد بدائل في نفس القسم حالياً',
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                      color: AppColors.ink,
                    ),
                  ),
                  const SizedBox(height: 4),
                  const Text(
                    'يمكنك تصفح كل المنتجات المتوفرة واختيار ما يناسبك.',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 11.5,
                      height: 1.6,
                      color: AppColors.gray,
                    ),
                  ),
                  const SizedBox(height: 12),
                  PrimaryButton(
                    label: 'تصفح كل المنتجات',
                    icon: Icons.grid_view_rounded,
                    onPressed: () => Navigator.of(context).push(
                      MaterialPageRoute(
                          builder: (_) => const ProductShowcaseScreen()),
                    ),
                  ),
                ],
              ),
            )
          else
            GridView.builder(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: alternatives.length,
              gridDelegate:
                  const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 2,
                crossAxisSpacing: 12,
                mainAxisSpacing: 12,
                childAspectRatio: 0.68,
              ),
              itemBuilder: (context, index) {
                final item = alternatives[index];
                return ProductCard(
                  product: item,
                  onTap: () => Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (_) => ProductDetailScreen(product: item),
                    ),
                  ),
                  onAdd: () async {
                    final ok = await state.addToCart(item);
                    if (!context.mounted) return;
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text(
                          ok
                              ? 'تمت إضافة ${item.name} إلى السلة'
                              : (state.lastError ??
                                  'تعذر إضافة المنتج، حاول مرة أخرى'),
                        ),
                      ),
                    );
                  },
                );
              },
            ),
          const SizedBox(height: 20),
          OutlinedButton.icon(
            onPressed: () => Navigator.of(context).push(
              MaterialPageRoute(
                  builder: (_) => const ProductShowcaseScreen()),
            ),
            icon: const Icon(Icons.grid_view_rounded, size: 18),
            label: const Text('تصفح منتجات مشابهة'),
          ),
        ],
      ),
    );
  }
}

class _OutOfStockHero extends StatelessWidget {
  final Product product;

  const _OutOfStockHero({required this.product});

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 200,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(24),
        boxShadow: AppShadows.card,
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(24),
        child: Stack(
          fit: StackFit.expand,
          children: [
            ColorFiltered(
              colorFilter: const ColorFilter.matrix([
                0.74, 0, 0, 0, 24, //
                0, 0.74, 0, 0, 24, //
                0, 0, 0.74, 0, 24, //
                0, 0, 0, 1, 0, //
              ]),
              child: ProductImage(
                product: product,
                fit: BoxFit.cover,
                iconSize: 54,
                radius: BorderRadius.zero,
              ),
            ),
            const DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [Color(0x1A000000), Color(0xD904182A)],
                ),
              ),
            ),
            Positioned(
              top: 14,
              right: 14,
              child: Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
                decoration: BoxDecoration(
                  color: AppColors.dangerSoft,
                  borderRadius: BorderRadius.circular(99),
                  border: Border.all(
                      color: AppColors.danger.withOpacity(0.22)),
                ),
                child: const Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.remove_shopping_cart_rounded,
                        size: 13, color: AppColors.dangerText),
                    SizedBox(width: 4),
                    Text(
                      'غير متوفر حالياً',
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                        color: AppColors.dangerText,
                      ),
                    ),
                  ],
                ),
              ),
            ),
            Positioned(
              left: 16,
              right: 16,
              bottom: 15,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    product.name,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 18,
                      height: 1.35,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          product.category,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            color: Colors.white.withOpacity(0.72),
                            fontSize: 11.5,
                          ),
                        ),
                      ),
                      Text(
                        formatMoney(product.price),
                        style: const TextStyle(
                          color: AppColors.goldLight,
                          fontSize: 15,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _NotifyCard extends StatelessWidget {
  final Product product;
  final bool notified;
  final VoidCallback onNotify;

  const _NotifyCard({
    required this.product,
    required this.notified,
    required this.onNotify,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppColors.line),
        boxShadow: AppShadows.card,
      ),
      child: Row(
        children: [
          Container(
            width: 46,
            height: 46,
            decoration: const BoxDecoration(
              gradient: AppGradients.nightSoft,
              borderRadius: BorderRadius.all(Radius.circular(14)),
              boxShadow: AppShadows.primary,
            ),
            child: Icon(
              notified
                  ? Icons.notifications_active_rounded
                  : Icons.notifications_none_rounded,
              color: Colors.white,
              size: 23,
            ),
          ),
          const SizedBox(width: 11),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  notified ? 'التنبيه مفعّل' : 'أعلمني عند التوفر',
                  style: const TextStyle(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w800,
                    color: AppColors.ink,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  notified
                      ? 'سنرسل لك إشعاراً فور توفر المنتج.'
                      : 'سنخبرك فور وصوله إلى الصيدلية.',
                  style: const TextStyle(
                    fontSize: 11.5,
                    height: 1.5,
                    color: AppColors.gray,
                  ),
                ),
              ],
            ),
          ),
          FilledButton(
            onPressed: notified ? null : onNotify,
            style: FilledButton.styleFrom(
              minimumSize: const Size(0, 40),
              padding: const EdgeInsets.symmetric(horizontal: 14),
              textStyle: const TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w700,
              ),
            ),
            child: Text(notified ? 'مفعّل' : 'تنبيه'),
          ),
        ],
      ),
    );
  }
}
