import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../core/app_theme.dart';
import '../models/models.dart';
import '../state/app_state.dart';
import '../widgets/app_widgets.dart';
import '../widgets/visuals.dart';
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

  static const _popular = <String>[
    'بانادول',
    'فيتامين د',
    'جهاز ضغط',
    'كريم مرطب',
    'أوميجا 3',
    'كمامة',
  ];

  @override
  void initState() {
    super.initState();
    _query = widget.initialQuery ?? '';
    _controller = TextEditingController(text: _query);
    if (_query.trim().isNotEmpty) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        context.read<AppState>().addRecentSearch(_query);
      });
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  bool get _hasSearch =>
      _query.trim().isNotEmpty || _category != AppCategories.all;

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
    }
    return items;
  }

  List<Product> _suggestions(List<Product> products) {
    final items = products.where((product) => product.inStock).toList();
    items.sort((a, b) {
      final rating = b.rating.compareTo(a.rating);
      if (rating != 0) return rating;
      return b.sold.compareTo(a.sold);
    });
    return items.take(6).toList();
  }

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final hasSearch = _hasSearch;
    final results = _results(state.products);

    return Scaffold(
      appBar: AppBar(
        titleSpacing: 4,
        title: AppSearchField(
          controller: _controller,
          hint: 'ابحث عن دواء أو منتج...',
          suffixIcon: _query.isEmpty
              ? null
              : IconButton(
                  tooltip: 'مسح البحث',
                  onPressed: _clearSearch,
                  icon: const Icon(Icons.close_rounded, size: 19),
                ),
          onChanged: (value) => setState(() => _query = value),
          onSubmitted: (value) {
            final term = value.trim();
            if (term.isEmpty) return;
            setState(() => _query = term);
            state.addRecentSearch(term);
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
        bottom: hasSearch
            ? PreferredSize(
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
              )
            : null,
      ),
      body: hasSearch
          ? _resultsBody(context, state, results)
          : _discoveryBody(context, state),
    );
  }

  Widget _discoveryBody(BuildContext context, AppState state) {
    final suggestions = _suggestions(state.products);

    return ListView(
      padding: const EdgeInsets.fromLTRB(18, 10, 18, 26),
      children: [
        if (state.recentSearches.isNotEmpty) ...[
          SectionHeader(
            title: 'آخر ما بحثت عنه',
            actionText: 'مسح الكل',
            onAction: () {
              state.clearRecentSearches();
            },
          ),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final term in state.recentSearches)
                _RecentChip(
                  text: term,
                  onTap: () => _applyQuery(term),
                  onRemove: () {
                    state.removeRecentSearch(term);
                  },
                ),
            ],
          ),
          const SizedBox(height: 22),
        ],
        const SectionHeader(title: 'الأكثر بحثاً'),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (final term in _popular)
              _TrendChip(
                text: term,
                onTap: () => _applyQuery(term, save: true),
              ),
          ],
        ),
        const SizedBox(height: 24),
        const SectionHeader(title: 'تسوق حسب القسم'),
        GridView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          itemCount: AppCategories.list.length,
          gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: 3,
            crossAxisSpacing: 9,
            mainAxisSpacing: 9,
            childAspectRatio: 0.94,
          ),
          itemBuilder: (context, index) {
            final category = AppCategories.list[index];
            return CategoryTile(
              category: category,
              onTap: () => setState(() => _category = category),
            );
          },
        ),
        if (suggestions.isNotEmpty) ...[
          const SizedBox(height: 24),
          const SectionHeader(title: 'مقترحات لك'),
          SizedBox(
            height: 258,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              itemCount: suggestions.length,
              separatorBuilder: (_, __) => const SizedBox(width: 10),
              itemBuilder: (context, index) {
                final product = suggestions[index];
                return SizedBox(
                  width: 150,
                  child: ProductCard(
                    product: product,
                    onTap: () => _openProduct(product),
                    onAdd: () => _add(context, product),
                  ),
                );
              },
            ),
          ),
        ],
        if (state.lastError != null) ...[
          const SizedBox(height: 18),
          StatusBanner(
            message: 'تعذر تحديث بعض البيانات. قد تكون النتائج غير مكتملة.',
            actionLabel: 'تحديث',
            onAction: () => state.refreshAll(),
          ),
        ],
      ],
    );
  }

  Widget _resultsBody(
      BuildContext context, AppState state, List<Product> results) {
    if (results.isEmpty) {
      final label = _query.trim().isEmpty ? _category : _query.trim();
      return EmptyState(
        icon: Icons.search_off_rounded,
        title: 'لا توجد نتائج',
        subtitle: 'لم نجد منتجات تطابق "$label". جرّب كلمات أخرى أو تصفح الأقسام.',
        actionText: 'عرض كل المنتجات',
        onAction: _clearSearch,
      );
    }

    return Column(
      children: [
        if (state.lastError != null)
          Padding(
            padding: const EdgeInsets.fromLTRB(18, 8, 18, 0),
            child: StatusBanner(
              message: 'تعذر تحديث النتائج، تحقق من الاتصال.',
              actionLabel: 'تحديث',
              onAction: () => state.refreshAll(),
            ),
          ),
        Padding(
          padding: const EdgeInsets.fromLTRB(18, 11, 18, 8),
          child: Row(
            children: [
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
                decoration: BoxDecoration(
                  color: AppColors.ice,
                  borderRadius: BorderRadius.circular(9),
                ),
                child: Text(
                  '${results.length} نتيجة',
                  style: const TextStyle(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w700,
                    color: AppColors.primaryDark,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              if (_query.trim().isNotEmpty)
                Flexible(
                  child: Text(
                    'بحث: ${_query.trim()}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 12,
                      color: AppColors.gray,
                    ),
                  ),
                ),
              const Spacer(),
              InkWell(
                onTap: () => _openFilters(context),
                borderRadius: BorderRadius.circular(8),
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                      horizontal: 4, vertical: 5),
                  child: Row(
                    children: [
                      const Icon(Icons.sort_rounded,
                          size: 15, color: AppColors.gray),
                      const SizedBox(width: 4),
                      Text(
                        _sort == 'default'
                            ? 'ترتيب'
                            : _sort == 'price_asc'
                                ? 'الأقل سعراً'
                                : 'الأعلى سعراً',
                        style: const TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: AppColors.gray,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
        Expanded(
          child: GridView.builder(
            padding: const EdgeInsets.fromLTRB(18, 4, 18, 24),
            itemCount: results.length,
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 2,
              crossAxisSpacing: 12,
              mainAxisSpacing: 12,
              childAspectRatio: 0.68,
            ),
            itemBuilder: (context, index) {
              final product = results[index];
              return ProductCard(
                product: product,
                onTap: () => _openProduct(product),
                onAdd: () => _add(context, product),
              );
            },
          ),
        ),
      ],
    );
  }

  void _applyQuery(String term, {bool save = false}) {
    setState(() {
      _query = term;
      _category = AppCategories.all;
      _controller.text = term;
      _controller.selection = TextSelection.fromPosition(
        TextPosition(offset: term.length),
      );
    });
    if (save) {
      context.read<AppState>().addRecentSearch(term);
    }
  }

  void _clearSearch() {
    setState(() {
      _query = '';
      _category = AppCategories.all;
      _controller.clear();
    });
  }

  void _openProduct(Product product) {
    final term = _query.trim();
    if (term.isNotEmpty) {
      context.read<AppState>().addRecentSearch(term);
    }
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => ProductDetailScreen(product: product),
      ),
    );
  }

  Future<void> _add(BuildContext context, Product product) async {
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

  Widget _categoryChip(String category) {
    final selected = _category == category;
    return Padding(
      padding: const EdgeInsets.only(left: 7),
      child: ChoiceChip(
        label: Text(category),
        selected: selected,
        onSelected: (_) => setState(() => _category = category),
        labelStyle: TextStyle(
          fontSize: 12,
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
            const Text(
              'ترتيب النتائج',
              style: TextStyle(
                fontSize: 17,
                fontWeight: FontWeight.w700,
                color: AppColors.ink,
              ),
            ),
            const SizedBox(height: 12),
            _sortTile('default', 'الترتيب الافتراضي', Icons.sort_rounded,
                sheetContext),
            _sortTile('price_asc', 'السعر: من الأقل للأعلى',
                Icons.arrow_upward_rounded, sheetContext),
            _sortTile('price_desc', 'السعر: من الأعلى للأقل',
                Icons.arrow_downward_rounded, sheetContext),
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

  Widget _sortTile(
      String value, String label, IconData icon, BuildContext sheetContext) {
    final selected = _sort == value;
    return Padding(
      padding: const EdgeInsets.only(bottom: 7),
      child: AppCard(
        onTap: () {
          setState(() => _sort = value);
          Navigator.of(sheetContext).pop();
        },
        padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 12),
        border:
            BorderSide(color: selected ? AppColors.primary : AppColors.line),
        color: selected ? AppColors.ice.withOpacity(0.45) : Colors.white,
        child: Row(
          children: [
            Icon(icon,
                size: 19,
                color: selected ? AppColors.primary : AppColors.gray),
            const SizedBox(width: 9),
            Expanded(
              child: Text(
                label,
                style: TextStyle(
                  fontSize: 12.5,
                  fontWeight:
                      selected ? FontWeight.w700 : FontWeight.w500,
                  color: selected ? AppColors.primary : AppColors.ink,
                ),
              ),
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

class _RecentChip extends StatelessWidget {
  final String text;
  final VoidCallback onTap;
  final VoidCallback onRemove;

  const _RecentChip({
    required this.text,
    required this.onTap,
    required this.onRemove,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(11),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(11),
        child: Container(
          padding: const EdgeInsets.fromLTRB(9, 7, 5, 7),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(11),
            border: Border.all(color: AppColors.line),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.history_rounded,
                  size: 16, color: AppColors.primary),
              const SizedBox(width: 6),
              Text(
                text,
                style: const TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: AppColors.ink,
                ),
              ),
              const SizedBox(width: 2),
              InkWell(
                onTap: onRemove,
                borderRadius: BorderRadius.circular(99),
                child: const Padding(
                  padding: EdgeInsets.all(4),
                  child: Icon(Icons.close_rounded,
                      size: 14, color: AppColors.grayLight),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _TrendChip extends StatelessWidget {
  final String text;
  final VoidCallback onTap;

  const _TrendChip({required this.text, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.goldSoft,
      borderRadius: BorderRadius.circular(11),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(11),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 8),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(11),
            border: Border.all(color: AppColors.goldLight),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.trending_up_rounded,
                  size: 15, color: AppColors.gold),
              const SizedBox(width: 5),
              Text(
                text,
                style: const TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: AppColors.ink,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
