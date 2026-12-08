import 'package:flutter/material.dart';

class MedRemindersScreen extends StatelessWidget {
  const MedRemindersScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final ColorScheme colorScheme = Theme.of(context).colorScheme;

    // Sample reminders data
    final List<Map<String, dynamic>> reminders = [
      {
        'medicine': 'أسيتامينوفن 500 مجم',
        'time': '08:00',
        'status': 'taken',
      },
      {
        'medicine': 'إيبوبروفين 400 مجم',
        'time': '14:00',
        'status': 'pending',
      },
      {
        'medicine': 'أموكسيسيلين 250 مجم',
        'time': '20:00',
        'status': 'pending',
      },
    ];

    return Scaffold(
      appBar: AppBar(
        title: Text('التذكيرات',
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
            // Today's date
            Text(
              'تذكيرات اليوم',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
                color: colorScheme.onBackground,
              ),
            ),
            const SizedBox(height: 24),

            // Reminders list
            ...reminders.map((reminder) => _buildReminderItem(context, reminder)).toList(),

            const SizedBox(height: 32),

            // Add new reminder button
            ElevatedButton.icon(
              onPressed: () {
                // TODO: Add new reminder
              },
              icon: const Icon(Icons.add_circle_outline),
              label: const Text('إضافة تذكير جديد'),
              style: ElevatedButton.styleFrom(
                backgroundColor: Color(0xFF1C6090),
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(vertical: 16),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildReminderItem(BuildContext context, Map<String, dynamic> reminder) {
    final colorScheme = Theme.of(context).colorScheme;
    Color statusColor;
    IconData statusIcon;
    
    if (reminder['status'] == 'taken') {
      statusColor = Color(0xFF1C6090);
      statusIcon = Icons.check_circle;
    } else {
      statusColor = Color(0xFFFF7A59);
      statusIcon = Icons.access_time;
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
          // Time circle
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: statusColor.withOpacity(0.1),
              borderRadius: BorderRadius.circular(16),
            ),
            child: Icon(
              statusIcon,
              color: statusColor,
              size: 20,
            ),
          ),
          const SizedBox(width: 12),

          // Medicine info
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  reminder['medicine'],
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.bold,
                    color: colorScheme.onBackground,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  'في:${reminder['time']}',
                  style: TextStyle(
                    fontSize: 11,
                    color: Color(0xFF717880),
                  ),
                ),
              ],
            ),
          ),

          // Take button (if not taken)
          if (reminder['status'] != 'taken')
            ElevatedButton(
              onPressed: () {},
              style: ElevatedButton.styleFrom(
                backgroundColor: Color(0xFF1C6090),
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(vertical: 6, horizontal: 12),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(20),
                ),
              ),
              child: Text('تaken',
                  style: TextStyle(
                    fontSize: 10,
                    fontWeight: FontWeight.bold,
                  )),
            ),
        ],
      ),
    );
  }
}