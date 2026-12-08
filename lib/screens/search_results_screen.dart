import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../core/app_theme.dart';
import '../models/models.dart';
import '../state/app_state.dart';
import '../widgets/app_widgets.dart';
import 'product_detail_screen.dart';

class SearchResultsScreen extends StatefulWidget {
  const SearchResultsScreen({super.key, this.initialQuery});

  final String? initialQuery;

  @override
  State<SearchResultsScreen> createState() => _SearchResultsScreenState();
}

class _SearchResultsScreenState extends State<SearchResultsScreen> {
  late final TextEditingController _controller;
  String _query = '';
  String _category = AppCategories.all;
  String _sort = 'default';
  final _recent = <String>['بانادول', 'فيتامين د', 'ماسك', 'جهاز ضغط'];

  @override
  void initState() {
    super.initState();
    _query = widget.initialQuery ?? '';
    _controller = TextEditingController(text: _query);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  List<Product> _results(List<Product> products) {
    var items = products.where((product) {
      final matchesQuery = _query.trim().isEmpty ||
          product.name.contains(_query.trim()) ||
          product.category.contains(_query.trim()) ||
          product.description.contains(_query.trim());
      final matchesCategory = _category == AppCategories.all ||
          product.category == _category;
      return matchesQuery && matchesCategory;
    }).toList();

    switch (_sort) {
      case 'price_asc':
        items.sort((a, b) => a.price.compareTo(b.price));
        break;
      case 'price_desc':
        items.sort((a, b) => b.price.compareTo(a.price));
        break;
      case 'rating':
        items.sort((a, b) => b.rating.compareTo(a.rating));
        break;
      case 'sold':
        items.sort((a, b) => b.sold.compareTo(a.sold));
        break;
    }
    return items;
  }

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final results = _results(state.products);

    return Scaffold(
      appBar: AppBar(
        titleSpacing: 4,
        title: AppSearchField(
          controller: _controller,
          hint: 'ابحث عن دواء أو منتج...',
          onChanged: (value) => setState(() => _query = value),
          onSubmitted: (value) {
            if (value.trim().isNotEmpty) {
              setState(() {
                _query = value;
                _recent.remove(value.trim());
                _recent.insert(0, value.trim());
              });
            }
          },
        ),
        actions: [
          Padding(
            padding: const EdgeInsets.only(left: 16, top: 8, bottom: 8),
            child: SoftButton(
              icon: Icons.tune_rounded,
              onPressed: () => _openFilters(context),
            ),
          ),
        ],
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(52),
          child: SizedBox(
            height: 52,
            child: ListView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 18),
              children: [
                _categoryChip(AppCategories.all),
                ...AppCategories.list.map(_categoryChip),
              ],
            ),
          ),
        ),
      ),
      body: results.isEmpty
          ? EmptyState(
              icon: Icons.search_off_rounded,
              title: 'لا توجد نتائج',
              subtitle:
                  'لم نجد منتجات تطابق \"${_query.isEmpty ? _category : _query}\". جرّب كلمات أخرى أو تصفح الأقسام.',
              actionText: 'عرض كل المنتجات',
              onAction: () {
                setState(() {
                  _query = '';
                  _controller.clear();
                  _category = AppCategories.all;
                });
              },
            )
          : Column(
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(18, 12, 18, 8),
                  child: Row(
                    children: [
                      Text('${results.length} نتيجة',
                          style: const TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                              color: AppColors.ink)),
                      const Spacer(),
                      Text(
                        _sort == 'default'
                            ? 'ترتيب افتراضي'
                            : _sort == 'price_asc'
                                ? 'الأقل سعراً'
                                : _sort == 'price_desc'
                                    ? 'الأعلى سعراً'
                                    : _sort == 'rating'
                                        ? 'الأعلى تقييماً'
                                        : 'الأكثر مبيعاً',
                        style: const TextStyle(
                            fontSize: 10.5, color: AppColors.grayLight),
                      ),
                    ],
                  ),
                ),
                Expanded(
                  child: GridView.builder(
                    padding:
                        const EdgeInsets.fromLTRB(18, 4, 18, 24),
                    itemCount: results.length,
                    gridDelegate:
                        const SliverGridDelegateWithFixedCrossAxisCount(
                      crossAxisCount: 2,
                      crossAxisSpacing: 12,
                      mainAxisSpacing: 12,
                      childAspectRatio: 0.68,
                    ),
                    itemBuilder: (context, index) {
                      final product = results[index];
                      return ProductCard(
                        product: product,
                        onTap: () => Navigator.of(context).push(
                          MaterialPageRoute(
                            builder: (_) =>
                                ProductDetailScreen(product: product),
                          ),
                        ),
                        onAdd: () async {
                          await state.addToCart(product);
                          if (!context.mounted) return;
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                                content: Text(
                                    'تمت إضافة ${product.name} إلى السلة')),
                          );
                        },
                      );
                    },
                  ),
                ),
              ],
            ),
    );
  }

  Widget _categoryChip(String category) {
    final selected = _category == category;
    return Padding(
      padding: const EdgeInsets.only(left: 7),
      child: ChoiceChip(
        label: Text(category),
        selected: selected,
        onSelected: (_) => setState(() => _category = category),
        labelStyle: TextStyle(
          fontSize: 11.5,
          fontWeight: FontWeight.w600,
          color: selected ? Colors.white : AppColors.ink,
        ),
        selectedColor: AppColors.primary,
        showCheckmark: false,
      ),
    );
  }

  Future<void> _openFilters(BuildContext context) async {
    await showModalBottomSheet<void>(
      context: context,
      builder: (sheetContext) => Padding(
        padding: const EdgeInsets.fromLTRB(20, 4, 20, 26),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Text('ترتيب النتائج',
                style: TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.w700,
                    color: AppColors.ink)),
            const SizedBox(height: 12),
            _sortTile('default', 'الترتيب الافتراضي', Icons.sort_rounded),
            _sortTile('price_asc', 'السعر: من الأقل للأعلى',
                Icons.arrow_upward_rounded),
            _sortTile('price_desc', 'السعر: من الأعلى للأقل',
                Icons.arrow_downward_rounded),
            _sortTile('rating', 'الأعلى تقييماً',
                Icons.star_outline_rounded),
            _sortTile('sold', 'الأكثر مبيعاً',
                Icons.local_fire_department_outlined),
            const SizedBox(height: 10),
            PrimaryButton(
              label: 'تطبيق',
              onPressed: () => Navigator.of(sheetContext).pop(),
            ),
          ],
        ),
      ),
    );
  }

  Widget _sortTile(String value, String label, IconData icon) {
    final selected = _sort == value;
    return Padding(
      padding: const EdgeInsets.only(bottom: 7),
      child: AppCard(
        onTap: () {
          setState(() => _sort = value);
          Navigator.of(context).pop();
        },
        padding:
            const EdgeInsets.symmetric(horizontal: 13, vertical: 12),
        border: BorderSide(
            color: selected ? AppColors.primary : AppColors.line),
        color: selected ? AppColors.ice.withOpacity(0.45) : Colors.white,
        child: Row(
          children: [
            Icon(icon,
                size: 19,
                color: selected ? AppColors.primary : AppColors.gray),
            const SizedBox(width: 9),
            Expanded(
              child: Text(label,
                  style: TextStyle(
                      fontSize: 12.5,
                      fontWeight:
                          selected ? FontWeight.w700 : FontWeight.w500,
                      color: selected
                          ? AppColors.primary
                          : AppColors.ink)),
            ),
            if (selected)
              const Icon(Icons.check_circle_rounded,
                  size: 19, color: AppColors.primary),
          ],
        ),
      ),
    );
  }
}
