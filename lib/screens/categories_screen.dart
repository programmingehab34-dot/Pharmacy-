import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../core/app_theme.dart';
import '../state/app_state.dart';
import '../widgets/app_widgets.dart';
import '../widgets/visuals.dart';
import 'product_showcase_screen.dart';
import 'search_results_screen.dart';

class CategoriesScreen extends StatefulWidget {
  const CategoriesScreen({super.key});

  @override
  State<CategoriesScreen> createState() => _CategoriesScreenState();
}

class _CategoriesScreenState extends State<CategoriesScreen> {
  final _search = TextEditingController();
  String _query = '';

  static const _meta = <_CategoryMeta>[
    _CategoryMeta(
      name: 'مسكنات',
      subtitle: 'تخفيف الألم والحمّى بسرعة وأمان',
      color: Color(0xFF1C6090),
      soft: Color(0xFFE8F2FF),
      icon: Icons.healing_rounded,
    ),
    _CategoryMeta(
      name: 'فيتامينات',
      subtitle: 'دعم المناعة والطاقة اليومية',
      color: Color(0xFF0E7C5A),
      soft: Color(0xFFE4F6EE),
      icon: Icons.eco_rounded,
    ),
    _CategoryMeta(
      name: 'العناية بالبشرة',
      subtitle: 'روتين عناية ناعم لبشرة صحية',
      color: Color(0xFFC96C8A),
      soft: Color(0xFFFBECEF),
      icon: Icons.spa_rounded,
    ),
    _CategoryMeta(
      name: 'الأم والطفل',
      subtitle: 'منتجات موثوقة لكِ ولطفلك',
      color: Color(0xFF7A5CC7),
      soft: Color(0xFFF1ECFA),
      icon: Icons.child_friendly_rounded,
    ),
    _CategoryMeta(
      name: 'السكري',
      subtitle: 'متابعة واحتياجات السكري اليومية',
      color: Color(0xFF2E7DAF),
      soft: Color(0xFFE7F3FB),
      icon: Icons.bloodtype_rounded,
    ),
    _CategoryMeta(
      name: 'القلب والضغط',
      subtitle: 'عناية بالقلب وضغط متوازن',
      color: Color(0xFFD45B5B),
      soft: Color(0xFFFDEAEA),
      icon: Icons.favorite_rounded,
    ),
    _CategoryMeta(
      name: 'الجهاز التنفسي',
      subtitle: 'راحة التنفس وموسم الحساسية',
      color: Color(0xFF4C8FCB),
      soft: Color(0xFFEAF4FC),
      icon: Icons.air_rounded,
    ),
    _CategoryMeta(
      name: 'مضادات حيوية',
      subtitle: 'حسب الحاجة وتحت إشراف صيدلاني',
      color: Color(0xFFB77900),
      soft: Color(0xFFFFF4DC),
      icon: Icons.coronavirus_rounded,
    ),
    _CategoryMeta(
      name: 'الهضم والمعدة',
      subtitle: 'راحة المعدة والجهاز الهضمي',
      color: Color(0xFF1E9E6A),
      soft: Color(0xFFE7F7F0),
      icon: Icons.local_dining_rounded,
    ),
    _CategoryMeta(
      name: 'الحساسية',
      subtitle: 'حلول سريعة للحساسية والحكة',
      color: Color(0xFF5B8E5A),
      soft: Color(0xFFEDF6EC),
      icon: Icons.local_florist_rounded,
    ),
  ];

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  _CategoryMeta _metaFor(String name) {
    for (final item in _meta) {
      if (item.name == name) return item;
    }
    return _CategoryMeta(
      name: name,
      subtitle: 'تصفح منتجات هذا القسم',
      color: AppColors.primary,
      soft: AppColors.ice,
      icon: AppCategories.iconFor(name),
    );
  }

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final products = state.products;
    final query = _query.trim();
    final categories = AppCategories.list.where((name) {
      if (query.isEmpty) return true;
      final meta = _metaFor(name);
      return name.contains(query) || meta.subtitle.contains(query);
    }).toList();

    final totalProducts = products.length;
    final totalCategories = AppCategories.list.length;

    return Scaffold(
      body: CustomScrollView(
        slivers: [
          SliverAppBar(
            pinned: true,
            expandedHeight: 224,
            backgroundColor: AppColors.primaryDark,
            foregroundColor: Colors.white,
            title: const Text('الأقسام'),
            actions: [
              Padding(
                padding: const EdgeInsets.only(left: 12, top: 8, bottom: 8),
                child: IconButton(
                  onPressed: () => Navigator.of(context).push(
                    MaterialPageRoute(
                        builder: (_) => const SearchResultsScreen()),
                  ),
                  icon: const Icon(Icons.search_rounded, color: Colors.white),
                  tooltip: 'بحث',
                ),
              ),
            ],
            flexibleSpace: FlexibleSpaceBar(
              background: Container(
                decoration: const BoxDecoration(gradient: AppGradients.night),
                child: Stack(
                  children: [
                    const Positioned(
                        top: -30,
                        left: -20,
                        child: GlowOrb(size: 150, opacity: 0.08)),
                    const Positioned(
                        bottom: 10,
                        right: -30,
                        child: GlowOrb(
                            size: 130, color: AppColors.gold, opacity: 0.12)),
                    Positioned(
                      left: 22,
                      top: 74,
                      child: Icon(Icons.grid_view_rounded,
                          size: 120, color: Colors.white.withOpacity(0.05)),
                    ),
                    SafeArea(
                      bottom: false,
                      child: Padding(
                        padding: const EdgeInsets.fromLTRB(20, 52, 20, 14),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisAlignment: MainAxisAlignment.end,
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Container(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 10, vertical: 5),
                              decoration: BoxDecoration(
                                color: Colors.white.withOpacity(0.12),
                                borderRadius: BorderRadius.circular(99),
                                border: Border.all(
                                    color: Colors.white.withOpacity(0.14)),
                              ),
                              child: const Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(Icons.auto_awesome_rounded,
                                      size: 13, color: AppColors.goldLight),
                                  SizedBox(width: 5),
                                  Text('تسوق أسهل وأوضح',
                                      style: TextStyle(
                                          color: Colors.white,
                                          fontSize: 10.5,
                                          fontWeight: FontWeight.w700)),
                                ],
                              ),
                            ),
                            const SizedBox(height: 10),
                            const Text(
                              'اختر القسم المناسب لاحتياجك',
                              style: TextStyle(
                                  color: Colors.white,
                                  fontSize: 22,
                                  fontWeight: FontWeight.w800,
                                  height: 1.2),
                            ),
                            const SizedBox(height: 6),
                            Text(
                              'تصنيفات واضحة تساعدك تصل للمنتج بسرعة وثقة.',
                              style: TextStyle(
                                  color: Colors.white.withOpacity(0.76),
                                  fontSize: 12.5),
                            ),
                            const SizedBox(height: 14),
                            Row(
                              children: [
                                _HeroStat(
                                    label: 'قسم', value: '$totalCategories'),
                                const SizedBox(width: 10),
                                _HeroStat(
                                    label: 'منتج', value: '$totalProducts'),
                                const SizedBox(width: 10),
                                const _HeroStat(label: 'أصلي', value: '100%'),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(18, 16, 18, 24),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  TextField(
                    controller: _search,
                    onChanged: (value) => setState(() => _query = value),
                    decoration: InputDecoration(
                      hintText: 'ابحث داخل الأقسام...',
                      prefixIcon: const Icon(Icons.search_rounded),
                      suffixIcon: _query.isEmpty
                          ? null
                          : IconButton(
                              onPressed: () {
                                _search.clear();
                                setState(() => _query = '');
                              },
                              icon: const Icon(Icons.close_rounded),
                            ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  Row(
                    children: [
                      const Expanded(
                          child: SectionHeader(
                              title: 'كل الأقسام', padding: EdgeInsets.zero)),
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 10, vertical: 6),
                        decoration: BoxDecoration(
                            color: AppColors.ice,
                            borderRadius: BorderRadius.circular(99)),
                        child: Text('${categories.length} قسم',
                            style: const TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w700,
                                color: AppColors.primaryDark)),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  if (categories.isEmpty)
                    const AppCard(
                      child: EmptyState(
                        icon: Icons.category_outlined,
                        title: 'لا يوجد قسم مطابق',
                        subtitle:
                            'جرّب كلمة بحث مختلفة أو امسح البحث لعرض كل الأقسام.',
                      ),
                    )
                  else
                    GridView.builder(
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      itemCount: categories.length,
                      gridDelegate:
                          const SliverGridDelegateWithFixedCrossAxisCount(
                        crossAxisCount: 2,
                        crossAxisSpacing: 12,
                        mainAxisSpacing: 12,
                        mainAxisExtent: 190,
                      ),
                      itemBuilder: (context, index) {
                        final name = categories[index];
                        final meta = _metaFor(name);
                        final count =
                            products.where((p) => p.category == name).length;
                        return _CategoryCard(
                          meta: meta,
                          count: count,
                          onTap: () => Navigator.of(context).push(
                            MaterialPageRoute(
                                builder: (_) =>
                                    ProductShowcaseScreen(category: name)),
                          ),
                        );
                      },
                    ),
                  const SizedBox(height: 18),
                  _AllProductsCard(
                    count: totalProducts,
                    onTap: () => Navigator.of(context).push(
                      MaterialPageRoute(
                          builder: (_) => const ProductShowcaseScreen()),
                    ),
                  ),
                  const SizedBox(height: 14),
                  const _LearnableTipCard(),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _CategoryMeta {
  final String name;
  final String subtitle;
  final Color color;
  final Color soft;
  final IconData icon;
  const _CategoryMeta({
    required this.name,
    required this.subtitle,
    required this.color,
    required this.soft,
    required this.icon,
  });
}

class _HeroStat extends StatelessWidget {
  final String value;
  final String label;
  const _HeroStat({required this.value, required this.label});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.1),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.white.withOpacity(0.12)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(value,
              style: const TextStyle(
                  color: Colors.white,
                  fontSize: 13,
                  fontWeight: FontWeight.w800)),
          const SizedBox(width: 4),
          Text(label,
              style: TextStyle(
                  color: Colors.white.withOpacity(0.75),
                  fontSize: 10.5,
                  fontWeight: FontWeight.w600)),
        ],
      ),
    );
  }
}

class _CategoryCard extends StatelessWidget {
  final _CategoryMeta meta;
  final int count;
  final VoidCallback onTap;
  const _CategoryCard(
      {required this.meta, required this.count, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(22),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(22),
        child: Ink(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(22),
            border: Border.all(color: AppColors.line),
            gradient: LinearGradient(
              begin: Alignment.topRight,
              end: Alignment.bottomLeft,
              colors: [Colors.white, meta.soft.withOpacity(0.65)],
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    width: 50,
                    height: 50,
                    decoration: BoxDecoration(
                      color: meta.soft,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: meta.color.withOpacity(0.08)),
                    ),
                    child: Icon(meta.icon, color: meta.color, size: 24),
                  ),
                  const Spacer(),
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
                    decoration: BoxDecoration(
                      color: Colors.white.withOpacity(0.9),
                      borderRadius: BorderRadius.circular(99),
                      border: Border.all(color: AppColors.line),
                    ),
                    child: Text(
                      '$count',
                      style: TextStyle(
                          fontSize: 10.5,
                          fontWeight: FontWeight.w800,
                          color: meta.color),
                    ),
                  ),
                ],
              ),
              const Spacer(),
              Text(
                meta.name,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                    fontSize: 14.5,
                    height: 1.2,
                    fontWeight: FontWeight.w800,
                    color: AppColors.ink),
              ),
              const SizedBox(height: 4),
              Text(
                meta.subtitle,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                    fontSize: 10.5, height: 1.45, color: AppColors.gray),
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  Text('تصفح القسم',
                      style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                          color: meta.color)),
                  const SizedBox(width: 4),
                  Icon(Icons.arrow_back_rounded, size: 14, color: meta.color),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _AllProductsCard extends StatelessWidget {
  final int count;
  final VoidCallback onTap;
  const _AllProductsCard({required this.count, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return AppCard(
      onTap: onTap,
      color: AppColors.primaryDark,
      border: const BorderSide(color: AppColors.primaryDark),
      padding: const EdgeInsets.all(18),
      child: Row(
        children: [
          Container(
            width: 52,
            height: 52,
            decoration: BoxDecoration(
              color: Colors.white.withOpacity(0.12),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: Colors.white.withOpacity(0.12)),
            ),
            child: const Icon(Icons.local_pharmacy_rounded,
                color: Colors.white, size: 24),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('تصفح كل المنتجات',
                    style: TextStyle(
                        color: Colors.white,
                        fontSize: 16,
                        fontWeight: FontWeight.w800)),
                const SizedBox(height: 3),
                Text('$count منتج متاح داخل الصيدلية',
                    style: TextStyle(
                        color: Colors.white.withOpacity(0.74), fontSize: 11.5)),
              ],
            ),
          ),
          Container(
            width: 42,
            height: 42,
            decoration: BoxDecoration(
                color: Colors.white.withOpacity(0.14),
                borderRadius: BorderRadius.circular(12)),
            child: const Icon(Icons.arrow_back_rounded, color: Colors.white),
          ),
        ],
      ),
    );
  }
}

class _LearnableTipCard extends StatelessWidget {
  const _LearnableTipCard();

  @override
  Widget build(BuildContext context) {
    return AppCard(
      color: AppColors.goldSoft.withOpacity(0.55),
      border: BorderSide(color: AppColors.goldLight.withOpacity(0.45)),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 42,
            height: 42,
            decoration: BoxDecoration(
                color: Colors.white, borderRadius: BorderRadius.circular(14)),
            child: const Icon(Icons.lightbulb_rounded,
                color: AppColors.gold, size: 22),
          ),
          const SizedBox(width: 12),
          const Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('كيف تختار بسرعة؟',
                    style: TextStyle(
                        fontSize: 13.5,
                        fontWeight: FontWeight.w800,
                        color: AppColors.ink)),
                SizedBox(height: 4),
                Text(
                  'اختر القسم الأقرب لاحتياجك، ثم استخدم البحث أو الفلترة داخل المنتجات. إذا كنت تبحث عن دواء بوصفة، ستجد علامة واضحة قبل الطلب.',
                  style: TextStyle(
                      fontSize: 11.5, height: 1.7, color: AppColors.gray),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
