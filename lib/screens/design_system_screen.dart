import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

class DesignSystemScreen extends StatelessWidget {
  const DesignSystemScreen({super.key});

  @override
  Widget build(BuildContext context) {
    // Colors from the Al-Ola Pharmacy Design System
    final ColorScheme colors = ColorScheme(
      brightness: Brightness.light,
      primary: Color(0xFF1C6090), // brand-emerald
      onPrimary: Color(0xFFFFFFFF),
      primaryContainer: Color(0xFF004A75), // brand-deep
      onPrimaryContainer: Color(0xFFE8F2FF), // brand-mint
      secondary: Color(0xFFA7391E),
      onSecondary: Color(0xFFFFFFFF),
      secondaryContainer: Color(0xFFFF7A59), // brand-coral
      onSecondaryContainer: Color(0xFF6E1500),
      tertiary: Color(0xFF7D5400),
      onTertiary: Color(0xFFFFFFFF),
      error: Color(0xFFBA1A1A),
      onError: Color(0xFFFFFFFF),
      background: Color(0xFFFBFAFE),
      onBackground: Color(0xFF161C23),
      surface: Color(0xFFF8F9FE),
      onSurface: Color(0xFF161C23),
      outline: Color(0xFF717880),
      outlineVariant: Color(0xFFC1C7D0),
    );

    return Scaffold(
      appBar: AppBar(
        title: Text('نظام التصميم',
            style: TextStyle(color: colors.onPrimary)),
        backgroundColor: Color(0xFF1C6090),
        foregroundColor: Colors.white,
      ),
      body: SingleChildScrollView(
        padding: EdgeInsets.all(20),
        child: Column(
          crossAxis: CrossAxisAlignment.stretch,
          children: [
            // استعراض الألوان الرئيسية
            _buildColorRow(context, 'brand-emerald', colors.primary),
            _buildColorRow(context, 'brand-deep', colors.primaryContainer),
            _buildColorRow(context, 'brand-mint', colors.secondaryContainer),
            _buildColorRow(context, 'brand-coral', colors.secondary),
            _buildColorRow(context, 'brand-ink', colors.onBackground),
            _buildColorRow(context, 'brand-bg', colors.background),
            _buildColorRow(context, 'surface', colors.surface),

            const SizedBox(height: 32),

            // الأمثلة على الاستخدام
            Text(
              'استخدام الألوان في التطبيق:',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
                color: colors.onBackground,
              ),
            ),
            const SizedBox(height: 24),

            // أمثلة عملية
            _buildColorUsageExample(
              context,
              label: 'زر رئيسي',
              color: colors.primary,
              onColor: colors.onPrimary,
              borderColor: colors.primaryContainer,
            ),
            _buildColorUsageExample(
              context,
              label: 'خلفية شاشة',
              color: colors.background,
              onColor: colors.onBackground,
            ),
            _buildColorUsageExample(
              context,
              label: 'بطاقة',
              color: colors.surface,
              onColor: colors.onSurface,
            ),
            _buildColorUsageExample(
              context,
              label: 'نص ثانوي',
              color: colors.onSecondary,
              onColor: colors.secondary,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildColorRow(BuildContext context, String name, Color color) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Row(
        children: [
          // مربع اللون
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: color,
              borderRadius: BorderRadius.circular(8),
            ),
          ),
          const SizedBox(width: 12),
          // الاسم والHex
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  name,
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w500,
                    color: Color(0xFF161C23),
                  ),
                ),
                Text(
                  '#${color.value.toRadixString(16).padLeft(6, '0')}',
                  style: TextStyle(
                    fontSize: 11,
                    color: Color(0xFF717880),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildColorUsageExample(
      BuildContext context, {
        required String label,
        required Color color,
        required Color onColor,
        Color? borderColor,
      }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 20),
      child: Row(
        children: [
          // label
          Expanded(
            child: Text(
              label,
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w500,
                color: Color(0xFF161C23),
              ),
            ),
          ),
          // العنصر الفملي
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: color,
              borderRadius: BorderRadius.circular(10),
              border: borderColor != null
                  ? Border.all(color: borderColor)
                  : null,
            ),
          ),
          const SizedBox(width: 12),
          // النص على اللون
          Text(
            'on $onColor',
            style: TextStyle(
              color: onColor,
              fontSize: 11,
            ),
          ),
        ],
      ),
    );
  }
}