import 'package:flutter/material.dart';

class AR01Screen extends StatelessWidget {
  const AR01Screen({super.key});

  @override
  Widget build(BuildContext context) {
    // Arabic locale demo
    final ColorScheme colorScheme = Theme.of(context).colorScheme;

    return Scaffold(
      appBar: AppBar(
        title: Text('اللغة العربية',
            style: TextStyle(color: colorScheme.onBackground)),
        backgroundColor: Colors.transparent,
        elevation: 0,
        iconTheme: IconThemeData(color: colorScheme.onBackground),
      ),
      body: SingleChildScrollView(
        padding: EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Arabic welcome text
            Text(
              'أهلاً بك في تطبيق',
              style: TextStyle(
                fontSize: 24,
                fontWeight: FontWeight.bold,
                color: colorScheme.onBackground,
              ),
              textAlign: TextAlign.right,
            ),
            const SizedBox(height: 4),
            Text(
              'صيدلية العلا',
              style: TextStyle(
                fontSize: 24,
                fontWeight: FontWeight.bold,
                color: Color(0xFF1C6090),
              ),
              textAlign: TextAlign.right,
            ),
            const SizedBox(height: 24),

            // RTL demonstration
            Text(
              'هذا التطبيق تم إنشاؤه بالكامل للعربية',
              style: TextStyle(
                fontSize: 16,
                color: Color(0xFF717880),
              ),
              textAlign: TextAlign.right,
            ),
            const SizedBox(height: 8),
            Text(
              'من اليمين إلى اليسار',
              style: TextStyle(
                fontSize: 16,
                color: Color(0xFF717880),
              ),
              textAlign: TextAlign.right,
            ),
            const SizedBox(height: 24),

            // Features list
            _buildFeatureItem(context, Icons.medical_services, 'الاستشارات الدوائية'),
            _buildFeatureItem(context, Icons.local_pharmacy, 'الصيدليات القريبة'),
            _buildFeatureItem(context, Icons.chat, 'التحدث مع صيدلي'),
            _buildFeatureItem(context, Icons.shopping_cart, 'عربة التسوق'),
          ],
        ),
      ),
    );
  }

  Widget _buildFeatureItem(BuildContext context, IconData icon, String label) {
    final colorScheme = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: Color(0xFFE8F2FF),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Icon(icon, color: Color(0xFF1C6090), size: 20),
          ),
          const SizedBox(width: 12),
          Text(
            label,
            style: TextStyle(
              fontSize: 14,
              color: colorScheme.onBackground,
            ),
          ),
        ],
      ),
    );
  }
}