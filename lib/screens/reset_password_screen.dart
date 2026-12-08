import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../core/app_theme.dart';
import '../state/app_state.dart';
import '../widgets/app_widgets.dart';
import 'login_screen.dart';

class ResetPasswordScreen extends StatefulWidget {
  const ResetPasswordScreen({super.key});

  @override
  State<ResetPasswordScreen> createState() => _ResetPasswordScreenState();
}

class _ResetPasswordScreenState extends State<ResetPasswordScreen> {
  final _identifier = TextEditingController();
  final _password = TextEditingController();
  final _confirm = TextEditingController();
  bool _obscure = true;
  bool _loading = false;
  String? _message;
  bool _success = false;

  @override
  void dispose() {
    _identifier.dispose();
    _password.dispose();
    _confirm.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('استعادة كلمة المرور')),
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
              const Text('نسيت كلمة المرور؟',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                      fontSize: 22,
                      fontWeight: FontWeight.w700,
                      color: AppColors.ink)),
              const SizedBox(height: 6),
              const Text(
                  'أدخل بريدك الإلكتروني أو رقم جوالك ثم عيّن كلمة مرور جديدة.',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                      fontSize: 12, height: 1.6, color: AppColors.gray)),
              const SizedBox(height: 22),
              _label('البريد الإلكتروني أو رقم الجوال'),
              TextField(
                controller: _identifier,
                decoration: const InputDecoration(
                  hintText: 'demo@alola.com',
                  prefixIcon: Icon(Icons.person_outline_rounded, size: 20),
                ),
              ),
              const SizedBox(height: 12),
              _label('كلمة المرور الجديدة'),
              TextField(
                controller: _password,
                obscureText: _obscure,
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
                    color: _success
                        ? AppColors.successSoft
                        : AppColors.dangerSoft,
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
                label: 'تعيين كلمة المرور',
                icon: Icons.check_rounded,
                loading: _loading,
                onPressed: _submit,
              ),
              if (_success) ...[
                const SizedBox(height: 12),
                OutlinedButton.icon(
                  onPressed: () => Navigator.of(context).pushReplacement(
                    MaterialPageRoute(builder: (_) => const LoginScreen()),
                  ),
                  icon: const Icon(Icons.login_rounded, size: 18),
                  label: const Text('العودة لتسجيل الدخول'),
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
    if (_identifier.text.trim().isEmpty) {
      setState(() {
        _success = false;
        _message = 'يرجى إدخال البريد أو رقم الجوال';
      });
      return;
    }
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
    final ok = await context
        .read<AppState>()
        .resetPassword(_identifier.text, _password.text);
    if (!mounted) return;
    setState(() {
      _loading = false;
      _success = ok;
      _message = ok
          ? 'تم تعيين كلمة المرور بنجاح، يمكنك تسجيل الدخول الآن'
          : 'لم نجد حساباً بهذه البيانات';
    });
  }
}
