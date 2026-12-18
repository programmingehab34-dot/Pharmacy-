import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../core/app_theme.dart';
import '../data/supabase_repository.dart';
import '../models/models.dart';
import '../state/app_state.dart';

/// Customer-facing pharmacy discovery and price comparison.
/// Every list comes from Supabase public tenant reads; no placeholder data.
class MarketplaceScreen extends StatefulWidget {
  const MarketplaceScreen({super.key});

  @override
  State<MarketplaceScreen> createState() => _MarketplaceScreenState();
}

class _MarketplaceScreenState extends State<MarketplaceScreen> {
  final TextEditingController _searchController = TextEditingController();

  List<PharmacyListing> _pharmacies = const <PharmacyListing>[];
  List<ProductOffer> _offers = const <ProductOffer>[];
  List<Product> _selectedProducts = const <Product>[];
  PharmacyListing? _selectedPharmacy;
  bool _loading = true;
  bool _loadingProducts = false;
  bool _showOffers = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  SupabaseRepository? get _repository =>
      context.read<AppState>().repository;

  Future<void> _load() async {
    final repo = _repository;
    if (repo == null) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _error = 'تعذّر الاتصال بقاعدة البيانات.';
      });
      return;
    }

    if (!mounted) return;
    setState(() {
      _loading = true;
      _error = null;
    });

    try {
      final query = _searchController.text.trim();
      final pharmacies = await repo.getApprovedPharmacies(query: query);
      final offers = await repo.getProductOffers(query: query);
      if (!mounted) return;
      setState(() {
        _pharmacies = pharmacies;
        _offers = offers;
        _loading = false;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _error = error.toString();
      });
    }
  }

  Future<void> _openPharmacy(PharmacyListing pharmacy) async {
    final repo = _repository;
    if (repo == null) return;
    if (!mounted) return;
    setState(() {
      _loadingProducts = true;
      _showOffers = false;
    });
    try {
      final products = await repo.getMarketplaceProducts(
        pharmacyId: pharmacy.id,
        query: _searchController.text.trim(),
      );
      if (!mounted) return;
      repo.selectPharmacy(pharmacy.id);
      setState(() {
        _selectedPharmacy = pharmacy;
        _selectedProducts = products;
        _loadingProducts = false;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _loadingProducts = false;
        _error = error.toString();
      });
    }
  }

  Future<void> _addToCart(Product product) async {
    if (product.id == null) return;
    final ok = await context.read<AppState>().addToCart(product);
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          ok
              ? 'تمت الإضافة إلى السلة. يمكنك الطلب من صيدلية واحدة في كل طلب.'
              : 'تعذّر إضافة المنتج إلى السلة. راجع حالة الاتصال ثم حاول مرة أخرى.',
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('صيدليات Pharmeasy'),
        actions: [
          IconButton(
            tooltip: 'تحديث',
            onPressed: _load,
            icon: const Icon(Icons.refresh_rounded),
          ),
        ],
      ),
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
              child: TextField(
                controller: _searchController,
                textInputAction: TextInputAction.search,
                decoration: InputDecoration(
                  hintText: 'ابحث عن صيدلية أو دواء…',
                  prefixIcon: const Icon(Icons.search_rounded),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                  suffixIcon: IconButton(
                    tooltip: 'بحث',
                    onPressed: _load,
                    icon: const Icon(Icons.arrow_forward_rounded),
                  ),
                ),
                onSubmitted: (_) => _load(),
              ),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Row(
                children: [
                  Expanded(
                    child: _ModeButton(
                      label: 'الصيدليات',
                      selected: !_showOffers,
                      onTap: () => setState(() => _showOffers = false),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: _ModeButton(
                      label: 'مقارنة الأسعار',
                      selected: _showOffers,
                      onTap: () => setState(() => _showOffers = true),
                    ),
                  ),
                ],
              ),
            ),
            if (_error != null)
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
                child: Text(
                  _error!,
                  style: const TextStyle(color: AppColors.danger),
                ),
              ),
            Expanded(
              child: _loading
                  ? const Center(child: CircularProgressIndicator())
                  : _showOffers
                      ? _OffersView(offers: _offers, onAdd: _addToCart)
                      : _PharmaciesView(
                          pharmacies: _pharmacies,
                          selected: _selectedPharmacy,
                          selectedProducts: _selectedProducts,
                          loadingProducts: _loadingProducts,
                          onOpen: _openPharmacy,
                          onAdd: _addToCart,
                        ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ModeButton extends StatelessWidget {
  const _ModeButton({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 42,
      child: OutlinedButton(
        onPressed: onTap,
        style: OutlinedButton.styleFrom(
          backgroundColor: selected ? AppColors.primary : Colors.white,
          foregroundColor: selected ? Colors.white : AppColors.ink,
          side: const BorderSide(color: AppColors.primary),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
        ),
        child: Text(label),
      ),
    );
  }
}

class _PharmaciesView extends StatelessWidget {
  const _PharmaciesView({
    required this.pharmacies,
    required this.selected,
    required this.selectedProducts,
    required this.loadingProducts,
    required this.onOpen,
    required this.onAdd,
  });

  final List<PharmacyListing> pharmacies;
  final PharmacyListing? selected;
  final List<Product> selectedProducts;
  final bool loadingProducts;
  final Future<void> Function(PharmacyListing pharmacy) onOpen;
  final Future<void> Function(Product product) onAdd;

  @override
  Widget build(BuildContext context) {
    if (pharmacies.isEmpty) {
      return const Center(child: Text('لا توجد صيدليات معتمدة حالياً.'));
    }

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
      children: [
        if (selected != null) ...[
          Card(
            color: AppColors.ice,
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'منتجات ${selected!.name}',
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                      color: AppColors.primaryDark,
                    ),
                  ),
                  const SizedBox(height: 4),
                  const Text(
                    'ستُحجز جميع أصناف السلة من هذه الصيدلية عند إتمام الطلب.',
                    style: TextStyle(fontSize: 12, color: AppColors.gray),
                  ),
                  if (loadingProducts)
                    const Padding(
                      padding: EdgeInsets.all(20),
                      child: Center(child: CircularProgressIndicator()),
                    )
                  else
                    ...selectedProducts.map(
                      (product) => ListTile(
                        leading: const Icon(Icons.medication_rounded,
                            color: AppColors.primary),
                        title: Text(product.name),
                        subtitle: Text(
                          '${product.price.toStringAsFixed(0)} ريال · المتوفر ${product.stock}',
                        ),
                        trailing: TextButton(
                          onPressed: () => onAdd(product),
                          child: const Text('أضف للسلة'),
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),
        ],
        const Text(
          'الصيدليات المعتمدة',
          style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
        ),
        const SizedBox(height: 8),
        ...pharmacies.map(
          (pharmacy) => Card(
            child: ListTile(
              leading: CircleAvatar(
                backgroundColor: AppColors.ice,
                child: const Icon(Icons.local_pharmacy_rounded,
                    color: AppColors.primary),
              ),
              title: Text(pharmacy.name),
              subtitle: Text(
                [
                  pharmacy.addressText,
                  pharmacy.phone,
                ].where((item) => item.isNotEmpty).join(' · '),
              ),
              trailing: pharmacy.id == selected?.id
                  ? const Icon(Icons.check_circle_rounded,
                      color: AppColors.success)
                  : const Icon(Icons.chevron_left_rounded),
              onTap: () => onOpen(pharmacy),
            ),
          ),
        ),
      ],
    );
  }
}

class _OffersView extends StatelessWidget {
  const _OffersView({required this.offers, required this.onAdd});

  final List<ProductOffer> offers;
  final Future<void> Function(Product product) onAdd;

  @override
  Widget build(BuildContext context) {
    if (offers.isEmpty) {
      return const Center(child: Text('لا توجد عروض متطابقة من الصيدليات المعتمدة.'));
    }

    final productsByName = <String, List<ProductOffer>>{};
    for (final offer in offers) {
      final key = offer.product.name.trim().toLowerCase();
      productsByName.putIfAbsent(key, () => <ProductOffer>[]).add(offer);
    }

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
      children: [
        const Text(
          'قارن نفس المنتج بين الصيدليات',
          style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
        ),
        const SizedBox(height: 8),
        ...productsByName.entries.map((entry) {
          final rows = entry.value..sort((a, b) => a.product.price.compareTo(b.product.price));
          final cheapest = rows.first.product.price;
          return Card(
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    rows.first.product.name,
                    style: const TextStyle(fontWeight: FontWeight.w700),
                  ),
                  const SizedBox(height: 8),
                  ...rows.map(
                    (offer) => ListTile(
                      dense: true,
                      title: Text(offer.pharmacy.name),
                      subtitle: Text(
                        '${offer.product.price.toStringAsFixed(0)} ريال · المتوفر ${offer.product.stock}',
                      ),
                      trailing: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          if (offer.product.price == cheapest)
                            const Padding(
                              padding: EdgeInsets.symmetric(horizontal: 6),
                              child: Icon(Icons.local_offer_rounded,
                                  color: AppColors.success, size: 18),
                            ),
                          TextButton(
                            onPressed: () => onAdd(offer.product),
                            child: const Text('أضف'),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          );
        }),
      ],
    );
  }
}
