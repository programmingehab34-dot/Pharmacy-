import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../core/app_theme.dart';
import '../state/app_state.dart';
import '../widgets/app_widgets.dart';

class ResetPasswordScreen extends StatefulWidget {
  const ResetPasswordScreen({super.key});

  @override
  State<ResetPasswordScreen> createState() => _ResetPasswordScreenState();
}

class _ResetPasswordScreenState extends State<ResetPasswordScreen> {
  final _password = TextEditingController();
  final _confirm = TextEditingController();
  bool _obscure = true;
  bool _loading = false;
  String? _message;
  bool _success = false;

  @override
  void dispose() {
    _password.dispose();
    _confirm.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();

    return Scaffold(
      appBar: AppBar(title: const Text('تغيير كلمة المرور')),
      body: SafeArea(
        top: false,
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(24, 8, 24, 28),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Center(
                child: Container(
                  width: 82,
                  height: 82,
                  decoration: const BoxDecoration(
                    color: AppColors.ice,
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(Icons.lock_reset_rounded,
                      size: 40, color: AppColors.primary),
                ),
              ),
              const SizedBox(height: 18),
              const Text('كلمة مرور جديدة',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                      fontSize: 22,
                      fontWeight: FontWeight.w700,
                      color: AppColors.ink)),
              const SizedBox(height: 6),
              Text(
                  state.isLoggedIn
                      ? 'اختر كلمة مرور قوية لحساب ${state.user?.email ?? ''}.'
                      : 'سجّل الدخول أولاً لتتمكن من تغيير كلمة المرور.',
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                      fontSize: 12, height: 1.6, color: AppColors.gray)),
              const SizedBox(height: 22),
              _label('كلمة المرور الجديدة'),
              TextField(
                controller: _password,
                obscureText: _obscure,
                enabled: state.isLoggedIn,
                decoration: InputDecoration(
                  hintText: '6 أحرف على الأقل',
                  prefixIcon:
                      const Icon(Icons.lock_outline_rounded, size: 20),
                  suffixIcon: IconButton(
                    onPressed: () => setState(() => _obscure = !_obscure),
                    icon: Icon(
                      _obscure
                          ? Icons.visibility_outlined
                          : Icons.visibility_off_outlined,
                      size: 19,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 12),
              _label('تأكيد كلمة المرور'),
              TextField(
                controller: _confirm,
                obscureText: _obscure,
                enabled: state.isLoggedIn,
                decoration: const InputDecoration(
                  hintText: 'أعد كتابة كلمة المرور',
                  prefixIcon: Icon(Icons.lock_outline_rounded, size: 20),
                ),
              ),
              if (_message != null)
                Container(
                  margin: const EdgeInsets.only(top: 12),
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color:
                        _success ? AppColors.successSoft : AppColors.dangerSoft,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Text(_message!,
                      style: TextStyle(
                          fontSize: 11.5,
                          color: _success
                              ? AppColors.success
                              : AppColors.danger)),
                ),
              const SizedBox(height: 18),
              PrimaryButton(
                label: 'حفظ كلمة المرور',
                icon: Icons.check_rounded,
                loading: _loading,
                onPressed: state.isLoggedIn ? _submit : null,
              ),
              if (_success) ...[
                const SizedBox(height: 12),
                OutlinedButton.icon(
                  onPressed: () => Navigator.of(context).pop(),
                  icon: const Icon(Icons.arrow_forward_rounded, size: 18),
                  label: const Text('العودة'),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  Widget _label(String text) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Text(text,
          style: const TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: AppColors.ink)),
    );
  }

  Future<void> _submit() async {
    if (_password.text.length < 6) {
      setState(() {
        _success = false;
        _message = 'كلمة المرور يجب أن تكون 6 أحرف على الأقل';
      });
      return;
    }
    if (_password.text != _confirm.text) {
      setState(() {
        _success = false;
        _message = 'كلمتا المرور غير متطابقتين';
      });
      return;
    }
    setState(() {
      _loading = true;
      _message = null;
    });
    final error = await context.read<AppState>().changePassword(_password.text);
    if (!mounted) return;
    setState(() {
      _loading = false;
      _success = error == null;
      _message = error ?? 'تم تغيير كلمة المرور بنجاح';
    });
  }
}
