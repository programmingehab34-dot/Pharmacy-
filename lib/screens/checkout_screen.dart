import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../core/app_theme.dart';
import '../models/models.dart';
import '../state/app_state.dart';
import '../widgets/app_widgets.dart';
import '../widgets/visuals.dart';
import 'address_screen.dart';
import 'order_tracking_screen.dart';

class CheckoutScreen extends StatefulWidget {
  const CheckoutScreen({super.key});

  @override
  State<CheckoutScreen> createState() => _CheckoutScreenState();
}

class _CheckoutScreenState extends State<CheckoutScreen> {
  final _notesController = TextEditingController();
  // يُحفظ محلياً ويُعاد استخدامه بعد إغلاق الشاشة أو التطبيق.
  String? _clientOrderId;
  String _payment = 'cash';
  int? _addressId;
  bool _placing = false;
  int _step = 0;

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
      appBar: AppBar(
        title: Text(_step == 0 ? 'إتمام الطلب' : 'مراجعة الطلب'),
        leading: _step == 0
            ? null
            : IconButton(
                tooltip: 'رجوع',
                onPressed: () => setState(() => _step = 0),
                icon: const Icon(Icons.arrow_forward_rounded),
              ),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(18, 4, 18, 24),
        children: [
          _CheckoutHero(
            step: _step,
            itemCount: state.cartCount,
            total: state.cartTotal,
          ),
          const SizedBox(height: 20),
          StepProgress(
            labels: const ['التوصيل والدفع', 'المراجعة والتأكيد'],
            current: _step,
          ),
          const SizedBox(height: 20),
          AnimatedSwitcher(
            duration: const Duration(milliseconds: 320),
            switchInCurve: Curves.easeOutCubic,
            switchOutCurve: Curves.easeInCubic,
            transitionBuilder: (child, animation) {
              final slide = Tween<Offset>(
                begin: const Offset(-0.05, 0),
                end: Offset.zero,
              ).animate(CurvedAnimation(
                parent: animation,
                curve: Curves.easeOutCubic,
              ));
              return FadeTransition(
                opacity: animation,
                child: SlideTransition(position: slide, child: child),
              );
            },
            child: _step == 0
                ? _DeliveryStep(
                    key: const ValueKey('delivery-step'),
                    state: state,
                    address: address,
                    notesController: _notesController,
                    onOpenAddresses: () => _openAddresses(context),
                  )
                : _ReviewStep(
                    key: const ValueKey('review-step'),
                    state: state,
                    address: address,
                    notes: _notesController.text.trim(),
                    onOpenAddresses: () => _openAddresses(context),
                  ),
          ),
        ],
      ),
      bottomNavigationBar: SafeArea(
        top: false,
        child: Container(
          padding: const EdgeInsets.fromLTRB(18, 11, 18, 12),
          decoration: BoxDecoration(
            color: Colors.white,
            border: const Border(top: BorderSide(color: AppColors.line)),
            boxShadow: [
              BoxShadow(
                color: AppColors.ink.withOpacity(0.06),
                blurRadius: 22,
                offset: const Offset(0, -8),
              ),
            ],
          ),
          child: Row(
            children: [
              Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('الإجمالي',
                      style: TextStyle(
                          fontSize: 11.5, color: AppColors.gray)),
                  Text(
                    formatMoney(state.cartTotal),
                    style: const TextStyle(
                      fontSize: 17,
                      fontWeight: FontWeight.w800,
                      color: AppColors.primary,
                    ),
                  ),
                ],
              ),
              const SizedBox(width: 14),
              Expanded(
                child: PrimaryButton(
                  label: _step == 0
                      ? (address == null
                          ? 'أضف عنوان التوصيل'
                          : 'متابعة المراجعة')
                      : 'تأكيد الطلب',
                  icon: _step == 0
                      ? Icons.arrow_back_rounded
                      : Icons.check_circle_outline_rounded,
                  loading: _placing,
                  onPressed: _placing
                      ? null
                      : () => _onPrimary(context, state, address),
                ),
              ),
            ],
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

  Future<void> _onPrimary(
      BuildContext context, AppState state, Address? address) async {
    if (_step == 0) {
      if (address == null) {
        await _openAddresses(context);
        return;
      }
      setState(() => _step = 1);
      return;
    }
    if (address == null) {
      setState(() => _step = 0);
      return;
    }
    await _placeOrder(context, state, address);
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
      final clientOrderId =
          _clientOrderId ?? await state.ensureCheckoutToken();
      _clientOrderId = clientOrderId;
      final order = await state.placeOrder(
        address: address,
        paymentMethod: _payment,
        notes: _notesController.text.trim(),
        clientOrderId: clientOrderId,
      );
      if (!mounted) return;
      if (order == null) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(state.lastError ?? 'تعذر إنشاء الطلب، حاول مرة أخرى'),
          ),
        );
        return;
      }
      _clientOrderId = null;
      if (!mounted) return;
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

// ------------------------------------------------------------------ hero

class _CheckoutHero extends StatelessWidget {
  final int step;
  final int itemCount;
  final double total;

  const _CheckoutHero({
    required this.step,
    required this.itemCount,
    required this.total,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(18),
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        gradient: AppGradients.night,
        borderRadius: BorderRadius.circular(26),
        boxShadow: AppShadows.floating,
      ),
      child: Stack(
        children: [
          Positioned(
            top: -48,
            left: -36,
            child: GlowOrb(size: 150, opacity: 0.08),
          ),
          Positioned(
            bottom: -58,
            right: -26,
            child: GlowOrb(size: 160, color: AppColors.gold, opacity: 0.12),
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    width: 52,
                    height: 52,
                    decoration: BoxDecoration(
                      color: Colors.white.withOpacity(0.12),
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(
                          color: Colors.white.withOpacity(0.18)),
                    ),
                    child: const Icon(Icons.local_mall_rounded,
                        color: Colors.white, size: 26),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'الخطوة ${step + 1} من 2',
                          style: TextStyle(
                            color: AppColors.goldLight.withOpacity(0.95),
                            fontSize: 11.5,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          step == 0 ? 'توصيلك، بطريقتك' : 'كل شيء جاهز',
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 19,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          step == 0
                              ? 'عنوان واضح ودفع عند الاستلام'
                              : 'راجع التفاصيل ثم أكّد طلبك',
                          style: TextStyle(
                            color: Colors.white.withOpacity(0.72),
                            fontSize: 12,
                          ),
                        ),
                      ],
                    ),
                  ),
                  _HeroPill(
                    icon: Icons.schedule_rounded,
                    text: '30–45 د',
                  ),
                ],
              ),
              const SizedBox(height: 16),
              Container(
                  height: 1, color: Colors.white.withOpacity(0.12)),
              const SizedBox(height: 12),
              Row(
                children: [
                  _HeroStat(
                    icon: Icons.inventory_2_rounded,
                    label: 'المنتجات',
                    value: '$itemCount',
                  ),
                  const SizedBox(width: 24),
                  _HeroStat(
                    icon: Icons.payments_rounded,
                    label: 'الإجمالي',
                    value: formatMoney(total),
                  ),
                ],
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _HeroPill extends StatelessWidget {
  final IconData icon;
  final String text;

  const _HeroPill({required this.icon, required this.text});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.10),
        borderRadius: BorderRadius.circular(99),
        border: Border.all(color: Colors.white.withOpacity(0.16)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 13, color: AppColors.goldLight),
          const SizedBox(width: 4),
          Text(text,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 10.5,
                fontWeight: FontWeight.w700,
              )),
        ],
      ),
    );
  }
}

class _HeroStat extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;

  const _HeroStat({
    required this.icon,
    required this.label,
    required this.value,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 34,
          height: 34,
          decoration: BoxDecoration(
            color: Colors.white.withOpacity(0.10),
            borderRadius: BorderRadius.circular(10),
          ),
          child: Icon(icon, size: 17, color: Colors.white),
        ),
        const SizedBox(width: 8),
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(label,
                style: TextStyle(
                  color: Colors.white.withOpacity(0.64),
                  fontSize: 10.5,
                )),
            Text(value,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 13.5,
                  fontWeight: FontWeight.w700,
                )),
          ],
        ),
      ],
    );
  }
}

// --------------------------------------------------------------- step one

class _DeliveryStep extends StatelessWidget {
  final AppState state;
  final Address? address;
  final TextEditingController notesController;
  final VoidCallback onOpenAddresses;

  const _DeliveryStep({
    super.key,
    required this.state,
    required this.address,
    required this.notesController,
    required this.onOpenAddresses,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _SectionLabel(
          icon: Icons.location_on_rounded,
          title: 'عنوان التوصيل',
          actionText: address == null ? null : 'تغيير',
          onAction: address == null ? null : onOpenAddresses,
        ),
        const SizedBox(height: 10),
        if (address == null)
          _AddAddressCard(onTap: onOpenAddresses)
        else
          _AddressCard(address: address!, onTap: onOpenAddresses),
        const SizedBox(height: 20),
        const _SectionLabel(
          icon: Icons.schedule_rounded,
          title: 'وقت التوصيل',
        ),
        const SizedBox(height: 10),
        _DeliveryEtaCard(state: state),
        const SizedBox(height: 20),
        const _SectionLabel(
          icon: Icons.payments_rounded,
          title: 'طريقة الدفع',
        ),
        const SizedBox(height: 10),
        const _PaymentCard(),
        const SizedBox(height: 20),
        _SectionLabel(
          icon: Icons.sticky_note_2_rounded,
          title: 'ملاحظات الطلب',
          trailing: 'اختياري',
        ),
        const SizedBox(height: 10),
        TextField(
          controller: notesController,
          maxLines: 3,
          decoration: const InputDecoration(
            hintText: 'أي تعليمات إضافية للمندوب أو الصيدلاني...',
          ),
        ),
        const SizedBox(height: 18),
        const _TrustStrip(),
      ],
    );
  }
}

class _SectionLabel extends StatelessWidget {
  final IconData icon;
  final String title;
  final String? trailing;
  final String? actionText;
  final VoidCallback? onAction;

  const _SectionLabel({
    required this.icon,
    required this.title,
    this.trailing,
    this.actionText,
    this.onAction,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Container(
          width: 30,
          height: 30,
          decoration: BoxDecoration(
            gradient: AppGradients.ice,
            borderRadius: BorderRadius.circular(9),
            border: Border.all(color: AppColors.iceDeep),
          ),
          child: Icon(icon, size: 16, color: AppColors.primary),
        ),
        const SizedBox(width: 8),
        Text(title,
            style: const TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.w700,
              color: AppColors.ink,
            )),
        if (trailing != null) ...[
          const SizedBox(width: 6),
          Text(trailing!,
              style: const TextStyle(
                fontSize: 11.5,
                color: AppColors.grayLight,
              )),
        ],
        const Spacer(),
        if (actionText != null)
          TextButton(
            onPressed: onAction,
            style: TextButton.styleFrom(
              minimumSize: const Size(0, 34),
              padding: const EdgeInsets.symmetric(horizontal: 8),
              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
              textStyle: const TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w700,
              ),
            ),
            child: Text(actionText!),
          ),
      ],
    );
  }
}

class _AddAddressCard extends StatelessWidget {
  final VoidCallback onTap;

  const _AddAddressCard({required this.onTap});

  @override
  Widget build(BuildContext context) {
    return AppCard(
      onTap: onTap,
      border: const BorderSide(color: AppColors.primary, width: 1.4),
      color: AppColors.ice.withOpacity(0.35),
      child: Row(
        children: [
          Container(
            width: 46,
            height: 46,
            decoration: BoxDecoration(
              gradient: AppGradients.nightSoft,
              borderRadius: BorderRadius.circular(14),
              boxShadow: AppShadows.primary,
            ),
            child: const Icon(Icons.add_location_alt_rounded,
                color: Colors.white, size: 23),
          ),
          const SizedBox(width: 12),
          const Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('أضف عنوان التوصيل',
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                      color: AppColors.ink,
                    )),
                SizedBox(height: 2),
                Text('حدّد المدينة والحي والشارع لإكمال طلبك',
                    style: TextStyle(
                      fontSize: 12,
                      color: AppColors.gray,
                    )),
              ],
            ),
          ),
          const Icon(Icons.arrow_back_ios_new_rounded,
              size: 14, color: AppColors.primary),
        ],
      ),
    );
  }
}

class _AddressCard extends StatelessWidget {
  final Address address;
  final VoidCallback onTap;

  const _AddressCard({required this.address, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return AppCard(
      onTap: onTap,
      color: Colors.white,
      border: BorderSide(color: AppColors.primary.withOpacity(0.20)),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 46,
            height: 46,
            decoration: BoxDecoration(
              gradient: AppGradients.ice,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: AppColors.iceDeep),
            ),
            child: const Icon(Icons.location_on_rounded,
                color: AppColors.primary, size: 23),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Flexible(
                      child: Text(address.label,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w700,
                            color: AppColors.ink,
                          )),
                    ),
                    if (address.isDefault) ...[
                      const SizedBox(width: 6),
                      const Pill(text: 'افتراضي', icon: Icons.check),
                    ],
                  ],
                ),
                const SizedBox(height: 4),
                Text(address.fullAddress,
                    style: const TextStyle(
                      fontSize: 12.5,
                      height: 1.6,
                      color: AppColors.gray,
                    )),
                const SizedBox(height: 3),
                Row(
                  children: [
                    const Icon(Icons.phone_rounded,
                        size: 13, color: AppColors.grayLight),
                    const SizedBox(width: 4),
                    Text(address.phone,
                        style: const TextStyle(
                          fontSize: 12,
                          color: AppColors.grayLight,
                        )),
                  ],
                ),
              ],
            ),
          ),
          const Icon(Icons.edit_outlined,
              size: 17, color: AppColors.grayLight),
        ],
      ),
    );
  }
}

class _DeliveryEtaCard extends StatelessWidget {
  final AppState state;

  const _DeliveryEtaCard({required this.state});

  @override
  Widget build(BuildContext context) {
    final threshold = state.freeDeliveryThreshold;
    final subtotal = state.cartSubtotal;
    final remaining = threshold - subtotal;
    final free = state.deliveryFee == 0;
    final progress = threshold <= 0
        ? 1.0
        : (subtotal / threshold).clamp(0.0, 1.0).toDouble();

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        gradient: AppGradients.mint,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppColors.success.withOpacity(0.18)),
      ),
      child: Column(
        children: [
          Row(
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: Colors.white.withOpacity(0.72),
                  borderRadius: BorderRadius.circular(13),
                  border: Border.all(
                      color: AppColors.success.withOpacity(0.16)),
                ),
                child: const Icon(Icons.delivery_dining_rounded,
                    color: AppColors.successText, size: 23),
              ),
              const SizedBox(width: 11),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('التوصيل المتوقع',
                        style: TextStyle(
                          fontSize: 11.5,
                          color: AppColors.successText,
                        )),
                    const Text('خلال 30 – 45 دقيقة',
                        style: TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w800,
                          color: AppColors.ink,
                        )),
                  ],
                ),
              ),
              Pill(
                text: free ? 'مجاني' : formatMoney(state.deliveryFee),
                icon: free ? Icons.check_circle_rounded : Icons.payments,
                color: free ? AppColors.successText : AppColors.ink,
                background:
                    free ? Colors.white.withOpacity(0.72) : Colors.white,
              ),
            ],
          ),
          if (!free && threshold > 0) ...[
            const SizedBox(height: 12),
            ClipRRect(
              borderRadius: BorderRadius.circular(99),
              child: LinearProgressIndicator(
                value: progress,
                minHeight: 6,
                backgroundColor: Colors.white.withOpacity(0.7),
                valueColor: const AlwaysStoppedAnimation<Color>(
                    AppColors.success),
              ),
            ),
            const SizedBox(height: 6),
            Align(
              alignment: AlignmentDirectional.centerStart,
              child: Text(
                remaining > 0
                    ? 'أضف ${formatMoney(remaining)} واحصل على توصيل مجاني'
                    : 'أضف منتجاً واحداً لتحصل على توصيل مجاني',
                style: const TextStyle(
                  fontSize: 11.5,
                  color: AppColors.successText,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _PaymentCard extends StatelessWidget {
  const _PaymentCard();

  @override
  Widget build(BuildContext context) {
    return AppCard(
      border: BorderSide(color: AppColors.primary.withOpacity(0.20)),
      color: Colors.white,
      child: Row(
        children: [
          Container(
            width: 46,
            height: 46,
            decoration: BoxDecoration(
              gradient: AppGradients.nightSoft,
              borderRadius: BorderRadius.circular(14),
              boxShadow: AppShadows.primary,
            ),
            child: const Icon(Icons.payments_rounded,
                size: 22, color: Colors.white),
          ),
          const SizedBox(width: 12),
          const Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('الدفع عند الاستلام',
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                      color: AppColors.ink,
                    )),
                SizedBox(height: 2),
                Text('ادفع نقداً للمندوب عند وصول الطلب',
                    style: TextStyle(
                      fontSize: 12,
                      color: AppColors.gray,
                    )),
              ],
            ),
          ),
          Container(
            width: 24,
            height: 24,
            decoration: const BoxDecoration(
              color: AppColors.primary,
              shape: BoxShape.circle,
            ),
            child: const Icon(Icons.check_rounded,
                size: 15, color: Colors.white),
          ),
        ],
      ),
    );
  }
}

// --------------------------------------------------------------- step two

class _ReviewStep extends StatelessWidget {
  final AppState state;
  final Address? address;
  final String notes;
  final VoidCallback onOpenAddresses;

  const _ReviewStep({
    super.key,
    required this.state,
    required this.address,
    required this.notes,
    required this.onOpenAddresses,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _SectionLabel(
          icon: Icons.receipt_long_rounded,
          title: 'منتجات الطلب',
          trailing: '${state.cartCount} قطعة',
        ),
        const SizedBox(height: 10),
        AppCard(
          child: Column(
            children: [
              for (var i = 0; i < state.cart.length; i++) ...[
                if (i > 0) const Divider(height: 18),
                _ReviewItemRow(item: state.cart[i]),
              ],
            ],
          ),
        ),
        const SizedBox(height: 20),
        _SectionLabel(
          icon: Icons.location_on_rounded,
          title: 'عنوان التوصيل',
          actionText: 'تغيير',
          onAction: onOpenAddresses,
        ),
        const SizedBox(height: 10),
        if (address != null) _AddressMini(address: address!),
        const SizedBox(height: 20),
        const _SectionLabel(
          icon: Icons.payments_rounded,
          title: 'طريقة الدفع',
        ),
        const SizedBox(height: 10),
        const _PaymentMini(),
        if (notes.isNotEmpty) ...[
          const SizedBox(height: 20),
          const _SectionLabel(
            icon: Icons.sticky_note_2_rounded,
            title: 'ملاحظاتك',
          ),
          const SizedBox(height: 10),
          AppCard(
            color: AppColors.goldSoft,
            border: const BorderSide(color: AppColors.goldLight),
            child: Text(notes,
                style: const TextStyle(
                  fontSize: 12.5,
                  height: 1.65,
                  color: AppColors.ink,
                )),
          ),
        ],
        const SizedBox(height: 20),
        const _SectionLabel(
          icon: Icons.summarize_rounded,
          title: 'ملخص الدفع',
        ),
        const SizedBox(height: 10),
        _TotalsCard(state: state),
        const SizedBox(height: 16),
        const _TrustStrip(),
      ],
    );
  }
}

class _ReviewItemRow extends StatelessWidget {
  final CartItem item;

  const _ReviewItemRow({required this.item});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        SizedBox(
          width: 44,
          height: 44,
          child: ProductImage(
            product: item.product,
            radius: BorderRadius.circular(11),
            iconSize: 21,
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(item.product.name,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 12.5,
                    height: 1.35,
                    fontWeight: FontWeight.w600,
                    color: AppColors.ink,
                  )),
              const SizedBox(height: 2),
              Text('${formatMoney(item.product.price)} × ${item.quantity}',
                  style: const TextStyle(
                    fontSize: 11.5,
                    color: AppColors.grayLight,
                  )),
            ],
          ),
        ),
        const SizedBox(width: 8),
        Text(formatMoney(item.lineTotal),
            style: const TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w700,
              color: AppColors.primary,
            )),
      ],
    );
  }
}

class _AddressMini extends StatelessWidget {
  final Address address;

  const _AddressMini({required this.address});

  @override
  Widget build(BuildContext context) {
    return AppCard(
      child: Row(
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              gradient: AppGradients.ice,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: AppColors.iceDeep),
            ),
            child: const Icon(Icons.location_on_rounded,
                size: 20, color: AppColors.primary),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(address.label,
                    style: const TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                      color: AppColors.ink,
                    )),
                const SizedBox(height: 2),
                Text(address.fullAddress,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 12,
                      height: 1.5,
                      color: AppColors.gray,
                    )),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _PaymentMini extends StatelessWidget {
  const _PaymentMini();

  @override
  Widget build(BuildContext context) {
    return AppCard(
      child: Row(
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              gradient: AppGradients.mint,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                  color: AppColors.success.withOpacity(0.16)),
            ),
            child: const Icon(Icons.payments_rounded,
                size: 20, color: AppColors.successText),
          ),
          const SizedBox(width: 10),
          const Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('الدفع عند الاستلام',
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                      color: AppColors.ink,
                    )),
                SizedBox(height: 2),
                Text('ادفع نقداً للمندوب عند وصول الطلب',
                    style: TextStyle(
                      fontSize: 12,
                      color: AppColors.gray,
                    )),
              ],
            ),
          ),
          const Icon(Icons.verified_user_rounded,
              size: 20, color: AppColors.successText),
        ],
      ),
    );
  }
}

class _TotalsCard extends StatelessWidget {
  final AppState state;

  const _TotalsCard({required this.state});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColors.line),
        boxShadow: AppShadows.card,
      ),
      child: Column(
        children: [
          _row('المجموع الفرعي', formatMoney(state.cartSubtotal)),
          const SizedBox(height: 8),
          _row(
            'التوصيل',
            state.deliveryFee == 0
                ? 'مجاني'
                : formatMoney(state.deliveryFee),
            color: state.deliveryFee == 0
                ? AppColors.successText
                : AppColors.ink,
          ),
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 12),
            child: Divider(height: 1),
          ),
          Row(
            children: [
              const Text('الإجمالي',
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                    color: AppColors.ink,
                  )),
              const Spacer(),
              Text(formatMoney(state.cartTotal),
                  style: const TextStyle(
                    fontSize: 21,
                    fontWeight: FontWeight.w800,
                    color: AppColors.primary,
                  )),
            ],
          ),
          const SizedBox(height: 10),
          Container(
            padding: const EdgeInsets.symmetric(
                horizontal: 10, vertical: 8),
            decoration: BoxDecoration(
              color: AppColors.ice.withOpacity(0.5),
              borderRadius: BorderRadius.circular(11),
              border: Border.all(color: AppColors.iceDeep),
            ),
            child: const Row(
              children: [
                Icon(Icons.lock_rounded,
                    size: 14, color: AppColors.primary),
                SizedBox(width: 6),
                Expanded(
                  child: Text(
                    'لا يوجد دفع إلكتروني. لن يُخصم أي مبلغ قبل التسليم.',
                    style: TextStyle(
                      fontSize: 11.5,
                      color: AppColors.primaryDark,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _row(String label, String value, {Color? color}) {
    return Row(
      children: [
        Text(label,
            style: const TextStyle(
              fontSize: 12.5,
              color: AppColors.gray,
            )),
        const Spacer(),
        Text(value,
            style: TextStyle(
              fontSize: 12.5,
              fontWeight: FontWeight.w700,
              color: color ?? AppColors.ink,
            )),
      ],
    );
  }
}

// ------------------------------------------------------------------ shared

class _TrustStrip extends StatelessWidget {
  const _TrustStrip();

  @override
  Widget build(BuildContext context) {
    return const Wrap(
      spacing: 10,
      runSpacing: 8,
      children: [
        _TrustItem(
            icon: Icons.verified_user_rounded, text: 'منتجات أصلية'),
        _TrustItem(
            icon: Icons.medical_services_rounded, text: 'مراجعة صيدلاني'),
        _TrustItem(
            icon: Icons.local_shipping_rounded, text: 'توصيل سريع'),
      ],
    );
  }
}

class _TrustItem extends StatelessWidget {
  final IconData icon;
  final String text;

  const _TrustItem({required this.icon, required this.text});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: AppColors.line),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 14, color: AppColors.successText),
          const SizedBox(width: 5),
          Text(text,
              style: const TextStyle(
                fontSize: 11.5,
                fontWeight: FontWeight.w600,
                color: AppColors.gray,
              )),
        ],
      ),
    );
  }
}
