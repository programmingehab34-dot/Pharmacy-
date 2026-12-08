import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../core/app_theme.dart';
import '../state/app_state.dart';
import '../widgets/app_widgets.dart';
import 'main_shell.dart';
import 'otp_verification_screen.dart';
import 'register_screen.dart';
import 'reset_password_screen.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _identifier = TextEditingController();
  final _password = TextEditingController();
  bool _obscure = true;
  bool _loading = false;
  String? _error;

  @override
  void dispose() {
    _identifier.dispose();
    _password.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(24, 16, 24, 28),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Align(
                alignment: Alignment.centerLeft,
                child: TextButton(
                  onPressed: () => _goHome(context),
                  child: const Text('تخطي'),
                ),
              ),
              const SizedBox(height: 8),
              const Center(child: AppLogo(size: 66, showText: false)),
              const SizedBox(height: 18),
              const Text('مرحباً بعودتك 👋',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                      fontSize: 24,
                      fontWeight: FontWeight.w700,
                      color: AppColors.ink)),
              const SizedBox(height: 6),
              const Text('سجّل الدخول لمتابعة طلباتك واستشاراتك',
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 12.5, color: AppColors.gray)),
              const SizedBox(height: 26),
              const Text('البريد الإلكتروني أو رقم الجوال',
                  style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: AppColors.ink)),
              const SizedBox(height: 6),
              TextField(
                controller: _identifier,
                keyboardType: TextInputType.emailAddress,
                decoration: const InputDecoration(
                  hintText: 'demo@alola.com',
                  prefixIcon: Icon(Icons.person_outline_rounded, size: 20),
                ),
              ),
              const SizedBox(height: 14),
              const Text('كلمة المرور',
                  style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: AppColors.ink)),
              const SizedBox(height: 6),
              TextField(
                controller: _password,
                obscureText: _obscure,
                onSubmitted: (_) => _login(),
                decoration: InputDecoration(
                  hintText: '••••••',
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
              Align(
                alignment: Alignment.centerLeft,
                child: TextButton(
                  onPressed: () => Navigator.of(context).push(
                    MaterialPageRoute(
                        builder: (_) => const ResetPasswordScreen()),
                  ),
                  child: const Text('نسيت كلمة المرور؟',
                      style: TextStyle(fontSize: 11.5)),
                ),
              ),
              if (_error != null)
                Container(
                  margin: const EdgeInsets.only(bottom: 10),
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: AppColors.dangerSoft,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Row(
                    children: [
                      const Icon(Icons.error_outline_rounded,
                          size: 17, color: AppColors.danger),
                      const SizedBox(width: 7),
                      Expanded(
                        child: Text(_error!,
                            style: const TextStyle(
                                fontSize: 11.5, color: AppColors.danger)),
                      ),
                    ],
                  ),
                ),
              PrimaryButton(
                label: 'تسجيل الدخول',
                icon: Icons.login_rounded,
                loading: _loading,
                onPressed: _login,
              ),
              const SizedBox(height: 10),
              OutlinedButton.icon(
                onPressed: () => Navigator.of(context).push(
                  MaterialPageRoute(
                      builder: (_) => const OtpVerificationScreen()),
                ),
                icon: const Icon(Icons.sms_outlined, size: 18),
                label: const Text('الدخول برمز التحقق OTP'),
              ),
              const SizedBox(height: 18),
              Row(
                children: [
                  Expanded(child: Divider(color: AppColors.line)),
                  const Padding(
                    padding: EdgeInsets.symmetric(horizontal: 10),
                    child: Text('حساب تجريبي',
                        style: TextStyle(
                            fontSize: 10.5, color: AppColors.grayLight)),
                  ),
                  Expanded(child: Divider(color: AppColors.line)),
                ],
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: () => _fill('demo@alola.com', '123456'),
                      style: OutlinedButton.styleFrom(
                          minimumSize: const Size.fromHeight(44)),
                      child: const Text('عميل تجريبي',
                          style: TextStyle(fontSize: 11.5)),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: OutlinedButton(
                      onPressed: () => _fill('admin@alola.com', 'admin123'),
                      style: OutlinedButton.styleFrom(
                          minimumSize: const Size.fromHeight(44)),
                      child: const Text('مدير الصيدلية',
                          style: TextStyle(fontSize: 11.5)),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 22),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Text('ليس لديك حساب؟',
                      style:
                          TextStyle(fontSize: 12, color: AppColors.gray)),
                  TextButton(
                    onPressed: () => Navigator.of(context).push(
                      MaterialPageRoute(
                          builder: (_) => const RegisterScreen()),
                    ),
                    child: const Text('إنشاء حساب جديد',
                        style: TextStyle(fontSize: 12)),
                  ),
                ],
              ),
              TextButton(
                onPressed: () => _goHome(context),
                child: const Text('تصفح كزائر',
                    style: TextStyle(
                        fontSize: 11.5, color: AppColors.gray)),
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _fill(String identifier, String password) {
    setState(() {
      _identifier.text = identifier;
      _password.text = password;
      _error = null;
    });
  }

  Future<void> _login() async {
    if (_identifier.text.trim().isEmpty || _password.text.isEmpty) {
      setState(() => _error = 'يرجى إدخال البريد أو رقم الجوال وكلمة المرور');
      return;
    }
    setState(() {
      _loading = true;
      _error = null;
    });
    final state = context.read<AppState>();
    final error = await state.login(_identifier.text, _password.text);
    if (!mounted) return;
    setState(() => _loading = false);
    if (error != null) {
      setState(() => _error = error);
      return;
    }
    _goHome(context);
  }

  void _goHome(BuildContext context) {
    Navigator.of(context).pushAndRemoveUntil(
      MaterialPageRoute(builder: (_) => const MainShell()),
      (route) => false,
    );
  }
}
