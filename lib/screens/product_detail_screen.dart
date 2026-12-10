import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../core/app_theme.dart';
import '../models/models.dart';
import '../state/app_state.dart';
import '../widgets/app_widgets.dart';
import 'cart_screen.dart';
import 'out_of_stock_screen.dart';
import 'product_showcase_screen.dart';
import 'upload_prescription_screen.dart';

class ProductDetailScreen extends StatefulWidget {
  const ProductDetailScreen({super.key, this.product});

  final Product? product;

  @override
  State<ProductDetailScreen> createState() => _ProductDetailScreenState();
}

class _ProductDetailScreenState extends State<ProductDetailScreen> {
  int _quantity = 1;

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final product = widget.product ??
        (state.products.isEmpty ? null : state.products.first);

    if (product == null) {
      return Scaffold(
        appBar: AppBar(title: const Text('المنتج')),
        body: const EmptyState(
          icon: Icons.medication_rounded,
          title: 'المنتج غير موجود',
          subtitle: 'لم نتمكن من العثور على هذا المنتج.',
        ),
      );
    }

    final related = state.products
        .where((item) =>
            item.category == product.category && item.id != product.id)
        .toList()
      ..sort((a, b) {
        if (a.inStock == b.inStock) return 0;
        return a.inStock ? -1 : 1;
      });
    final alternatives = related.where((item) => item.inStock).take(6).toList();

    return Scaffold(
      appBar: AppBar(
        title: const Text('تفاصيل المنتج'),
        actions: [
          IconButton(
            icon: Icon(
              state.isFavorite(product)
                  ? Icons.favorite_rounded
                  : Icons.favorite_border_rounded,
              color: state.isFavorite(product)
                  ? AppColors.coral
                  : AppColors.ink,
            ),
            onPressed: () => state.toggleFavorite(product),
          ),
          Padding(
            padding: const EdgeInsets.only(left: 14),
            child: SoftButton(
              icon: Icons.shopping_bag_outlined,
              badge: state.cartCount,
              onPressed: () => Navigator.of(context).push(
                MaterialPageRoute(builder: (_) => const CartScreen()),
              ),
            ),
          ),
          const SizedBox(width: 6),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(18, 4, 18, 24),
        children: [
          _ProductHero(product: product),
          const SizedBox(height: 18),
          Row(
            children: [
              Expanded(
                child: Text(product.name,
                    style: const TextStyle(
                        fontSize: 20,
                        height: 1.35,
                        fontWeight: FontWeight.w700,
                        color: AppColors.ink)),
              ),
              if (product.requiresPrescription)
                const Pill(
                  text: 'بوصفة طبية',
                  icon: Icons.description_rounded,
                  color: AppColors.coralText,
                  background: AppColors.coralSoft,
                ),
            ],
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              Text(product.category,
                  style: const TextStyle(
                      fontSize: 12, color: AppColors.grayLight)),
              const Spacer(),
              Pill(
                text: product.inStock ? 'متوفر' : 'غير متوفر',
                color: product.inStock
                    ? AppColors.successText
                    : AppColors.dangerText,
                background: product.inStock
                    ? AppColors.successSoft
                    : AppColors.dangerSoft,
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: _StatTile(
                  icon: Icons.star_rounded,
                  value: product.rating.toStringAsFixed(1),
                  label: 'التقييم',
                  color: AppColors.gold,
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _StatTile(
                  icon: Icons.local_fire_department_rounded,
                  value: '${product.sold}',
                  label: 'تم بيعه',
                  color: AppColors.coralText,
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _StatTile(
                  icon: Icons.inventory_2_rounded,
                  value: product.inStock ? '${product.stock}' : 'نفد',
                  label: 'المخزون',
                  color: product.inStock
                      ? AppColors.successText
                      : AppColors.dangerText,
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Text(formatMoney(product.price),
              style: const TextStyle(
                  fontSize: 24,
                  fontWeight: FontWeight.w700,
                  color: AppColors.primary)),
          const SizedBox(height: 16),
          if (!product.inStock) ...[
            _OutOfStockNotice(
              onShowAlternatives: () => Navigator.of(context).push(
                MaterialPageRoute(
                    builder: (_) => OutOfStockScreen(product: product)),
              ),
            ),
            const SizedBox(height: 14),
          ],
          AppCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('وصف المنتج',
                    style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                        color: AppColors.ink)),
                const SizedBox(height: 7),
                Text(product.description,
                    style: const TextStyle(
                        fontSize: 12.5, height: 1.7, color: AppColors.gray)),
              ],
            ),
          ),
          const SizedBox(height: 14),
          if (product.requiresPrescription)
            AppCard(
              color: AppColors.coralSoft,
              border: const BorderSide(color: Color(0xFFFFD5CA)),
              child: Row(
                children: [
                  const Icon(Icons.info_rounded,
                      color: AppColors.coral, size: 21),
                  const SizedBox(width: 9),
                  const Expanded(
                    child: Text(
                      'هذا المنتج يتطلب وصفة طبية. يمكنك رفع الروشتة وسيراجعها الصيدلاني قبل تأكيد الطلب.',
                      style: TextStyle(
                          fontSize: 12,
                          height: 1.6,
                          color: Color(0xFF8C2C17)),
                    ),
                  ),
                  TextButton(
                    onPressed: () => Navigator.of(context).push(
                      MaterialPageRoute(
                          builder: (_) => const UploadPrescriptionScreen()),
                    ),
                    child: const Text('ارفع'),
                  ),
                ],
              ),
            ),
          const SizedBox(height: 18),
          Row(
            children: [
              const Text('الكمية',
                  style: TextStyle(
                      fontSize: 13.5,
                      fontWeight: FontWeight.w600,
                      color: AppColors.ink)),
              const Spacer(),
              QuantityStepper(
                value: _quantity,
                onMinus: () {
                  if (_quantity > 1) setState(() => _quantity--);
                },
                onPlus: () {
                  if (_quantity < (product.stock <= 0 ? 1 : product.stock)) {
                    setState(() => _quantity++);
                  }
                },
              ),
            ],
          ),
          if (alternatives.isNotEmpty) ...[
            const SizedBox(height: 24),
            SectionHeader(
                title: product.inStock
                    ? 'منتجات مشابهة'
                    : 'بدائل متوفرة الآن'),
            SizedBox(
              height: 208,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                itemCount: alternatives.length,
                separatorBuilder: (_, __) => const SizedBox(width: 10),
                itemBuilder: (context, index) {
                  final item = alternatives[index];
                  return SizedBox(
                    width: 145,
                    child: _RelatedProductCard(
                      product: item,
                      onTap: () => Navigator.of(context).push(
                        MaterialPageRoute(
                          builder: (_) => ProductDetailScreen(product: item),
                        ),
                      ),
                      onAdd: () => _addRelated(context, item),
                    ),
                  );
                },
              ),
            ),
          ],
          const SizedBox(height: 10),
          TextButton.icon(
            onPressed: () => Navigator.of(context).push(
              MaterialPageRoute(
                  builder: (_) => ProductShowcaseScreen(
                      category: product.category)),
            ),
            icon: const Icon(Icons.grid_view_rounded, size: 17),
            label: const Text('عرض كل منتجات القسم'),
          ),
        ],
      ),
      bottomNavigationBar: SafeArea(
        child: Container(
          padding: const EdgeInsets.fromLTRB(18, 12, 18, 12),
          decoration: const BoxDecoration(
            color: Colors.white,
            border: Border(top: BorderSide(color: AppColors.line)),
          ),
          child: Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: product.inStock
                      ? () => _add(context, product, goToCart: false)
                      : () => Navigator.of(context).push(
                            MaterialPageRoute(
                                builder: (_) =>
                                    OutOfStockScreen(product: product)),
                          ),
                  icon: Icon(
                    product.inStock
                        ? Icons.add_shopping_cart_rounded
                        : Icons.notifications_active_outlined,
                    size: 18,
                  ),
                  label: Text(
                      product.inStock ? 'أضف للسلة' : 'أعلمني عند التوفر'),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: PrimaryButton(
                  label: 'اشترِ الآن',
                  icon: Icons.flash_on_rounded,
                  onPressed: product.inStock
                      ? () => _add(context, product, goToCart: true)
                      : null,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _add(BuildContext context, Product product,
      {required bool goToCart}) async {
    final state = context.read<AppState>();
    final ok = await state.addToCart(product, quantity: _quantity);
    if (!context.mounted) return;
    if (!ok) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
              state.lastError ?? 'تعذر إضافة المنتج إلى السلة، حاول مرة أخرى'),
        ),
      );
      return;
    }
    if (goToCart) {
      Navigator.of(context).push(
        MaterialPageRoute(builder: (_) => const CartScreen()),
      );
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('تمت إضافة ${product.name} إلى السلة')),
      );
    }
  }

  Future<void> _addRelated(BuildContext context, Product product) async {
    final state = context.read<AppState>();
    final ok = await state.addToCart(product);
    if (!context.mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          ok
              ? 'تمت إضافة ${product.name} إلى السلة'
              : (state.lastError ?? 'تعذر إضافة المنتج، حاول مرة أخرى'),
        ),
      ),
    );
  }
}

class _ProductHero extends StatelessWidget {
  final Product product;

  const _ProductHero({required this.product});

  @override
  Widget build(BuildContext context) {
    return TweenAnimationBuilder<double>(
      tween: Tween<double>(begin: 0.96, end: 1),
      duration: const Duration(milliseconds: 650),
      curve: Curves.easeOutCubic,
      builder: (context, value, child) =>
          Transform.scale(scale: value, child: child),
      child: Container(
        height: 244,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(26),
          boxShadow: [
            BoxShadow(
              color: AppColors.primary.withOpacity(0.18),
              blurRadius: 30,
              offset: const Offset(0, 14),
            ),
          ],
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(26),
          child: Stack(
            fit: StackFit.expand,
            children: [
              ProductImage(
                product: product,
                fit: BoxFit.cover,
                iconSize: 64,
                radius: BorderRadius.zero,
              ),
              const DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [Colors.transparent, Color(0xD9082032)],
                  ),
                ),
              ),
              Positioned(
                top: 14,
                right: 14,
                child: Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                  decoration: BoxDecoration(
                    color: Colors.white.withOpacity(0.92),
                    borderRadius: BorderRadius.circular(999),
                    boxShadow: [
                      BoxShadow(
                        color: AppColors.ink.withOpacity(0.12),
                        blurRadius: 12,
                        offset: const Offset(0, 5),
                      ),
                    ],
                  ),
                  child: const Row(
                    children: [
                      Icon(Icons.verified_rounded,
                          size: 15, color: AppColors.gold),
                      SizedBox(width: 5),
                      Text(
                        'أصلي 100%',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          color: AppColors.ink,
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
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        product.category,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 9, vertical: 5),
                      decoration: BoxDecoration(
                        color: Colors.white.withOpacity(0.14),
                        borderRadius: BorderRadius.circular(999),
                        border:
                            Border.all(color: Colors.white.withOpacity(0.18)),
                      ),
                      child: Row(
                        children: [
                          const Icon(Icons.star_rounded,
                              size: 14, color: AppColors.goldLight),
                          const SizedBox(width: 3),
                          Text(
                            product.rating.toStringAsFixed(1),
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _StatTile extends StatelessWidget {
  final IconData icon;
  final String value;
  final String label;
  final Color color;

  const _StatTile({
    required this.icon,
    required this.value,
    required this.label,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 7),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.line),
      ),
      child: Row(
        children: [
          Container(
            width: 27,
            height: 27,
            decoration: BoxDecoration(
              color: color.withOpacity(0.10),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Icon(icon, size: 15, color: color),
          ),
          const SizedBox(width: 5),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  value,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w800,
                    color: AppColors.ink,
                  ),
                ),
                Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 9.5,
                    color: AppColors.grayLight,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _OutOfStockNotice extends StatelessWidget {
  final VoidCallback onShowAlternatives;

  const _OutOfStockNotice({required this.onShowAlternatives});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        gradient: AppGradients.coral,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppColors.coral.withOpacity(0.20)),
      ),
      child: Row(
        children: [
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              color: Colors.white.withOpacity(0.72),
              borderRadius: BorderRadius.circular(13),
              border: Border.all(color: AppColors.coral.withOpacity(0.18)),
            ),
            child: const Icon(Icons.inventory_2_rounded,
                color: AppColors.coralText, size: 22),
          ),
          const SizedBox(width: 10),
          const Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'غير متوفر حالياً',
                  style: TextStyle(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w800,
                    color: AppColors.coralText,
                  ),
                ),
                SizedBox(height: 2),
                Text(
                  'اختر بديلاً متوفراً أو فعّل التنبيه ليصلك فور توفره.',
                  style: TextStyle(
                    fontSize: 11.5,
                    height: 1.55,
                    color: AppColors.gray,
                  ),
                ),
              ],
            ),
          ),
          TextButton(
            onPressed: onShowAlternatives,
            style: TextButton.styleFrom(
              foregroundColor: AppColors.coralText,
              minimumSize: const Size(0, 36),
              padding: const EdgeInsets.symmetric(horizontal: 8),
              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
              textStyle: const TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w700,
              ),
            ),
            child: const Text('البدائل'),
          ),
        ],
      ),
    );
  }
}

class _RelatedProductCard extends StatelessWidget {
  final Product product;
  final VoidCallback onTap;
  final VoidCallback onAdd;

  const _RelatedProductCard({
    required this.product,
    required this.onTap,
    required this.onAdd,
  });

  @override
  Widget build(BuildContext context) {
    return AppCard(
      padding: EdgeInsets.zero,
      onTap: onTap,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            height: 88,
            width: double.infinity,
            child: ProductImage(
              product: product,
              radius: const BorderRadius.vertical(
                top: Radius.circular(19),
              ),
              iconSize: 34,
            ),
          ),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(9, 7, 9, 8),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    product.name,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 12,
                      height: 1.3,
                      fontWeight: FontWeight.w600,
                      color: AppColors.ink,
                    ),
                  ),
                  const Spacer(),
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          formatMoney(product.price),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w800,
                            color: AppColors.primary,
                          ),
                        ),
                      ),
                      InkWell(
                        onTap: onAdd,
                        borderRadius: BorderRadius.circular(9),
                        child: Container(
                          width: 30,
                          height: 30,
                          decoration: BoxDecoration(
                            gradient: AppGradients.nightSoft,
                            borderRadius: BorderRadius.circular(9),
                            boxShadow: [
                              BoxShadow(
                                color: AppColors.primary.withOpacity(0.24),
                                blurRadius: 8,
                                offset: const Offset(0, 3),
                              ),
                            ],
                          ),
                          child: const Icon(Icons.add_rounded,
                              size: 17, color: Colors.white),
                        ),
                      ),
                    ],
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
