import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

class AdminReportsScreen extends StatelessWidget {
  const AdminReportsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final ColorScheme colorScheme = Theme.of(context).colorScheme;

    // Sample reports data
    final reports = [
      {
        'title': 'إجمالي المبيعات',
        'date': 'أبريل 2026',
        'value': '$89,500',
        'change': '+12%',
        'icon': Icons.trending_up,
        'color': Color(0xFF1C6090),
      },
      {
        'title': 'مخزون الأدوية',
        'date': 'أبريل 2026',
        'value': '4,520 وحدة',
        'change': '-5%',
        'icon': Icons.inventory,
        'color': Color(0xFFFF7A59),
      },
      {
        'title': 'رضا العملاء',
        'date': 'أبريل 2026',
        'value': '95%',
        'change': '+3%',
        'icon': Icons.sentiment_satisfied,
        'color': Color(0xFF1C6090),
      },
    ];

    return Scaffold(
      appBar: AppBar(
        title: Text('التقارير',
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
            Text(
              'تقارير شهرية',
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.bold,
                color: colorScheme.onBackground,
              ),
            ),
            const SizedBox(height: 24),

            // Reports grid
            GridView.builder(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 2,
                crossAxisSpacing: 12,
                mainAxisSpacing: 12,
                childAspectRatio: 1,
              ),
              itemCount: reports.length,
              itemBuilder: (context, index) => _buildReportCard(context, reports[index]),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildReportCard(BuildContext context, Map<String, dynamic> report) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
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
      child: Row(
        children: [
          // Icon
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: report['color'].withOpacity(0.1),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(
              report['icon'],
              size: 28,
              color: report['color'],
            ),
          ),
          const SizedBox(width: 16),

  // Report details
          Expanded(
            child: Column(
              crossAxis: CrossAxisAlignment.start,
              children: [
                Text(
                  report['title'],
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.bold,
                    color: Color(0xFF161C23),
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  report['date'],
                  style: TextStyle(
                    fontSize: 11,
                    color: Color(0xFF717880),
                  ),
                ),
              ],
            ),
          ),

  // Value and change
          Column(
            crossAxis: CrossAxisAlignment.end,
            children: [
              Text(
                report['value'],
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  color: report['color'],
                ),
              ),
              const SizedBox(height: 4),
              Text(
                '${report['change']} عن الشهر الماضي',
                style: TextStyle(
                  fontSize: 11,
                  color: Color(0xFF717880),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}