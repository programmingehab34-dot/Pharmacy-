import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../core/app_theme.dart';
import '../models/models.dart';
import '../state/app_state.dart';
import '../widgets/app_widgets.dart';
import 'address_screen.dart';
import 'add_card_screen.dart';
import 'order_tracking_screen.dart';

class CheckoutScreen extends StatefulWidget {
  const CheckoutScreen({super.key});

  @override
  State<CheckoutScreen> createState() => _CheckoutScreenState();
}

class _CheckoutScreenState extends State<CheckoutScreen> {
  final _notesController = TextEditingController();
  String _payment = 'cash';
  int? _addressId;
  bool _placing = false;

  @override
  void dispose() {
    _notesController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final address = _selectedAddress(state);

    if (state.cart.isEmpty) {
      return Scaffold(
        appBar: AppBar(title: const Text('إتمام الطلب')),
        body: const EmptyState(
          icon: Icons.shopping_bag_outlined,
          title: 'لا يوجد طلب',
          subtitle: 'سلتك فارغة، أضف منتجات أولاً ثم عد لإتمام الطلب.',
        ),
      );
    }

    return Scaffold(
      appBar: AppBar(title: const Text('إتمام الطلب')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(18, 4, 18, 22),
        children: [
          const _StepTitle(number: '1', title: 'عنوان التوصيل'),
          const SizedBox(height: 9),
          if (address == null)
            AppCard(
              onTap: () => _openAddresses(context),
              child: Row(
                children: [
                  Container(
                    width: 42,
                    height: 42,
                    decoration: BoxDecoration(
                      color: AppColors.ice,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: const Icon(Icons.add_location_alt_rounded,
                        color: AppColors.primary),
                  ),
                  const SizedBox(width: 11),
                  const Expanded(
                    child: Text('أضف عنوان توصيل لإكمال الطلب',
                        style: TextStyle(
                            fontSize: 13, fontWeight: FontWeight.w600)),
                  ),
                  const Icon(Icons.arrow_back_ios_new_rounded,
                      size: 14, color: AppColors.grayLight),
                ],
              ),
            )
          else
            AppCard(
              onTap: () => _openAddresses(context),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    width: 42,
                    height: 42,
                    decoration: BoxDecoration(
                      color: AppColors.ice,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: const Icon(Icons.location_on_rounded,
                        color: AppColors.primary),
                  ),
                  const SizedBox(width: 11),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Text(address.label,
                                style: const TextStyle(
                                    fontSize: 13.5,
                                    fontWeight: FontWeight.w700)),
                            const SizedBox(width: 6),
                            const Pill(text: 'افتراضي', icon: Icons.check),
                          ],
                        ),
                        const SizedBox(height: 4),
                        Text(address.fullAddress,
                            style: const TextStyle(
                                fontSize: 11.5,
                                height: 1.55,
                                color: AppColors.gray)),
                        const SizedBox(height: 3),
                        Text(address.phone,
                            style: const TextStyle(
                                fontSize: 11.5,
                                color: AppColors.grayLight)),
                      ],
                    ),
                  ),
                  const Icon(Icons.edit_outlined,
                      size: 17, color: AppColors.grayLight),
                ],
              ),
            ),
          const SizedBox(height: 18),
          const _StepTitle(number: '2', title: 'طريقة الدفع'),
          const SizedBox(height: 9),
          _PaymentTile(
            value: 'cash',
            groupValue: _payment,
            title: 'الدفع عند الاستلام',
            subtitle: 'ادفع نقداً للمندوب عند وصول الطلب',
            icon: Icons.payments_outlined,
            onChanged: (value) => setState(() => _payment = value),
          ),
          const SizedBox(height: 8),
          _PaymentTile(
            value: 'card',
            groupValue: _payment,
            title: 'بطاقة مدى / فيزا',
            subtitle: state.cards.isEmpty
                ? 'أضف بطاقة دفع آمنة'
                : 'تنتهي بـ ${state.cards.first.last4} • ${state.cards.first.brand}',
            icon: Icons.credit_card_rounded,
            onChanged: (value) => setState(() => _payment = value),
            trailing: state.cards.isEmpty
                ? TextButton(
                    onPressed: () => Navigator.of(context).push(
                      MaterialPageRoute(
                          builder: (_) => const AddCardScreen()),
                    ),
                    child: const Text('إضافة'),
                  )
                : null,
          ),
          const SizedBox(height: 8),
          _PaymentTile(
            value: 'wallet',
            groupValue: _payment,
            title: 'المحفظة الإلكترونية',
            subtitle: 'جوالي / محفظة العلا فارما',
            icon: Icons.account_balance_wallet_outlined,
            onChanged: (value) => setState(() => _payment = value),
          ),
          const SizedBox(height: 18),
          const _StepTitle(number: '3', title: 'ملاحظات الطلب'),
          const SizedBox(height: 9),
          TextField(
            controller: _notesController,
            maxLines: 3,
            decoration: const InputDecoration(
              hintText: 'أي تعليمات إضافية للمندوب أو الصيدلاني...',
            ),
          ),
          const SizedBox(height: 18),
          const _StepTitle(number: '4', title: 'ملخص الطلب'),
          const SizedBox(height: 9),
          AppCard(
            child: Column(
              children: [
                ...state.cart.map(
                  (item) => Padding(
                    padding: const EdgeInsets.only(bottom: 9),
                    child: Row(
                      children: [
                        Container(
                          width: 34,
                          height: 34,
                          decoration: BoxDecoration(
                            color: AppColors.ice,
                            borderRadius: BorderRadius.circular(9),
                          ),
                          child: Icon(
                              AppCategories.iconFor(item.product.category),
                              size: 17,
                              color: AppColors.primary),
                        ),
                        const SizedBox(width: 9),
                        Expanded(
                          child: Text(
                            '${item.product.name} × ${item.quantity}',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                                fontSize: 11.5, color: AppColors.gray),
                          ),
                        ),
                        Text(formatMoney(item.lineTotal),
                            style: const TextStyle(
                                fontSize: 11.5,
                                fontWeight: FontWeight.w600)),
                      ],
                    ),
                  ),
                ),
                const Divider(height: 18),
                _summaryRow('المجموع الفرعي', formatMoney(state.cartSubtotal)),
                _summaryRow(
                  'التوصيل',
                  state.deliveryFee == 0
                      ? 'مجاني'
                      : formatMoney(state.deliveryFee),
                  color: state.deliveryFee == 0 ? AppColors.success : null,
                ),
                const Divider(height: 18),
                Row(
                  children: [
                    const Text('الإجمالي',
                        style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w700)),
                    const Spacer(),
                    Text(formatMoney(state.cartTotal),
                        style: const TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.w700,
                            color: AppColors.primary)),
                  ],
                ),
              ],
            ),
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
          child: PrimaryButton(
            label: address == null
                ? 'أضف عنوان التوصيل أولاً'
                : 'تأكيد الطلب • ${formatMoney(state.cartTotal)}',
            icon: Icons.check_circle_outline_rounded,
            loading: _placing,
            onPressed: address == null
                ? () => _openAddresses(context)
                : () => _placeOrder(context, state, address),
          ),
        ),
      ),
    );
  }

  Address? _selectedAddress(AppState state) {
    if (state.addresses.isEmpty) return null;
    if (_addressId != null) {
      for (final address in state.addresses) {
        if (address.id == _addressId) return address;
      }
    }
    return state.defaultAddress;
  }

  Widget _summaryRow(String label, String value, {Color? color}) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 3),
      child: Row(
        children: [
          Text(label,
              style: const TextStyle(fontSize: 12, color: AppColors.gray)),
          const Spacer(),
          Text(value,
              style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: color ?? AppColors.ink)),
        ],
      ),
    );
  }

  Future<void> _openAddresses(BuildContext context) async {
    await Navigator.of(context).push(
      MaterialPageRoute(builder: (_) => const AddressScreen()),
    );
    if (!mounted) return;
    setState(() {});
  }

  Future<void> _placeOrder(
      BuildContext context, AppState state, Address address) async {
    setState(() => _placing = true);
    try {
      final order = await state.placeOrder(
        address: address,
        paymentMethod: _payment,
        notes: _notesController.text.trim(),
      );
      if (!mounted) return;
      if (order == null) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('تعذر إنشاء الطلب، حاول مرة أخرى')),
        );
        return;
      }
      Navigator.of(context).pushReplacement(
        MaterialPageRoute(
          builder: (_) => OrderTrackingScreen(orderId: order.id),
        ),
      );
    } finally {
      if (mounted) setState(() => _placing = false);
    }
  }
}

class _StepTitle extends StatelessWidget {
  final String number;
  final String title;

  const _StepTitle({required this.number, required this.title});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Container(
          width: 24,
          height: 24,
          decoration: const BoxDecoration(
            color: AppColors.primary,
            shape: BoxShape.circle,
          ),
          alignment: Alignment.center,
          child: Text(number,
              style: const TextStyle(
                  color: Colors.white,
                  fontSize: 11,
                  fontWeight: FontWeight.w700)),
        ),
        const SizedBox(width: 8),
        Text(title,
            style: const TextStyle(
                fontSize: 14.5,
                fontWeight: FontWeight.w700,
                color: AppColors.ink)),
      ],
    );
  }
}

class _PaymentTile extends StatelessWidget {
  final String value;
  final String groupValue;
  final String title;
  final String subtitle;
  final IconData icon;
  final ValueChanged<String> onChanged;
  final Widget? trailing;

  const _PaymentTile({
    required this.value,
    required this.groupValue,
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.onChanged,
    this.trailing,
  });

  @override
  Widget build(BuildContext context) {
    final selected = value == groupValue;
    return AppCard(
      onTap: () => onChanged(value),
      border: BorderSide(
          color: selected ? AppColors.primary : AppColors.line,
          width: selected ? 1.5 : 1),
      color: selected ? AppColors.ice.withOpacity(0.45) : Colors.white,
      padding: const EdgeInsets.all(12),
      child: Row(
        children: [
          Container(
            width: 42,
            height: 42,
            decoration: BoxDecoration(
              color: selected ? AppColors.primary : AppColors.ice,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(icon,
                size: 21,
                color: selected ? Colors.white : AppColors.primary),
          ),
          const SizedBox(width: 11),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title,
                    style: const TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w600,
                        color: AppColors.ink)),
                const SizedBox(height: 2),
                Text(subtitle,
                    style: const TextStyle(
                        fontSize: 10.5, color: AppColors.grayLight)),
              ],
            ),
          ),
          trailing ??
              Container(
                width: 20,
                height: 20,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(
                      color: selected ? AppColors.primary : AppColors.line,
                      width: 1.5),
                ),
                child: selected
                    ? const Center(
                        child: Icon(Icons.check_rounded,
                            size: 13, color: AppColors.primary))
                    : null,
              ),
        ],
      ),
    );
  }
}
