import 'package:flutter/material.dart';

class AR03Screen extends StatelessWidget {
  const AR03Screen({super.key});

  @override
  Widget build(BuildContext context) {
    final ColorScheme colorScheme = Theme.of(context).colorScheme;

    return Scaffold(
      appBar: AppBar(
        title: Text('تفضيلات اللغة',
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
            Text(
              'اختر لغتك المفضلة',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
                color: colorScheme.onBackground,
              ),
              textAlign: TextAlign.right,
            ),
            const SizedBox(height: 24),

            // Language cards
            _buildLanguageCard(context, 'العربية', 'العربية (السعودية)', Color(0xFF1C6090), Icons.translate),
            const SizedBox(height: 12),
            _buildLanguageCard(context, 'English', 'English (United States)', Color(0xFF717880), Icons.translate),
            const SizedBox(height: 12),
            _buildLanguageCard(context, 'français', 'Français (France)', Color(0xFF717880), Icons.translate),

            const SizedBox(height: 32),

            // Reset button
            Align(
              alignment: Alignment.centerRight,
              child: TextButton(
                onPressed: () {
                  // TODO: Reset language
                },
                child: Text(
                  'إعادة الضبط',
                  style: TextStyle(
                    color: Color(0xFF1C6090),
                    fontSize: 12,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildLanguageCard(BuildContext context, String language, String region, Color color, IconData icon) {
    final colorScheme = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Color(0xFFE8F2FF),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        children: [
          // Language initials
          CircleAvatar(
            radius: 24,
            backgroundColor: color.withOpacity(0.1),
            child: Text(
              language.substring(0, 2).toUpperCase(),
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.bold,
                color: color,
              ),
            ),
          ),
          const SizedBox(width: 16),

          // Language details
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  language,
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                    color: colorScheme.onBackground,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  region,
                  style: TextStyle(
                    fontSize: 11,
                    color: Color(0xFF717880),
                  ),
                ),
              ],
            ),
          ),

          // Checkbox indicator
          Container(
            width: 24,
            height: 24,
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(6),
              border: Border.all(color: color, width: 2),
            ),
          ),
        ],
      ),
    );
  }
}