import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

class AdminShiftsScreen extends StatelessWidget {
  const AdminShiftsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final ColorScheme colorScheme = Theme.of(context).colorScheme;

    return Scaffold(
      appBar: AppBar(
        title: Text('إدارة الشيفات',
            style: TextStyle(color: colorScheme.onBackground)),
        backgroundColor: Colors.transparent,
        elevation: 0,
        iconTheme: IconThemeData(color: colorScheme.onBackground),
      ),
      body: SingleChildScrollView(
        padding: EdgeInsets.all(20),
        child: Column(
          crossAxis: CrossAxisAlignment.stretch,
          children: [
            // عنوان الصفحة
            Text(
              'قائمة الشيفات',
              style: TextStyle(
                fontSize: 22,
                fontWeight: FontWeight.bold,
                color: colorScheme.onBackground,
              ),
            ),
            const SizedBox(height: 24),

  // شيفز aktuell
            _buildSectionTitle(context, 'الشيفات الحالية'),
            const SizedBox(height: 12),

            // قائمة الشيفات
            _buildShiftCard(context, 'الأjourd'hui', '8:00 - 14:00', 'أحمد علي', Color(0xFF1C6090)),
            _buildShiftCard(context, 'Gestern', '14:00 - 20:00', 'فاطمة حسين', Color(0xFF004A75)),
            _buildShiftCard(context, 'Morgen', '8:00 - 16:00', 'محمد سالم', Color(0xFFE8F2FF)),

            const SizedBox(height: 32),

  // زر إضافة Shift
            ElevatedButton(
              onPressed: () {
                // TODO: Add new shift
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: Color(0xFF1C6090),
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(vertical: 16),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              child: const Text('إضافة shift جديد',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                  )),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSectionTitle(BuildContext context, String title) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Text(
        title,
        style: TextStyle(
          fontSize: 16,
          fontWeight: FontWeight.w600,
          color: Color(0xFF161C23),
        ),
      ),
    );
  }

  Widget _buildShiftCard(BuildContext context, String date, String time, String pharmacist, Color color) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.03),
            blurRadius: 6,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Row(
        children: [
          // دائرة الحالة
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: color.withOpacity(0.1),
              borderRadius: BorderRadius.circular(20),
            ),
            child: Icon(
              Icons.schedule,
              color: color,
              size: 20,
            ),
          ),
          const SizedBox(width: 12),

          // تفاصيل الشفت
          Expanded(
            child: Column(
              crossAxis: CrossAxisAlignment.start,
              children: [
                Text(
                  '$pharmacist',
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.bold,
                    color: Color(0xFF161C23),
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  '$date - $time',
                  style: TextStyle(
                    fontSize: 12,
                    color: Color(0xFF717880),
                  ),
                ),
              ],
            ),
          ),

  // Operations buttons
          Row(
            children: [
              IconButton(
                onPressed: () {},
                icon: Icon(Icons.edit, size: 18, color: Color(0xFF1C6090)),
                tooltip: 'Edit',
              ),
              IconButton(
                onPressed: () {},
                icon: Icon(Icons.delete, size: 18, color: Color(0xFFBA1A1A)),
                tooltip: 'Delete',
              ),
            ],
          ),
        ],
      ),
    );
  }
}