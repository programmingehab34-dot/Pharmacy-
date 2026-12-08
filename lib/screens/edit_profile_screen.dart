import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../core/app_theme.dart';
import '../state/app_state.dart';
import '../widgets/app_widgets.dart';
import 'reset_password_screen.dart';

class EditProfileScreen extends StatefulWidget {
  const EditProfileScreen({super.key});

  @override
  State<EditProfileScreen> createState() => _EditProfileScreenState();
}

class _EditProfileScreenState extends State<EditProfileScreen> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _name;
  late final TextEditingController _email;
  late final TextEditingController _phone;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    final user = context.read<AppState>().user;
    _name = TextEditingController(text: user?.name ?? '');
    _email = TextEditingController(text: user?.email ?? '');
    _phone = TextEditingController(text: user?.phone ?? '');
  }

  @override
  void dispose() {
    _name.dispose();
    _email.dispose();
    _phone.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final user = state.user;

    if (user == null) {
      return Scaffold(
        appBar: AppBar(title: const Text('الملف الشخصي')),
        body: const EmptyState(
          icon: Icons.person_off_outlined,
          title: 'غير مسجل الدخول',
          subtitle: 'سجّل الدخول للوصول إلى ملفك الشخصي.',
        ),
      );
    }

    return Scaffold(
      appBar: AppBar(title: const Text('تعديل الملف الشخصي')),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(18, 8, 18, 24),
          children: [
            Center(
              child: Column(
                children: [
                  AppAvatar(name: user.name, size: 88),
                  const SizedBox(height: 8),
                  TextButton.icon(
                    onPressed: () => ScaffoldMessenger.of(context)
                        .showSnackBar(const SnackBar(
                            content: Text(
                                'تغيير الصورة سيتوفر في التحديث القادم'))),
                    icon: const Icon(Icons.photo_camera_outlined, size: 17),
                    label: const Text('تغيير الصورة الشخصية',
                        style: TextStyle(fontSize: 11.5)),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 10),
            AppCard(
              child: Column(
                children: [
                  _field(
                    label: 'الاسم الكامل',
                    controller: _name,
                    icon: Icons.person_outline_rounded,
                    validator: (value) =>
                        (value == null || value.trim().isEmpty)
                            ? 'يرجى إدخال الاسم'
                            : null,
                  ),
                  const SizedBox(height: 14),
                  _field(
                    label: 'البريد الإلكتروني',
                    controller: _email,
                    icon: Icons.mail_outline_rounded,
                    keyboardType: TextInputType.emailAddress,
                    validator: (value) {
                      if (value == null || value.trim().isEmpty) {
                        return 'يرجى إدخال البريد الإلكتروني';
                      }
                      if (!value.contains('@') || !value.contains('.')) {
                        return 'البريد الإلكتروني غير صالح';
                      }
                      return null;
                    },
                  ),
                  const SizedBox(height: 14),
                  _field(
                    label: 'رقم الجوال',
                    controller: _phone,
                    icon: Icons.phone_outlined,
                    keyboardType: TextInputType.phone,
                    validator: (value) =>
                        (value == null || value.trim().length < 9)
                            ? 'رقم الجوال غير صالح'
                            : null,
                  ),
                ],
              ),
            ),
            const SizedBox(height: 14),
            AppCard(
              onTap: () => Navigator.of(context).push(
                MaterialPageRoute(
                    builder: (_) => const ResetPasswordScreen()),
              ),
              child: const Row(
                children: [
                  Icon(Icons.lock_outline_rounded,
                      color: AppColors.primary, size: 20),
                  SizedBox(width: 10),
                  Expanded(
                    child: Text('تغيير كلمة المرور',
                        style: TextStyle(
                            fontSize: 13, fontWeight: FontWeight.w600)),
                  ),
                  Icon(Icons.arrow_back_ios_new_rounded,
                      size: 14, color: AppColors.grayLight),
                ],
              ),
            ),
            const SizedBox(height: 22),
            PrimaryButton(
              label: 'حفظ التعديلات',
              icon: Icons.check_rounded,
              loading: _saving || state.busy,
              onPressed: () => _save(state),
            ),
          ],
        ),
      ),
    );
  }

  Widget _field({
    required String label,
    required TextEditingController controller,
    required IconData icon,
    TextInputType? keyboardType,
    String? Function(String?)? validator,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label,
            style: const TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: AppColors.ink)),
        const SizedBox(height: 6),
        TextFormField(
          controller: controller,
          keyboardType: keyboardType,
          validator: validator,
          decoration: InputDecoration(
            prefixIcon: Icon(icon, size: 20),
          ),
        ),
      ],
    );
  }

  Future<void> _save(AppState state) async {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    setState(() => _saving = true);
    try {
      final error = await state.updateProfile(
        name: _name.text,
        email: _email.text,
        phone: _phone.text,
      );
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
            content: Text(error ?? 'تم حفظ التعديلات بنجاح'),
            backgroundColor:
                error == null ? AppColors.success : AppColors.danger),
      );
      if (error == null) Navigator.of(context).pop();
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }
}
