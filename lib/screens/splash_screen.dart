import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

class SplashScreen extends StatelessWidget {
  const SplashScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final ColorScheme colorScheme = Theme.of(context).colorScheme;

    // Sample onboarding data
    final List<Map<String, dynamic>> onboarding = [
      {
        'title': 'حجز المواعيد',
        'description': 'يمكنك حجز مواعيد مع الأطباء بسهولة',
        'icon': Icons.calendar_today,
      },
      {
        'title': 'توصيل الأدوية',
        'description': 'نوصلك الأدوية إلى منزلك',
        'icon': Icons.local_shipping,
      },
      {
        'title': 'استشارة الصيدلي',
        'description': 'تواصل مع صيدلي مباشرة',
        'icon': Icons.chat,
      },
    ];

    return Scaffold(
      backgroundColor: Color(0xFF1C6090),
      body: SingleChildScrollView(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            // App logo
            Container(
              padding: EdgeInsets.all(40),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(50),
              ),
              child: Icon(
                Icons.medical_services,
                size: 80,
                color: Color(0xFF1C6090),
              ),
            ),
            const SizedBox(height: 40),

            // App name
            Text(
              'Al-Ola Pharmacy',
              style: TextStyle(
                fontSize: 36,
                fontWeight: FontWeight.bold,
                color: Colors.white,
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 8),
            Text(
              'صيدلية العلا',
              style: TextStyle(
                fontSize: 18,
                color: Color(0xFFE8F2FF),
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 60),

            // Onboarding cards
            ...onboarding.map((step) => _buildOnboardingStep(context, step)).toList(),

            const SizedBox(height: 40),

            // Get started button
            ElevatedButton(
              onPressed: () {
                // TODO: Navigate to home
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.white,
                foregroundColor: Color(0xFF1C6090),
                padding: const EdgeInsets.symmetric(vertical: 16),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(30),
                ),
              ),
              child: const Text('ابدأ الآن',
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                  )),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildOnboardingStep(BuildContext context, Map<String, dynamic> step) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        children: [
          Icon(
            step['icon'],
            size: 40,
            color: Color(0xFF1C6090),
          ),
          const SizedBox(height: 12),
          Text(
            step['title'],
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.bold,
              color: Color(0xFF161C23),
            ),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 4),
          Text(
            step['description'],
            style: TextStyle(
              fontSize: 12,
              color: Color(0xFF717880),
            ),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }
}