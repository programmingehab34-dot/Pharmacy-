import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

class UploadPrescriptionScreen extends StatelessWidget {
  const UploadPrescriptionScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final ColorScheme colorScheme = Theme.of(context).colorScheme;

    return Scaffold(
      appBar: AppBar(
        title: Text('رفع وصفة طبية',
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
            _buildHeader(context, colorScheme),
            const SizedBox(height: 24),

  // Prescription type selection
            _buildPrescriptionType(context, colorScheme),
            const SizedBox(height: 24),

  // Document upload
            _buildUploadSection(context, colorScheme),
            const SizedBox(height: 32),

  // Preview and submit
            _buildPreviewAndSubmit(context, colorScheme),
          ],
        ),
      ),
    );
  }

  Widget _buildHeader(BuildContext context, ColorScheme colorScheme) {
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: Color(0xFF1C6090),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Center(
        child: Text(
          'رفع وصفة طبية',
          style: TextStyle(
            fontSize: 24,
            fontWeight: FontWeight.bold,
            color: Colors.white,
          ),
        ),
      ),
    );
  }

  Widget _buildPrescriptionType(BuildContext context, ColorScheme colorScheme) {
    return Container(
      padding: const EdgeInsets.all(20),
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
      child: Column(
        crossAxis: CrossAxisAlignment.stretch,
        children: [
          _buildPrescriptionTypeOption(
            context,
            'صورة جديدة',
            'التقاط صورة جديدة للوصفة',
            Icons.camera_alt,
            Color(0xFF1C6090),
          ),
          const Divider(height: 24),
          _buildPrescriptionTypeOption(
            context,
            'اختيار من المعرض',
            'اختيار صورة من معرض الصور',
            Icons.photo_library,
            Color(0xFF717880),
          ),
        ],
      ),
    );
  }

  Widget _buildPrescriptionTypeOption(
      BuildContext context, String title, String subtitle, IconData icon, Color color) {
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
            // Icon
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: color.withOpacity(0.1),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Icon(icon, color: color, size: 20),
            ),
            const SizedBox(width: 16),

            // Text
            Expanded(
              child: Column(
                crossAxis: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.bold,
                      color: colorScheme.onBackground,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    subtitle,
                    style: TextStyle(
                      fontSize: 11,
                      color: Color(0xFF717880),
                    ),
                  ),
                ],
              ),
            ),

            // Arrow
            Icon(Icons.arrow_forward_ios, size: 14, color: Color(0xFFC1C7D0)),
          ],
        ),
      ),
    );
  }

  Widget _buildUploadSection(BuildContext context, ColorScheme colorScheme) {
    return Container(
      padding: const EdgeInsets.all(20),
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
      child: Column(
        crossAxis: CrossAxisAlignment.stretch,
        children: [
          // Drop zone or upload button
          GestureDetector(
            onTap: () {},
            child: Container(
              padding: const EdgeInsets.all(40),
              decoration: BoxDecoration(
                color: Color(0xFFFBFAFE),
                borderRadius: BorderRadius.circular(16),
                border: BorderDashed(
                  borderColor: Color(0xFFC1C7D0),
                  borderWidth: 2,
                ),
              ),
              child: Column(
                children: [
                  Icon(
                    Icons.cloud_upload_outlined,
                    size: 40,
                    color: Color(0xFFC1C7D0),
                  ),
                  const SizedBox(height: 12),
                  Text(
                    'رفع ملف صورة',
                    style: TextStyle(
                      fontSize: 14,
                      color: Color(0xFF717880),
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    '(JPG, PNG, MAX 5MB)',
                    style: TextStyle(
                      fontSize: 10,
                      color: Color(0xFF717880),
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),

          // Или текст
          Text(
            'أو اسحب الملف هنا',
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

  Widget _buildPreviewAndSubmit(BuildContext context, ColorScheme colorScheme) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Color(0xFFF8F9FE),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        crossAxis: CrossAxisAlignment.stretch,
        children: [
          Text(
            'ملف الوصفة',
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.bold,
              color: Color(0xFF161C23),
            ),
          ),
          const SizedBox(height: 12),

          // Preview area
          Container(
            height: 150,
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(12),
              border: Border(
                color: Color(0xFFC1C7D0),
                width: 1,
              ),
            ),
            child: Center(
              child: Text(
                                'معاينة الصورة ستظهر هنا',
                style: TextStyle(
                  fontSize: 12,
                  color: Color(0xFF717880),
                ),
              ),
            ),
          ),
          const SizedBox(height: 24),

          // Submit button
          ElevatedButton(
            onPressed: () {
              // TODO: Submit prescription
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: Color(0xFF1C6090),
              foregroundColor: Colors.white,
              padding: const EdgeInsets.symmetric(vertical: 16),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
            child: const Text('تأكيد الرفع',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                )),
          ),
        ],
      ),
    );
  }
}

// Helper for dashed border
BorderRadiusGeometry? _calculateBorderRadius(EdgeInsetsGeometry borderRadius) {
  return borderRadius;
}