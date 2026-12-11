import 'package:flutter/material.dart';
import 'package:geocoding/geocoding.dart';
import 'package:geolocator/geolocator.dart';
import 'package:provider/provider.dart';

import '../core/app_theme.dart';
import '../models/models.dart';
import '../state/app_state.dart';
import '../widgets/app_feedback.dart';
import '../widgets/app_widgets.dart';
import '../widgets/visuals.dart';

class AddressScreen extends StatelessWidget {
  const AddressScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final addresses = state.addresses;
    final defaultAddress = state.defaultAddress;

    return Scaffold(
      appBar: AppBar(title: const Text('عناوين التوصيل')),
      body: RefreshIndicator(
        onRefresh: () => context.read<AppState>().refreshAll(),
        child: ListView(
          padding: const EdgeInsets.fromLTRB(18, 4, 18, 26),
          physics: const AlwaysScrollableScrollPhysics(),
          children: [
            _AddressHero(
              count: addresses.length,
              defaultAddress: defaultAddress,
            ),
            const SizedBox(height: 18),
            Row(
              children: [
                const Expanded(child: SectionHeader(title: 'عناوينك')),
                Text(
                  '${addresses.length} عنوان',
                  style: const TextStyle(
                      fontSize: 10.5, color: AppColors.grayLight),
                ),
              ],
            ),
            const SizedBox(height: 6),
            const Text(
              'اختر العنوان الافتراضي ليتم استخدامه تلقائياً عند إتمام الطلب.',
              style: TextStyle(fontSize: 11.5, color: AppColors.gray),
            ),
            const SizedBox(height: 12),
            if (addresses.isEmpty)
              _EmptyAddressCard(
                onAdd: () => _openForm(context, state),
              )
            else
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
            if (addresses.isNotEmpty) ...[
              const SizedBox(height: 2),
              PrimaryButton(
                label: 'إضافة عنوان جديد',
                icon: Icons.add_location_alt_rounded,
                onPressed: () => _openForm(context, state),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Future<void> _openForm(BuildContext context, AppState state,
      {Address? existing}) async {
    final result = await showModalBottomSheet<Address>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(26)),
      ),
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
    if (ok) {
      AppFeedback.success(
        context,
        existing == null ? 'تمت إضافة العنوان بنجاح' : 'تم تحديث العنوان بنجاح',
      );
    } else {
      AppFeedback.error(
        context,
        state.lastError ?? 'تعذر حفظ العنوان، حاول مرة أخرى',
      );
    }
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
      if (!context.mounted) return;
      if (state.lastError == null) {
        AppFeedback.info(context, 'تم حذف العنوان');
      } else {
        AppFeedback.error(context, state.lastError!);
      }
    }
  }
}

class _AddressHero extends StatelessWidget {
  final int count;
  final Address? defaultAddress;

  const _AddressHero({required this.count, required this.defaultAddress});

  @override
  Widget build(BuildContext context) {
    final current = defaultAddress;

    return Container(
      padding: const EdgeInsets.all(16),
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        gradient: AppGradients.night,
        borderRadius: BorderRadius.circular(22),
        boxShadow: AppShadows.floating,
      ),
      child: Stack(
        children: [
          Positioned(
            top: -56,
            left: -36,
            child: GlowOrb(size: 150, opacity: 0.08),
          ),
          Positioned(
            bottom: -64,
            right: -30,
            child: GlowOrb(
              size: 148,
              color: AppColors.gold,
              opacity: 0.13,
            ),
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    width: 44,
                    height: 44,
                    decoration: BoxDecoration(
                      color: Colors.white.withOpacity(0.12),
                      borderRadius: BorderRadius.circular(13),
                      border: Border.all(
                          color: Colors.white.withOpacity(0.16)),
                    ),
                    child: const Icon(Icons.location_on_rounded,
                        color: Colors.white, size: 22),
                  ),
                  const SizedBox(width: 11),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'توصيل أسرع',
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 16,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          count == 0
                              ? 'أضف أول عنوان لبدء استلام طلباتك'
                              : '$count عنوان محفوظ وجاهز للتوصيل',
                          style: TextStyle(
                            color: Colors.white.withOpacity(0.70),
                            fontSize: 11.5,
                          ),
                        ),
                      ],
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 9, vertical: 5),
                    decoration: BoxDecoration(
                      color: Colors.white.withOpacity(0.11),
                      borderRadius: BorderRadius.circular(99),
                      border: Border.all(
                          color: Colors.white.withOpacity(0.14)),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(Icons.home_work_rounded,
                            size: 12, color: AppColors.goldLight),
                        const SizedBox(width: 4),
                        Text(
                          '$count',
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 10.5,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 13),
              if (current == null)
                Container(
                  width: double.infinity,
                  padding:
                      const EdgeInsets.symmetric(horizontal: 12, vertical: 11),
                  decoration: BoxDecoration(
                    color: Colors.white.withOpacity(0.09),
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(
                        color: Colors.white.withOpacity(0.12)),
                  ),
                  child: Row(
                    children: [
                      const Icon(Icons.add_location_alt_outlined,
                          size: 17, color: AppColors.goldLight),
                      const SizedBox(width: 7),
                      Expanded(
                        child: Text(
                          'لم تحدد عنواناً افتراضياً بعد',
                          style: TextStyle(
                            color: Colors.white.withOpacity(0.72),
                            fontSize: 11.5,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                      const Icon(Icons.chevron_left_rounded,
                          size: 17, color: AppColors.goldLight),
                    ],
                  ),
                )
              else
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(11),
                  decoration: BoxDecoration(
                    color: Colors.white.withOpacity(0.09),
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(
                        color: Colors.white.withOpacity(0.12)),
                  ),
                  child: Row(
                    children: [
                      Container(
                        width: 36,
                        height: 36,
                        decoration: BoxDecoration(
                          color: Colors.white.withOpacity(0.12),
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Icon(
                          _iconForLabel(current.label),
                          size: 18,
                          color: Colors.white,
                        ),
                      ),
                      const SizedBox(width: 9),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              'العنوان الافتراضي',
                              style: TextStyle(
                                color: AppColors.goldLight,
                                fontSize: 9.5,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            const SizedBox(height: 1),
                            Text(
                              current.label,
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 12,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            Text(
                              current.fullAddress,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                color: Colors.white.withOpacity(0.62),
                                fontSize: 10,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const Icon(Icons.check_circle_rounded,
                          size: 18, color: AppColors.goldLight),
                    ],
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }
}

IconData _iconForLabel(String label) {
  if (label == 'العمل') return Icons.business_rounded;
  if (label == 'المنزل' || label == 'بيت العائلة') {
    return Icons.home_rounded;
  }
  return Icons.location_on_rounded;
}

class _EmptyAddressCard extends StatelessWidget {
  final VoidCallback onAdd;

  const _EmptyAddressCard({required this.onAdd});

  @override
  Widget build(BuildContext context) {
    return AppCard(
      padding: const EdgeInsets.fromLTRB(20, 26, 20, 20),
      child: Column(
        children: [
          Container(
            width: 68,
            height: 68,
            decoration: const BoxDecoration(
              color: AppColors.ice,
              shape: BoxShape.circle,
            ),
            child: const Icon(Icons.location_off_outlined,
                color: AppColors.primary, size: 30),
          ),
          const SizedBox(height: 12),
          const Text(
            'لا توجد عناوين محفوظة',
            textAlign: TextAlign.center,
            style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w700,
                color: AppColors.ink),
          ),
          const SizedBox(height: 4),
          const Text(
            'أضف عنوان المنزل أو العمل ليصل طلبك بسرعة وسهولة.',
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 11.5, color: AppColors.gray),
          ),
          const SizedBox(height: 14),
          PrimaryButton(
            label: 'إضافة عنوان جديد',
            icon: Icons.add_location_alt_rounded,
            expanded: false,
            onPressed: onAdd,
          ),
        ],
      ),
    );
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
    final isDefault = address.isDefault;

    return AppCard(
      color: isDefault ? const Color(0xFFF4FAFF) : Colors.white,
      border: BorderSide(
          color: isDefault ? AppColors.primary : AppColors.line,
          width: isDefault ? 1.4 : 1),
      child: Column(
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Stack(
                clipBehavior: Clip.none,
                children: [
                  Container(
                    width: 46,
                    height: 46,
                    decoration: BoxDecoration(
                      color: isDefault ? AppColors.primary : AppColors.ice,
                      borderRadius: BorderRadius.circular(13),
                    ),
                    child: Icon(
                      _iconForLabel(address.label),
                      color: isDefault ? Colors.white : AppColors.primary,
                    ),
                  ),
                  if (isDefault)
                    Positioned(
                      bottom: -3,
                      left: -3,
                      child: Container(
                        width: 17,
                        height: 17,
                        decoration: BoxDecoration(
                          color: AppColors.success,
                          shape: BoxShape.circle,
                          border: Border.all(color: Colors.white, width: 2),
                        ),
                        child: const Icon(Icons.check_rounded,
                            size: 9, color: Colors.white),
                      ),
                    ),
                ],
              ),
              const SizedBox(width: 11),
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
                                  color: AppColors.ink)),
                        ),
                        if (isDefault) ...[
                          const SizedBox(width: 6),
                          const Pill(
                            text: 'الافتراضي',
                            icon: Icons.check_rounded,
                            color: AppColors.successText,
                            background: AppColors.successSoft,
                          ),
                        ],
                      ],
                    ),
                    const SizedBox(height: 5),
                    Text(address.fullAddress,
                        style: const TextStyle(
                            fontSize: 11.5,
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
                                fontSize: 11, color: AppColors.grayLight)),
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
              if (!isDefault)
                TextButton.icon(
                  onPressed: onSetDefault,
                  icon: const Icon(Icons.check_circle_outline_rounded,
                      size: 16),
                  label: const Text('تعيين كافتراضي',
                      style: TextStyle(fontSize: 11)),
                  style: TextButton.styleFrom(
                    padding: const EdgeInsets.symmetric(horizontal: 7),
                    minimumSize: const Size(0, 34),
                  ),
                )
              else
                const Row(
                  children: [
                    Icon(Icons.bolt_rounded,
                        size: 15, color: AppColors.success),
                    SizedBox(width: 3),
                    Text(
                      'يُستخدم تلقائياً عند الطلب',
                      style: TextStyle(
                          fontSize: 10.5,
                          fontWeight: FontWeight.w600,
                          color: AppColors.successText),
                    ),
                  ],
                ),
              const Spacer(),
              IconButton(
                onPressed: onEdit,
                tooltip: 'تعديل العنوان',
                icon: const Icon(Icons.edit_outlined,
                    size: 19, color: AppColors.primary),
              ),
              IconButton(
                onPressed: onDelete,
                tooltip: 'حذف العنوان',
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
  bool _locating = false;
  String? _locationStatus;
  bool _locationResolved = false;

  static const _quickLabels = ['المنزل', 'العمل', 'بيت العائلة'];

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
    _label.addListener(_refreshQuickLabels);
  }

  void _refreshQuickLabels() {
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    _label.removeListener(_refreshQuickLabels);
    _label.dispose();
    _city.dispose();
    _district.dispose();
    _street.dispose();
    _building.dispose();
    _phone.dispose();
    super.dispose();
  }

  Future<void> _useCurrentLocation() async {
    if (_locating) return;
    setState(() {
      _locating = true;
      _error = null;
      _locationStatus = 'جارٍ التحقق من صلاحية الموقع...';
    });

    try {
      final serviceEnabled = await Geolocator.isLocationServiceEnabled();
      if (!serviceEnabled) {
        if (!mounted) return;
        setState(() {
          _locating = false;
          _locationStatus = 'خدمة الموقع غير مفعّلة على الجهاز.';
        });
        AppFeedback.warning(
          context,
          'فعّل خدمة الموقع (GPS) ثم حاول مرة أخرى.',
          actionLabel: 'الإعدادات',
          onAction: Geolocator.openLocationSettings,
        );
        return;
      }

      var permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
      }

      if (!mounted) return;

      if (permission == LocationPermission.denied) {
        setState(() {
          _locating = false;
          _locationStatus = 'تم رفض صلاحية الموقع.';
        });
        AppFeedback.warning(
          context,
          'نحتاج صلاحية الموقع لتحديد عنوانك تلقائياً. يمكنك إدخال العنوان يدوياً.',
        );
        return;
      }

      if (permission == LocationPermission.deniedForever) {
        setState(() {
          _locating = false;
          _locationStatus = 'صلاحية الموقع مرفوضة بشكل دائم.';
        });
        AppFeedback.error(
          context,
          'صلاحية الموقع مرفوضة بشكل دائم. فعّلها من إعدادات التطبيق ثم عُد للمحاولة.',
          actionLabel: 'الإعدادات',
          onAction: Geolocator.openAppSettings,
        );
        return;
      }

      setState(() => _locationStatus = 'جارٍ تحديد موقعك الحالي...');

      final position = await Geolocator.getCurrentPosition(
        desiredAccuracy: LocationAccuracy.high,
        timeLimit: const Duration(seconds: 15),
      );

      String? city;
      String? district;
      String? street;
      String? building;
      var geocoded = false;
      try {
        final placemarks = await placemarkFromCoordinates(
          position.latitude,
          position.longitude,
        );
        if (placemarks.isNotEmpty) {
          final place = placemarks.first;
          city = _pickFirst([
            place.locality,
            place.administrativeArea,
            place.subAdministrativeArea,
          ]);
          district = _pickFirst([
            place.subLocality,
            place.subAdministrativeArea,
            place.locality,
          ]);
          street = _composeStreet(place);
          building = _pickFirst([place.name, place.subThoroughfare]);
          if (building != null && street != null && building == street) {
            building = _pickFirst([place.subThoroughfare]);
          }
          geocoded = [city, district, street, building].any((v) => v != null && v.isNotEmpty);
        }
      } catch (_) {
        // الإحداثيات وصلت؛ نسمح بإكمال العنوان يدوياً إذا فشل تحويلها لنص.
      }

      if (!mounted) return;
      setState(() {
        if (city != null && city.isNotEmpty) _city.text = city;
        if (district != null && district.isNotEmpty) _district.text = district;
        if (street != null && street.isNotEmpty) _street.text = street;
        if (building != null && building.isNotEmpty && _building.text.trim().isEmpty) {
          _building.text = building;
        }
        _locating = false;
        _locationResolved = geocoded;
        _locationStatus = geocoded
            ? 'تم تحديد موقعك. راجع التفاصيل ثم احفظ العنوان.'
            : 'تم الوصول لموقعك، لكن تعذر تحويله لعنوان نصي. أكمل التفاصيل يدوياً.';
      });

      if (geocoded) {
        AppFeedback.success(
          context,
          'تم تحديد موقعك بنجاح. تأكد من تفاصيل العنوان قبل الحفظ.',
        );
      } else {
        AppFeedback.warning(
          context,
          'تم تحديد موقعك، لكن لم نتمكن من قراءة اسم الشارع تلقائياً. أكمل العنوان يدوياً.',
        );
      }
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _locating = false;
        _locationStatus = 'تعذر تحديد الموقع تلقائياً.';
      });
      AppFeedback.error(
        context,
        'تعذر تحديد موقعك الآن. تأكد من تفعيل GPS وصلاحية الموقع ثم حاول مرة أخرى.',
      );
    }
  }

  static String? _pickFirst(List<String?> values) {
    for (final value in values) {
      final text = value?.trim() ?? '';
      if (text.isEmpty) continue;
      final lower = text.toLowerCase();
      if (lower == 'unnamed road' || lower == 'unknown') continue;
      return text;
    }
    return null;
  }

  static String? _composeStreet(Placemark place) {
    final thoroughfare = place.thoroughfare?.trim() ?? '';
    final subThoroughfare = place.subThoroughfare?.trim() ?? '';
    final street = place.street?.trim() ?? '';
    final name = place.name?.trim() ?? '';

    if (thoroughfare.isNotEmpty && subThoroughfare.isNotEmpty) {
      return '$thoroughfare $subThoroughfare';
    }
    if (thoroughfare.isNotEmpty) return thoroughfare;
    if (street.isNotEmpty) return street;
    if (name.isNotEmpty) return name;
    return null;
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(
        bottom: MediaQuery.of(context).viewInsets.bottom,
      ),
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Center(
              child: Container(
                width: 42,
                height: 4,
                decoration: BoxDecoration(
                  color: AppColors.line,
                  borderRadius: BorderRadius.circular(99),
                ),
              ),
            ),
            const SizedBox(height: 18),
            Row(
              children: [
                Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(
                    color: AppColors.ice,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Icon(
                    widget.existing == null
                        ? Icons.add_location_alt_rounded
                        : Icons.edit_location_alt_rounded,
                    color: AppColors.primary,
                    size: 21,
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        widget.existing == null
                            ? 'إضافة عنوان جديد'
                            : 'تعديل العنوان',
                        style: const TextStyle(
                            fontSize: 17,
                            fontWeight: FontWeight.w700,
                            color: AppColors.ink),
                      ),
                      const Text(
                        'سيستخدم المندوب هذا العنوان لتوصيل طلبك.',
                        style: TextStyle(
                            fontSize: 10.5, color: AppColors.grayLight),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            _LocationCard(
              locating: _locating,
              resolved: _locationResolved,
              status: _locationStatus,
              onPressed: _useCurrentLocation,
            ),
            const SizedBox(height: 16),
            Wrap(
              spacing: 7,
              runSpacing: 7,
              children: _quickLabels
                  .map(
                    (label) => ChoiceChip(
                      label: Text(label,
                          style: const TextStyle(fontSize: 11)),
                      selected: _label.text.trim() == label,
                      onSelected: (_) {
                        _label.text = label;
                        _label.selection = TextSelection.collapsed(
                            offset: _label.text.length);
                      },
                      visualDensity: VisualDensity.compact,
                    ),
                  )
                  .toList(),
            ),
            const SizedBox(height: 12),
            _labelField('اسم العنوان', _label,
                hint: 'مثال: المنزل، العمل، بيت العائلة',
                icon: Icons.bookmark_outline_rounded),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                    child: _labelField('المدينة', _city,
                        hint: 'صنعاء',
                        icon: Icons.location_city_rounded)),
                const SizedBox(width: 10),
                Expanded(
                    child: _labelField('الحي', _district,
                        hint: 'حي العليا',
                        icon: Icons.map_outlined)),
              ],
            ),
            const SizedBox(height: 12),
            _labelField('اسم الشارع', _street,
                hint: 'طريق الملك فهد',
                icon: Icons.signpost_outlined),
            const SizedBox(height: 12),
            _labelField('المبنى / الشقة', _building,
                hint: 'مبنى 14، شقة 6',
                icon: Icons.apartment_rounded,
                required: false),
            const SizedBox(height: 12),
            _labelField('رقم الجوال', _phone,
                hint: '05xxxxxxxx',
                icon: Icons.phone_outlined,
                keyboardType: TextInputType.phone),
            const SizedBox(height: 14),
            Container(
              decoration: BoxDecoration(
                color: _isDefault ? AppColors.ice : AppColors.bg,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(
                    color: _isDefault ? AppColors.iceDeep : AppColors.line),
              ),
              child: SwitchListTile(
                contentPadding:
                    const EdgeInsets.symmetric(horizontal: 12, vertical: 2),
                value: _isDefault,
                onChanged: (value) => setState(() => _isDefault = value),
                title: const Text('تعيين كعنوان افتراضي',
                    style: TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w600,
                        color: AppColors.ink)),
                subtitle: const Text('سيتم اختياره تلقائياً عند إتمام الطلب',
                    style: TextStyle(
                        fontSize: 10.5, color: AppColors.grayLight)),
              ),
            ),
            if (_error != null) ...[
              const SizedBox(height: 8),
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Icon(Icons.error_outline_rounded,
                      size: 14, color: AppColors.danger),
                  const SizedBox(width: 5),
                  Expanded(
                    child: Text(_error!,
                        style: const TextStyle(
                            fontSize: 11.5, color: AppColors.danger)),
                  ),
                ],
              ),
            ],
            const SizedBox(height: 16),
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
    IconData? icon,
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
            prefixIcon: icon == null
                ? null
                : Icon(icon, size: 18, color: AppColors.grayLight),
            prefixIconConstraints:
                const BoxConstraints(minWidth: 38, minHeight: 38),
          ),
        ),
      ],
    );
  }

  void _submit() {
    final phone = _phone.text.trim();
    if (_label.text.trim().isEmpty ||
        _city.text.trim().isEmpty ||
        _district.text.trim().isEmpty ||
        _street.text.trim().isEmpty ||
        phone.isEmpty) {
      setState(() =>
          _error = 'يرجى تعبئة اسم العنوان والمدينة والحي والشارع والجوال');
      return;
    }
    if (phone.length < 7) {
      setState(() => _error = 'رقم الجوال غير صحيح، تحقق من عدد الأرقام.');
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
      phone: phone,
      isDefault: _isDefault,
    );
    Navigator.of(context).pop(address);
  }
}

class _LocationCard extends StatelessWidget {
  final bool locating;
  final bool resolved;
  final String? status;
  final VoidCallback onPressed;

  const _LocationCard({
    required this.locating,
    required this.resolved,
    required this.status,
    required this.onPressed,
  });

  @override
  Widget build(BuildContext context) {
    final color = resolved ? AppColors.success : AppColors.primary;
    final bg = resolved ? AppColors.successSoft : AppColors.ice;
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: color.withOpacity(0.14)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 42,
                height: 42,
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(13),
                ),
                child: locating
                    ? const Padding(
                        padding: EdgeInsets.all(11),
                        child: CircularProgressIndicator(strokeWidth: 2.2),
                      )
                    : Icon(
                        resolved ? Icons.my_location_rounded : Icons.gps_fixed_rounded,
                        color: color,
                      ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'تحديد الموقع تلقائياً',
                      style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w800, color: AppColors.ink),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      status ?? 'سنستخدم GPS لملء المدينة والحي والشارع تلقائياً، مع طلب صلاحية الموقع منك أولاً.',
                      style: const TextStyle(fontSize: 10.8, height: 1.55, color: AppColors.gray),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          SizedBox(
            width: double.infinity,
            child: FilledButton.icon(
              onPressed: locating ? null : onPressed,
              icon: Icon(resolved ? Icons.refresh_rounded : Icons.my_location_rounded, size: 18),
              label: Text(locating ? 'جارٍ تحديد الموقع...' : (resolved ? 'تحديث موقعي' : 'استخدم موقعي الحالي')),
              style: FilledButton.styleFrom(
                backgroundColor: color,
                foregroundColor: Colors.white,
                minimumSize: const Size(0, 46),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
