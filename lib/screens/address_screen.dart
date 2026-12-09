import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../core/app_theme.dart';
import '../models/models.dart';
import '../state/app_state.dart';
import '../widgets/app_widgets.dart';

class AddressScreen extends StatelessWidget {
  const AddressScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final addresses = state.addresses;

    return Scaffold(
      appBar: AppBar(
        title: const Text('عناوين التوصيل'),
        actions: [
          Padding(
            padding: const EdgeInsets.only(left: 16, top: 8, bottom: 8),
            child: SoftButton(
              icon: Icons.add_rounded,
              onPressed: () => _openForm(context, state),
            ),
          ),
        ],
      ),
      body: addresses.isEmpty
          ? EmptyState(
              icon: Icons.location_off_outlined,
              title: 'لا توجد عناوين محفوظة',
              subtitle:
                  'أضف عنوان المنزل أو العمل لتوصيل طلباتك بسرعة وسهولة.',
              actionText: 'إضافة عنوان جديد',
              onAction: () => _openForm(context, state),
            )
          : ListView(
              padding: const EdgeInsets.fromLTRB(18, 4, 18, 24),
              children: [
                const Text(
                  'اختر العنوان الافتراضي ليتم استخدامه تلقائياً عند إتمام الطلب.',
                  style: TextStyle(fontSize: 12, color: AppColors.gray),
                ),
                const SizedBox(height: 14),
                ...addresses.map(
                  (address) => Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: _AddressCard(
                      address: address,
                      onEdit: () => _openForm(context, state, existing: address),
                      onDelete: () => _confirmDelete(context, state, address),
                      onSetDefault: () => state.setDefaultAddress(address),
                    ),
                  ),
                ),
                const SizedBox(height: 4),
                OutlinedButton.icon(
                  onPressed: () => _openForm(context, state),
                  icon: const Icon(Icons.add_location_alt_outlined, size: 19),
                  label: const Text('إضافة عنوان جديد'),
                ),
              ],
            ),
    );
  }

  Future<void> _openForm(BuildContext context, AppState state,
      {Address? existing}) async {
    final result = await showModalBottomSheet<Address>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      builder: (_) => _AddressFormSheet(
        userId: state.user?.id ?? 0,
        existing: existing,
      ),
    );
    if (!context.mounted || result == null) return;
    final ok = existing == null
        ? await state.addAddress(result)
        : await state.updateAddress(result);
    if (!context.mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(ok
            ? (existing == null
                ? 'تمت إضافة العنوان بنجاح'
                : 'تم تحديث العنوان بنجاح')
            : (state.lastError ?? 'تعذر حفظ العنوان، حاول مرة أخرى')),
      ),
    );
  }

  Future<void> _confirmDelete(
      BuildContext context, AppState state, Address address) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('حذف العنوان'),
        content: Text('هل تريد حذف عنوان "${address.label}"؟'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('إلغاء'),
          ),
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text('حذف',
                style: TextStyle(color: AppColors.danger)),
          ),
        ],
      ),
    );
    if (confirmed == true && context.mounted) {
      await state.deleteAddress(address);
    }
  }
}

class _AddressCard extends StatelessWidget {
  final Address address;
  final VoidCallback onEdit;
  final VoidCallback onDelete;
  final VoidCallback onSetDefault;

  const _AddressCard({
    required this.address,
    required this.onEdit,
    required this.onDelete,
    required this.onSetDefault,
  });

  @override
  Widget build(BuildContext context) {
    return AppCard(
      border: BorderSide(
          color: address.isDefault ? AppColors.primary : AppColors.line,
          width: address.isDefault ? 1.4 : 1),
      child: Column(
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 46,
                height: 46,
                decoration: BoxDecoration(
                  color: address.isDefault ? AppColors.primary : AppColors.ice,
                  borderRadius: BorderRadius.circular(13),
                ),
                child: Icon(
                  address.label == 'العمل'
                      ? Icons.business_rounded
                      : Icons.home_rounded,
                  color: address.isDefault
                      ? Colors.white
                      : AppColors.primary,
                ),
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
                                fontSize: 14,
                                fontWeight: FontWeight.w700,
                                color: AppColors.ink)),
                        if (address.isDefault) ...[
                          const SizedBox(width: 6),
                          const Pill(text: 'الافتراضي', icon: Icons.check),
                        ],
                      ],
                    ),
                    const SizedBox(height: 5),
                    Text(address.fullAddress,
                        style: const TextStyle(
                            fontSize: 12,
                            height: 1.6,
                            color: AppColors.gray)),
                    const SizedBox(height: 5),
                    Row(
                      children: [
                        const Icon(Icons.phone_rounded,
                            size: 13, color: AppColors.grayLight),
                        const SizedBox(width: 4),
                        Text(address.phone,
                            style: const TextStyle(
                                fontSize: 11.5, color: AppColors.grayLight)),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
          const Divider(height: 20),
          Row(
            children: [
              if (!address.isDefault)
                TextButton.icon(
                  onPressed: onSetDefault,
                  icon: const Icon(Icons.check_circle_outline_rounded,
                      size: 16),
                  label: const Text('تعيين كافتراضي',
                      style: TextStyle(fontSize: 11.5)),
                )
              else
                const Pill(
                  text: 'عنوان التوصيل الحالي',
                  icon: Icons.location_on_rounded,
                  color: AppColors.success,
                  background: AppColors.successSoft,
                ),
              const Spacer(),
              IconButton(
                onPressed: onEdit,
                icon: const Icon(Icons.edit_outlined,
                    size: 19, color: AppColors.primary),
              ),
              IconButton(
                onPressed: onDelete,
                icon: const Icon(Icons.delete_outline_rounded,
                    size: 19, color: AppColors.danger),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _AddressFormSheet extends StatefulWidget {
  final int userId;
  final Address? existing;

  const _AddressFormSheet({required this.userId, this.existing});

  @override
  State<_AddressFormSheet> createState() => _AddressFormSheetState();
}

class _AddressFormSheetState extends State<_AddressFormSheet> {
  late final TextEditingController _label;
  late final TextEditingController _city;
  late final TextEditingController _district;
  late final TextEditingController _street;
  late final TextEditingController _building;
  late final TextEditingController _phone;
  late bool _isDefault;
  String? _error;

  @override
  void initState() {
    super.initState();
    final existing = widget.existing;
    _label = TextEditingController(text: existing?.label ?? 'المنزل');
    _city = TextEditingController(text: existing?.city ?? 'صنعاء');
    _district = TextEditingController(text: existing?.district ?? '');
    _street = TextEditingController(text: existing?.street ?? '');
    _building = TextEditingController(text: existing?.building ?? '');
    _phone = TextEditingController(text: existing?.phone ?? '');
    _isDefault = existing?.isDefault ?? widget.userId > 0;
  }

  @override
  void dispose() {
    _label.dispose();
    _city.dispose();
    _district.dispose();
    _street.dispose();
    _building.dispose();
    _phone.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(
        bottom: MediaQuery.of(context).viewInsets.bottom,
      ),
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              widget.existing == null ? 'إضافة عنوان جديد' : 'تعديل العنوان',
              style: const TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w700,
                  color: AppColors.ink),
            ),
            const SizedBox(height: 4),
            const Text('سيستخدم المندوب هذا العنوان لتوصيل طلبك.',
                style: TextStyle(fontSize: 11.5, color: AppColors.gray)),
            const SizedBox(height: 18),
            _labelField('اسم العنوان', _label,
                hint: 'مثال: المنزل، العمل، بيت العائلة'),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                    child: _labelField('المدينة', _city, hint: 'صنعاء')),
                const SizedBox(width: 10),
                Expanded(
                    child: _labelField('الحي', _district, hint: 'حي العليا')),
              ],
            ),
            const SizedBox(height: 12),
            _labelField('اسم الشارع', _street, hint: 'طريق الملك فهد'),
            const SizedBox(height: 12),
            _labelField('المبنى / الشقة', _building,
                hint: 'مبنى 14، شقة 6', required: false),
            const SizedBox(height: 12),
            _labelField('رقم الجوال', _phone,
                hint: '05xxxxxxxx', keyboardType: TextInputType.phone),
            const SizedBox(height: 14),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              value: _isDefault,
              onChanged: (value) => setState(() => _isDefault = value),
              title: const Text('تعيين كعنوان افتراضي',
                  style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: AppColors.ink)),
              subtitle: const Text('سيتم اختياره تلقائياً عند إتمام الطلب',
                  style:
                      TextStyle(fontSize: 10.5, color: AppColors.grayLight)),
            ),
            if (_error != null) ...[
              const SizedBox(height: 6),
              Text(_error!,
                  style: const TextStyle(
                      fontSize: 11.5, color: AppColors.danger)),
            ],
            const SizedBox(height: 14),
            PrimaryButton(
              label: widget.existing == null ? 'حفظ العنوان' : 'تحديث العنوان',
              icon: Icons.check_rounded,
              onPressed: _submit,
            ),
          ],
        ),
      ),
    );
  }

  Widget _labelField(
    String label,
    TextEditingController controller, {
    String? hint,
    bool required = true,
    TextInputType? keyboardType,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(required ? '$label *' : label,
            style: const TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: AppColors.ink)),
        const SizedBox(height: 5),
        TextField(
          controller: controller,
          keyboardType: keyboardType,
          decoration: InputDecoration(
            hintText: hint,
            isDense: true,
            contentPadding:
                const EdgeInsets.symmetric(horizontal: 13, vertical: 13),
          ),
        ),
      ],
    );
  }

  void _submit() {
    if (_label.text.trim().isEmpty ||
        _city.text.trim().isEmpty ||
        _district.text.trim().isEmpty ||
        _street.text.trim().isEmpty ||
        _phone.text.trim().isEmpty) {
      setState(() => _error = 'يرجى تعبئة اسم العنوان والمدينة والحي والشارع والجوال');
      return;
    }
    final address = Address(
      id: widget.existing?.id,
      userId: widget.userId,
      label: _label.text.trim(),
      city: _city.text.trim(),
      district: _district.text.trim(),
      street: _street.text.trim(),
      building: _building.text.trim(),
      phone: _phone.text.trim(),
      isDefault: _isDefault,
    );
    Navigator.of(context).pop(address);
  }
}
