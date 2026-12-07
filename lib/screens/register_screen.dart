import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

class RegisterScreen extends StatelessWidget {
  const RegisterScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final ColorScheme colorScheme = Theme.of(context).colorScheme;

    return Scaffold(
      extendBody: true,
      body: SafeArea(
        child: SingleChildScrollView(
          padding: EdgeInsets.all(24),
          child: Column(
            crossAxis: CrossAxisAlignment.stretch,
            children: [
              // الشعار
              Center(
                child: Container(
                  margin: const EdgeInsets.only(bottom: 40),
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: Color(0xFFE8F2FF),
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: const Icon(
                    Icons.person_add,
                    color: Color(0xFF1C6090),
                    size: 40,
                  ),
                ),
              ),

              // عنوان التسجيل
              Text(
                'إنشاء حساب جديد',
                style: TextStyle(
                  fontSize: 28,
                  fontWeight: FontWeight.bold,
                  color: colorScheme.onBackground,
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 24),

  // اسم الكامل
              _buildTextField(
                context,
                label: 'الاسم الكامل',
                hint: 'اسمك بالكامل',
                prefixIcon: Icons.person_outline,
              ),
              const SizedBox(height: 16),

  // اسم المستخدم
              _buildTextField(
                context,
                label: 'اسم المستخدم',
                hint: 'اسم مستخدم فريد',
                prefixIcon: Icons.person_outline,
              ),
              const SizedBox(height: 16),

  // عنوان البريد الإلكتروني
              _buildTextField(
                context,
                label: 'عنوان البريد الإلكتروني',
                hint: 'example@email.com',
                prefixIcon: Icons.email_outline,
              ),
              const SizedBox(height: 16),

  // كلمة المرور
              _buildTextField(
                context,
                label: 'كلمة المرور',
                hint: 'أدخل كلمة مرور',
                prefixIcon: Icons.lock_outline,
                isPassword: true,
              ),
              const SizedBox(height: 24),

  // تأكيد كلمة المرور
              _buildTextField(
                context,
                label: 'تأكيد كلمة المرور',
                hint: 'أكّد كلمة المرور',
                prefixIcon: Icons.lock_outline,
                isPassword: true,
              ),
              const SizedBox(height: 32),

  // زر التسجيل
              ElevatedButton(
                onPressed: () {
                  // TODO: Handle registration
                },
                style: ElevatedButton.styleFrom(
                  backgroundColor: Color(0xFF1C6090),
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                child: const Text('تسجيل الدخول',
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                    )),
              ),
              const SizedBox(height: 16),

  // رابط "已有账户"
              TextButton(
                onPressed: () {
                  // TODO: Navigate to login
                },
                child: const Text(
                  'already have an account? سجل الدخول',
                  style: TextStyle(color: Color(0xFF717880)),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildTextField({
    required BuildContext context,
    required String label,
    required String hint,
    required IconData prefixIcon,
    bool isPassword = false,
    }) {
    return TextField(
      obscureText: isPassword,
      style: TextStyle(color: Theme.of(context).colorScheme.onBackground),
      decoration: InputDecoration(
        labelText: label,
        labelStyle: TextStyle(color: Color(0xFF717880)),
        hintText: hint,
        hintStyle: TextStyle(color: Color(0xFF717880)),
        prefixIcon: Icon(prefixIcon, color: Color(0xFF1C6090)),
        filled: true,
        fillColor: Color(0xFFFBFAFE),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide.none,
        ),
        contentPadding: const EdgeInsets.symmetric(vertical: 16, horizontal: 20),
      ),
    );
  }
}