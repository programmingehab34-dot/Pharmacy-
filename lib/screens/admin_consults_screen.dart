import 'package:flutter/material.dart';

class AdminConsultsScreen extends StatelessWidget {
  const AdminConsultsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final ColorScheme colorScheme = Theme.of(context).colorScheme;

    // Sample consults data
    final List<Map<String, dynamic>> consults = [
      {
        'patient': 'أحمد محمد',
        'date': '2026-12-07',
        'time': '14:30',
        'issue': 'ارتفاع الحرارة',
        'status': 'pending',
      },
      {
        'patient': 'فاطمة علي',
        'date': '2026-12-06',
        'time': '10:15',
        'issue': 'سعال مزمن',
        'status': 'answered',
      },
      {
        'patient': 'محمد سالم',
        'date': '2026-12-05',
        'time': '09:00',
        'issue': 'صداع نصفي',
        'status': 'pending',
      },
    ];

    return Scaffold(
      appBar: AppBar(
        title: Text('الاستشارات',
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
              'استشارات Pharmacist',
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.bold,
                color: colorScheme.onBackground,
              ),
            ),
            const SizedBox(height: 24),

            // List of consults
            ...consults.map((consult) => _buildConsultCard(context, consult)).toList(),
          ],
        ),
      ),
    );
  }

  Widget _buildConsultCard(BuildContext context, Map<String, dynamic> consult) {
    final colorScheme = Theme.of(context).colorScheme;
    Color statusColor;
    switch (consult['status']) {
      case 'pending':
        statusColor = Color(0xFFFF7A59); // coral
        break;
      case 'answered':
        statusColor = Color(0xFF1C6090); // emerald
        break;
      default:
        statusColor = Color(0xFF717880);
    }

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
          // Patient info column
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'مريض: ${consult['patient']}',
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.bold,
                    color: colorScheme.onBackground,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  'التاريخ: ${consult['date']} - ${consult['time']}',
                  style: TextStyle(
                    fontSize: 11,
                    color: Color(0xFF717880),
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  'الشكوى: ${consult['issue']}',
                  style: TextStyle(
                    fontSize: 12,
                    color: Color(0xFF161C23),
                  ),
                ),
              ],
            ),
            ),
            // Status badge
            Container(
              padding: const EdgeInsets.symmetric(vertical: 6, horizontal: 12),
              decoration: BoxDecoration(
                color: statusColor.withOpacity(0.1),
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: statusColor),
              ),
              child: Text(
                ' ${consult['status']}',
                style: TextStyle(
                  fontSize: 10,
                  fontWeight: FontWeight.bold,
                  color: statusColor,
                ),
              ),
            ),
        ],
      ),
    );
  }
}