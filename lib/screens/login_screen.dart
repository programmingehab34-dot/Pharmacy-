import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../main.dart';

class LoginScreen extends StatelessWidget {
  const LoginScreen({super.key});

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
              // الشعار في الأعلى
              Center(
                child: Container(
                  margin: const EdgeInsets.only(bottom: 40),
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: Color(0xFFE8F2FF), // brand-mint
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: const Icon(
                    Icons.medical_services,
                    color: Color(0xFF1C6090),
                    size: 40,
                  ),
                ),
              ),

              // عنوان الدخول
              Text(
                'تسجيل الدخول',
                style: TextStyle(
                  fontSize: 28,
                  fontWeight: FontWeight.bold,
                  color: colorScheme.onBackground,
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 24),

              // حقلاسم المستخدم
              _buildTextField(
                context,
                label: 'اسم المستخدم',
                hint: 'أدخل اسم المستخدم',
                prefixIcon: Icons.person_outline,
              ),
              const SizedBox(height: 16),

              // كلمة المرور
              _buildTextField(
                context,
                label: 'كلمة المرور',
                hint: 'أدخل كلمة المرور',
                prefixIcon: Icons.lock_outline,
                isPassword: true,
              ),
              const SizedBox(height: 24),

              // زر الدخول
              ElevatedButton(
                onPressed: () {
                  // TODO: Handle login
                },
                style: ElevatedButton.styleFrom(
                  backgroundColor: Color(0xFF1C6090), // brand-emerald
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                child: const Text('دخول',
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                    )),
              ),
              const SizedBox(height: 16),

  // رابط "نسيت كلمة المرور"
              TextButton(
                onPressed: () {
                  // TODO: Handle forgot password
                },
                child: const Text(
                  'نسيت كلمة المرور؟',
                  style: TextStyle(color: Color(0xFF717880)),
                ),
              ),
              const SizedBox(height: 32),

  // أو دخول كضيف
              OutlinedButton(
                onPressed: () {
                  // TODO: Handle guest login
                },
                style: OutlinedButton.styleFrom(
                  foregroundColor: Color(0xFF1C6090),
                  side: const BorderSide(color: Color(0xFF1C6090)),
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                child: const Text('دخول كضيف'),
              ),
            ],
          ),
        ),
      ),
    );
  }

  /// حقل نصي مصمم وفقا لألوان التصميم
  Widget _buildTextField(
      BuildContext context, {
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