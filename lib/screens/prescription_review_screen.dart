import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

class PrescriptionReviewScreen extends StatelessWidget {
  const PrescriptionReviewScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final ColorScheme colorScheme = Theme.of(context).colorScheme;

    return Scaffold(
      appBar: AppBar(
        title: Text('مراجعة الوصفات',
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
            // Header
            _buildPrescriptionHeader(context, colorScheme),
            const SizedBox(height: 24),

  // قائمة الأدوية الموجودة في الوصفة
            _buildMedicineList(context),
            const SizedBox(height: 32),

  // Instructions
            _buildInstructionsSection(context, colorScheme),
          ],
        ),
      ),
    );
  }

  Widget _buildPrescriptionHeader(BuildContext context, ColorScheme colorScheme) {
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: Color(0xFFE8F2FF),
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.05),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxis: CrossAxisAlignment.stretch,
        children: [
          // Prescription ID
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: const Text(
                  'Rx-2026-8847',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.bold,
                    color: Color(0xFF1C6090),
                  ),
                ),
              ),
              const Spacer(),
              // Status
              Container(
                padding: const EdgeInsets.symmetric(vertical: 4, horizontal: 12),
                decoration: BoxDecoration(
                  color: Color(0xFF1C6090).withOpacity(0.1),
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: Color(0xFF1C6090)),
                ),
                child: Text(
                  'مفعل',
                  style: TextStyle(
                    fontSize: 10,
                    fontWeight: FontWeight.bold,
                    color: Color(0xFF1C6090),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),

  // Doctor info
          Row(
            children: [
              Icon(
                Icons.star,
                size: 16,
                color: Color(0xFFFF7A59),
              ),
              const SizedBox(width: 6),
              Text(
                'د. سارة محمد - الصيدلي المشرف',
                style: TextStyle(
                  fontSize: 12,
                  color: Color(0xFF161C23),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildMedicineList(BuildContext context) {
    // Sample medicines from prescription
    final List<Map<String, dynamic>> medicines = [
      {'name': 'أسيتامينوفن 500 مجم', 'quantity': '10 tabs', 'instructions': 'بعد الأكل'},
      {'name': 'إيبوبروفين 400 مجم', 'quantity': '5 tabs', 'instructions': 'عند الحاجة'},
      {'name': 'أموكسيسيلين 250 مجم', 'quantity': '10 caps', 'instructions': 'كل 8 ساعات'},
    ];

    return Column(
      crossAxis: CrossAxisAlignment.stretch,
      children: List.generate(medicines.length, (index) => _buildMedicineItem(context, medicines[index])),
    );
  }

  Widget _buildMedicineItem(BuildContext context, Map<String, dynamic> medicine) {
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
          // أيقونة الدواء
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: Color(0xFF1C6090).withOpacity(0.1),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(
              Icons.medication,
              color: Color(0xFF1C6090),
              size: 22,
            ),
          ),
          const SizedBox(width: 16),

  // Medicine details
          Expanded(
            child: Column(
              crossAxis: CrossAxisAlignment.start,
              children: [
                Text(
                  medicine['name'],
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.bold,
                    color: Color(0xFF161C23),
                  ),
                ),
                const SizedBox(height: 4),
                Row(
                  children: [
                    Text(
                      '${medicine['quantity']} - ',
                      style: TextStyle(fontSize: 11, color: Color(0xFF717880)),
                    ),
                    Text(
                      medicine['instructions'],
                      style: TextStyle(
                        fontSize: 11,
                        color: Color(0xFF1C6090),
                        fontStyle: FontStyle.italic,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),

          // Take button
          ElevatedButton(
            onPressed: () {},
            style: ElevatedButton.styleFrom(
              backgroundColor: Color(0xFF1C6090),
              foregroundColor: Colors.white,
              padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 12),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(20),
              ),
            ),
            child: Text('تناول',
                style: TextStyle(
                  fontSize: 10,
                  fontWeight: FontWeight.bold,
                )),
          ),
        ],
      ),
    );
  }

  Widget _buildInstructionsSection(BuildContext context, ColorScheme colorScheme) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Color(0xFFF8F9FE),
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.03),
            blurRadius: 6,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Column(
        crossAxis: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Icon(
                Icons.description,
                size: 20,
                color: Color(0xFF1C6090),
              ),
              const SizedBox(width: 8),
              Text(
                'تعليمات الاستخدام',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                  color: Color(0xFF161C23),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Text(
            '• تناول الدواء مع الطعام إن أمكن\n• لا تتجاوز الجرعة الموصوفة\n• استشر الطبيب إذا استمرت الأعراض لأكثر من 3 أيام',
            style: TextStyle(
              fontSize: 12,
              color: Color(0xFF161C23),
              height: 1.5,
            ),
          ),
        ],
      ),
    );
  }
}