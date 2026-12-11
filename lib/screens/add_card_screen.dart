import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../core/app_theme.dart';
import '../models/models.dart';
import '../state/app_state.dart';
import '../widgets/app_feedback.dart';
import '../widgets/app_widgets.dart';

class AddCardScreen extends StatelessWidget {
  const AddCardScreen({super.key});

  static const _gradients = <List<Color>>[
    [AppColors.primaryLight, AppColors.primaryDark],
    [Color(0xFF4C5BD4), Color(0xFF2B2F8F)],
    [Color(0xFF8A6A3D), Color(0xFF5C4423)],
    [Color(0xFF2E8B7A), Color(0xFF16584C)],
  ];

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final cards = state.cards;

    return Scaffold(
      appBar: AppBar(
        title: const Text('بطاقات الدفع'),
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
      body: cards.isEmpty
          ? EmptyState(
              icon: Icons.credit_card_off_outlined,
              title: 'لا توجد بطاقات محفوظة',
              subtitle:
                  'أضف بطاقة مدى أو فيزا للدفع السريع والآمن عند إتمام طلباتك.',
              actionText: 'إضافة بطاقة',
              onAction: () => _openForm(context, state),
            )
          : ListView(
              padding: const EdgeInsets.fromLTRB(18, 4, 18, 26),
              children: [
                const Text(
                  'بطاقاتك محفوظة بشكل آمن ومشفّر، ولن نطلب رمز CVV مرة أخرى.',
                  style: TextStyle(
                      fontSize: 11.5, height: 1.6, color: AppColors.gray),
                ),
                const SizedBox(height: 16),
                ...cards.asMap().entries.map(
                      (entry) => Padding(
                        padding: const EdgeInsets.only(bottom: 12),
                        child: _CardView(
                          card: entry.value,
                          gradient: _gradients[
                              entry.key % _gradients.length],
                          onSetDefault: () =>
                              state.setDefaultCard(entry.value),
                          onDelete: () =>
                              _confirmDelete(context, state, entry.value),
                        ),
                      ),
                    ),
                const SizedBox(height: 4),
                OutlinedButton.icon(
                  onPressed: () => _openForm(context, state),
                  icon: const Icon(Icons.add_card_rounded, size: 19),
                  label: const Text('إضافة بطاقة جديدة'),
                ),
                const SizedBox(height: 20),
                AppCard(
                  color: AppColors.ice,
                  border: const BorderSide(color: AppColors.iceDeep),
                  child: const Row(
                    children: [
                      Icon(Icons.lock_rounded,
                          size: 19, color: AppColors.primary),
                      SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          'مدفوعاتك محمية بتشفير SSL. لا نحتفظ برقم البطاقة الكامل أو رمز الأمان.',
                          style: TextStyle(
                              fontSize: 11,
                              height: 1.55,
                              color: AppColors.primary),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
    );
  }

  Future<void> _openForm(BuildContext context, AppState state) async {
    if (state.user == null) {
      AppFeedback.warning(context, 'سجّل الدخول لإضافة بطاقة دفع');
      return;
    }
    final card = await showModalBottomSheet<PaymentCard>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      builder: (_) => _CardFormSheet(userId: state.user!.id ?? 0),
    );
    if (card == null || !context.mounted) return;
    await state.addCard(card);
    if (!context.mounted) return;
    if (state.lastError == null) {
      AppFeedback.success(context, 'تمت إضافة البطاقة بنجاح');
    } else {
      AppFeedback.error(context, state.lastError!);
    }
  }

  Future<void> _confirmDelete(
      BuildContext context, AppState state, PaymentCard card) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('حذف البطاقة'),
        content: Text(
            'هل تريد حذف بطاقة ${card.brand} المنتهية بـ ${card.last4}؟'),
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
    if (confirmed == true) await state.deleteCard(card);
  }
}

class _CardView extends StatelessWidget {
  final PaymentCard card;
  final List<Color> gradient;
  final VoidCallback onSetDefault;
  final VoidCallback onDelete;

  const _CardView({
    required this.card,
    required this.gradient,
    required this.onSetDefault,
    required this.onDelete,
  });

  @override
  Widget build(BuildContext context) {
    final brandLabel = switch (card.brand) {
      'visa' => 'VISA',
      'mastercard' => 'MASTERCARD',
      _ => 'MADA مدى',
    };
    return Column(
      children: [
        Container(
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(20),
            gradient: LinearGradient(
              begin: Alignment.topRight,
              end: Alignment.bottomLeft,
              colors: gradient,
            ),
            boxShadow: [
              BoxShadow(
                color: gradient.last.withOpacity(0.28),
                blurRadius: 18,
                offset: const Offset(0, 8),
              ),
            ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  const Icon(Icons.contactless_rounded,
                      color: Colors.white70, size: 24),
                  const Spacer(),
                  Text(brandLabel,
                      style: const TextStyle(
                          color: Colors.white,
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                          letterSpacing: 1)),
                ],
              ),
              const SizedBox(height: 24),
              Text(
                '••••  ••••  ••••  ${card.last4}',
                style: const TextStyle(
                    color: Colors.white,
                    fontSize: 19,
                    fontWeight: FontWeight.w600,
                    letterSpacing: 1.4),
              ),
              const SizedBox(height: 18),
              Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text('حامل البطاقة',
                            style: TextStyle(
                                color: Colors.white60, fontSize: 8.5)),
                        const SizedBox(height: 2),
                        Text(card.holder,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                                color: Colors.white,
                                fontSize: 12,
                                fontWeight: FontWeight.w600)),
                      ],
                    ),
                  ),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text('تاريخ الانتهاء',
                          style: TextStyle(
                              color: Colors.white60, fontSize: 8.5)),
                      const SizedBox(height: 2),
                      Text(card.expiry,
                          style: const TextStyle(
                              color: Colors.white,
                              fontSize: 12,
                              fontWeight: FontWeight.w600)),
                    ],
                  ),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 7),
        Row(
          children: [
            if (card.isDefault)
              const Pill(
                text: 'البطاقة الافتراضية',
                icon: Icons.check_circle_rounded,
                color: AppColors.success,
                background: AppColors.successSoft,
              )
            else
              TextButton.icon(
                onPressed: onSetDefault,
                icon: const Icon(Icons.check_circle_outline_rounded,
                    size: 16),
                label: const Text('تعيين كافتراضية',
                    style: TextStyle(fontSize: 11)),
              ),
            const Spacer(),
            IconButton(
              onPressed: onDelete,
              icon: const Icon(Icons.delete_outline_rounded,
                  size: 19, color: AppColors.danger),
            ),
          ],
        ),
      ],
    );
  }
}

class _CardFormSheet extends StatefulWidget {
  final int userId;

  const _CardFormSheet({required this.userId});

  @override
  State<_CardFormSheet> createState() => _CardFormSheetState();
}

class _CardFormSheetState extends State<_CardFormSheet> {
  final _holder = TextEditingController();
  final _number = TextEditingController();
  final _expiry = TextEditingController();
  final _cvv = TextEditingController();
  String? _error;

  @override
  void dispose() {
    _holder.dispose();
    _number.dispose();
    _expiry.dispose();
    _cvv.dispose();
    super.dispose();
  }

  String get _brand {
    final digits = _number.text.replaceAll(' ', '');
    if (digits.startsWith('4')) return 'visa';
    if (digits.startsWith('5')) return 'mastercard';
    return 'mada';
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(
          bottom: MediaQuery.of(context).viewInsets.bottom),
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Text('إضافة بطاقة دفع',
                style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w700,
                    color: AppColors.ink)),
            const SizedBox(height: 4),
            const Text('ندعم بطاقات مدى وفيزا وماستركارد',
                style: TextStyle(fontSize: 11.5, color: AppColors.gray)),
            const SizedBox(height: 16),
            _label('اسم حامل البطاقة'),
            TextField(
              controller: _holder,
              textCapitalization: TextCapitalization.words,
              decoration: const InputDecoration(
                hintText: 'ABDULLAH ALOTAIBI',
                prefixIcon: Icon(Icons.person_outline_rounded, size: 20),
              ),
            ),
            const SizedBox(height: 12),
            _label('رقم البطاقة'),
            TextField(
              controller: _number,
              keyboardType: TextInputType.number,
              inputFormatters: [
                FilteringTextInputFormatter.digitsOnly,
                LengthLimitingTextInputFormatter(16),
                _CardNumberFormatter(),
              ],
              onChanged: (_) => setState(() {}),
              decoration: InputDecoration(
                hintText: '0000 0000 0000 0000',
                prefixIcon:
                    const Icon(Icons.credit_card_rounded, size: 20),
                suffixIcon: Padding(
                  padding: const EdgeInsets.only(left: 12),
                  child: Text(
                    _brand == 'visa'
                        ? 'VISA'
                        : _brand == 'mastercard'
                            ? 'MC'
                            : 'مدى',
                    style: const TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                        color: AppColors.primary),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _label('تاريخ الانتهاء'),
                      TextField(
                        controller: _expiry,
                        keyboardType: TextInputType.number,
                        inputFormatters: [
                          FilteringTextInputFormatter.digitsOnly,
                          LengthLimitingTextInputFormatter(4),
                          _ExpiryFormatter(),
                        ],
                        decoration:
                            const InputDecoration(hintText: 'MM/YY'),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _label('رمز الأمان CVV'),
                      TextField(
                        controller: _cvv,
                        obscureText: true,
                        keyboardType: TextInputType.number,
                        inputFormatters: [
                          FilteringTextInputFormatter.digitsOnly,
                          LengthLimitingTextInputFormatter(3),
                        ],
                        decoration:
                            const InputDecoration(hintText: '•••'),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            if (_error != null) ...[
              const SizedBox(height: 9),
              Text(_error!,
                  style: const TextStyle(
                      fontSize: 11.5, color: AppColors.danger)),
            ],
            const SizedBox(height: 18),
            PrimaryButton(
              label: 'حفظ البطاقة',
              icon: Icons.lock_rounded,
              onPressed: _submit,
            ),
          ],
        ),
      ),
    );
  }

  Widget _label(String text) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 5),
      child: Text(text,
          style: const TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: AppColors.ink)),
    );
  }

  void _submit() {
    final digits = _number.text.replaceAll(' ', '');
    if (_holder.text.trim().isEmpty ||
        digits.length < 16 ||
        _expiry.text.length < 4) {
      setState(() => _error =
          'يرجى إدخال اسم الحامل ورقم بطاقة صحيح وتاريخ الانتهاء');
      return;
    }
    Navigator.of(context).pop(PaymentCard(
      userId: widget.userId,
      holder: _holder.text.trim(),
      last4: digits.substring(digits.length - 4),
      expiry: _expiry.text,
      brand: _brand,
      isDefault: true,
    ));
  }
}

class _CardNumberFormatter extends TextInputFormatter {
  @override
  TextEditingValue formatEditUpdate(
      TextEditingValue oldValue, TextEditingValue newValue) {
    final digits = newValue.text.replaceAll(' ', '');
    final buffer = StringBuffer();
    for (var i = 0; i < digits.length; i++) {
      if (i > 0 && i % 4 == 0) buffer.write(' ');
      buffer.write(digits[i]);
    }
    return TextEditingValue(
      text: buffer.toString(),
      selection: TextSelection.collapsed(offset: buffer.length),
    );
  }
}

class _ExpiryFormatter extends TextInputFormatter {
  @override
  TextEditingValue formatEditUpdate(
      TextEditingValue oldValue, TextEditingValue newValue) {
    final digits = newValue.text;
    if (digits.length >= 3) {
      return TextEditingValue(
        text: '${digits.substring(0, 2)}/${digits.substring(2)}',
        selection: TextSelection.collapsed(offset: digits.length + 1),
      );
    }
    return newValue;
  }
}
