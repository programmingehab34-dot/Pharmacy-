import 'package:flutter/material.dart';

class AR02Screen extends StatelessWidget {
  const AR02Screen({super.key});

  @override
  Widget build(BuildContext context) {
    final ColorScheme colorScheme = Theme.of(context).colorScheme;

    return Scaffold(
      appBar: AppBar(
        title: Text('الإعدادات',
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
            // Language section
            _buildSectionTitle(context, 'إعدادات اللغة'),
            const SizedBox(height: 16),

            _buildLanguageOption(context, 'العربية', 'ar', Color(0xFF1C6090)),
            const SizedBox(height: 12),
            _buildLanguageOption(context, 'English', 'en', Color(0xFF717880)),
            const SizedBox(height: 12),
            _buildLanguageOption(context, 'français', 'fr', Color(0xFF717880)),

            const SizedBox(height: 32),

            // Appearance section
            _buildSectionTitle(context, 'مظهر التطبيق'),
            const SizedBox(height: 16),

            _buildAppearanceOption(context, 'وضع النهار', Icons.wb_sunny, Color(0xFF1C6090)),
            const SizedBox(height: 12),
            _buildAppearanceOption(context, 'وضع الليل', Icons.nightlight, Color(0xFF004A75)),
          ],
        ),
      ),
    );
  }

  Widget _buildSectionTitle(BuildContext context, String title) {
    return Text(
      title,
      style: TextStyle(
        fontSize: 16,
        fontWeight: FontWeight.bold,
        color: Color(0xFF161C23),
      ),
    );
  }

  Widget _buildLanguageOption(
      BuildContext context, String name, String code, Color color) {
    final colorScheme = Theme.of(context).colorScheme;
    return InkWell(
      onTap: () {},
      borderRadius: BorderRadius.circular(12),
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(12),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.03),
              blurRadius: 4,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Row(
          children: [
            // Flag or icon
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: color.withOpacity(0.1),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Icon(iconForLanguage(code), color: color, size: 20),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                name,
                style: TextStyle(
                  fontSize: 14,
                  color: colorScheme.onBackground,
                ),
              ),
            ),
            const Spacer(),
            Icon(Icons.check, size: 20, color: Color(0xFF1C6090)),
          ],
        ),
      ),
    );
  }

  Widget _buildAppearanceOption(
      BuildContext context, String title, IconData icon, Color color) {
    final colorScheme = Theme.of(context).colorScheme;
    return InkWell(
      onTap: () {},
      borderRadius: BorderRadius.circular(12),
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(12),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.03),
              blurRadius: 4,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: color.withOpacity(0.1),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Icon(icon, color: color, size: 20),
            ),
            const Spacer(),
            Text(
              title,
              style: TextStyle(
                fontSize: 14,
                color: colorScheme.onBackground,
              ),
            ),
            const Spacer(),
            Icon(Icons.arrow_forward_ios, size: 14, color: Color(0xFFC1C7D0)),
          ],
        ),
      ),
    );
  }

  IconData iconForLanguage(String code) {
    switch (code) {
      case 'ar':
        return Icons.language;
      case 'en':
        return Icons.language;
      case 'fr':
        return Icons.language;
      default:
        return Icons.language;
    }
  }
}