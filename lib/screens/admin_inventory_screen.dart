import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../core/app_theme.dart';
import '../models/models.dart';
import '../state/app_state.dart';
import '../widgets/app_widgets.dart';

class AdminInventoryScreen extends StatefulWidget {
  const AdminInventoryScreen({super.key});

  @override
  State<AdminInventoryScreen> createState() => _AdminInventoryScreenState();
}

class _AdminInventoryScreenState extends State<AdminInventoryScreen> {
  String _query = '';

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final products = state.products
        .where((product) =>
            product.name.contains(_query.trim()) ||
            product.category.contains(_query.trim()))
        .toList();
    final lowStock =
        state.products.where((product) => product.stock <= 5).length;
    final outOfStock =
        state.products.where((product) => product.stock == 0).length;

    return Scaffold(
      appBar: AppBar(title: const Text('إدارة المخزون')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(18, 4, 18, 26),
        children: [
          Row(
            children: [
              Expanded(
                child: _StatCard(
                  icon: Icons.inventory_2_rounded,
                  label: 'إجمالي المنتجات',
                  value: '${state.products.length}',
                  color: AppColors.primary,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _StatCard(
                  icon: Icons.warning_amber_rounded,
                  label: 'مخزون منخفض',
                  value: '$lowStock',
                  color: AppColors.warning,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _StatCard(
                  icon: Icons.remove_shopping_cart_rounded,
                  label: 'نفد المخزون',
                  value: '$outOfStock',
                  color: AppColors.danger,
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          AppSearchField(
            hint: 'ابحث عن منتج أو قسم...',
            onChanged: (value) => setState(() => _query = value),
          ),
          const SizedBox(height: 16),
          if (products.isEmpty)
            const EmptyState(
              icon: Icons.inventory_2_outlined,
              title: 'لا توجد منتجات',
              subtitle: 'لم نجد منتجات تطابق بحثك.',
            )
          else
            ...products.map(
              (product) => Padding(
                padding: const EdgeInsets.only(bottom: 9),
                child: _InventoryTile(product: product),
              ),
            ),
        ],
      ),
    );
  }
}

class _StatCard extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;
  final Color color;

  const _StatCard({
    required this.icon,
    required this.label,
    required this.value,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return AppCard(
      padding: const EdgeInsets.all(11),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 19, color: color),
          const SizedBox(height: 7),
          Text(value,
              style: const TextStyle(
                  fontSize: 17,
                  fontWeight: FontWeight.w700,
                  color: AppColors.ink)),
          Text(label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                  fontSize: 8.5, color: AppColors.grayLight)),
        ],
      ),
    );
  }
}

class _InventoryTile extends StatelessWidget {
  final Product product;

  const _InventoryTile({required this.product});

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final stock = product.stock;
    final color = stock == 0
        ? AppColors.danger
        : stock <= 5
            ? AppColors.warning
            : AppColors.success;

    return AppCard(
      padding: const EdgeInsets.all(11),
      child: Row(
        children: [
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              color: AppColors.ice,
              borderRadius: BorderRadius.circular(11),
            ),
            child: Icon(AppCategories.iconFor(product.category),
                size: 21, color: AppColors.primary),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(product.name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w600,
                        color: AppColors.ink)),
                const SizedBox(height: 2),
                Row(
                  children: [
                    Text(product.category,
                        style: const TextStyle(
                            fontSize: 9.5, color: AppColors.grayLight)),
                    const SizedBox(width: 6),
                    Text('• ${formatMoney(product.price)}',
                        style: const TextStyle(
                            fontSize: 9.5, color: AppColors.grayLight)),
                  ],
                ),
                const SizedBox(height: 4),
                Pill(
                  text: '$stock عبوة متوفرة',
                  icon: Icons.inventory_rounded,
                  color: color,
                  background: color.withOpacity(0.1),
                ),
              ],
            ),
          ),
          const SizedBox(width: 6),
          Row(
            children: [
              _stepButton(
                Icons.remove_rounded,
                stock > 0
                    ? () => state.updateProductStock(product, stock - 1)
                    : null,
              ),
              SizedBox(
                width: 34,
                child: Text('$stock',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                        color: color)),
              ),
              _stepButton(
                Icons.add_rounded,
                () => state.updateProductStock(product, stock + 1),
              ),
            ],
          ),
          IconButton(
            onPressed: () => _editStock(context, state),
            icon: const Icon(Icons.edit_outlined,
                size: 18, color: AppColors.primary),
          ),
        ],
      ),
    );
  }

  Widget _stepButton(IconData icon, VoidCallback? onTap) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(8),
      child: Container(
        width: 27,
        height: 27,
        decoration: BoxDecoration(
          color: onTap == null ? AppColors.bg : AppColors.ice,
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: AppColors.line),
        ),
        child: Icon(icon,
            size: 15,
            color: onTap == null
                ? AppColors.grayLight
                : AppColors.primary),
      ),
    );
  }

  Future<void> _editStock(BuildContext context, AppState state) async {
    final controller =
        TextEditingController(text: '${product.stock}');
    final result = await showDialog<int>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text('تعديل مخزون ${product.name}',
            style: const TextStyle(fontSize: 16)),
        content: TextField(
          controller: controller,
          keyboardType: TextInputType.number,
          autofocus: true,
          decoration: const InputDecoration(
            labelText: 'الكمية المتوفرة',
            prefixIcon: Icon(Icons.inventory_2_outlined, size: 20),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(),
            child: const Text('إلغاء'),
          ),
          TextButton(
            onPressed: () => Navigator.of(dialogContext)
                .pop(int.tryParse(controller.text.trim()) ?? product.stock),
            child: const Text('حفظ'),
          ),
        ],
      ),
    );
    controller.dispose();
    if (result == null) return;
    final ok = await state.updateProductStock(product, result < 0 ? 0 : result);
    if (!context.mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(ok
            ? 'تم تحديث مخزون ${product.name}'
            : (state.lastError ?? 'تعذر تحديث المخزون، حاول مرة أخرى')),
      ),
    );
  }
}
