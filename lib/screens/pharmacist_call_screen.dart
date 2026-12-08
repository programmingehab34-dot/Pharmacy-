import 'package:flutter/material.dart';

class PharmacistCallScreen extends StatelessWidget {
  const PharmacistCallScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final ColorScheme colorScheme = Theme.of(context).colorScheme;

    return Scaffold(
      appBar: AppBar(
        title: Text('اتصال بالصيدلي',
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
            // Connection status
            _buildConnectionStatus(colorScheme),
            const SizedBox(height: 24),

  // Contact options
            _buildContactOption(context, Icons.phone, 'اتصال صوتي',
                'اتصال مباشر مع صيدلي',
                Color(0xFF1C6090)),
            const SizedBox(height: 16),
            _buildContactOption(context, Icons.chat_bubble_outline, 'чат كتابي',
                'تواصل كتابة مع الصيدلي',
                Color(0xFFFF7A59)),
            const SizedBox(height: 16),
            _buildContactOption(context, Icons.calendar_today, 'تحديد موعد',
                'تحديد وقت للاتصال',
                Color(0xFF004A75)),

            const SizedBox(height: 32),

  // Current wait time
            _buildWaitTime(context),
          ],
        ),
      ),
    );
  }

  Widget _buildConnectionStatus(ColorScheme colorScheme) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Color(0xFFE8F2FF),
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.05),
            blurRadius: 6,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Row(
        children: [
          // Status circle
          CircleAvatar(
            radius: 16,
            backgroundColor: Color(0xFF1C6090).withOpacity(0.1),
            child: Icon(
              Icons.phone_enabled,
              color: Color(0xFF1C6090),
              size: 16,
            ),
          ),
          const SizedBox(width: 12),

  // Status text
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'متصل بالصيدلي',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                    color: Color(0xFF1C6090),
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  'متوسط وقت الانتظار: 2-3 دقائق',
                  style: TextStyle(
                    fontSize: 12,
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

  Widget _buildContactOption(
      BuildContext context, IconData icon, String title, String subtitle, Color color) {
    final colorScheme = Theme.of(context).colorScheme;
    return InkWell(
      onTap: () {
        // TODO: Handle contact method
      },
      borderRadius: BorderRadius.circular(12),
      child: Container(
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
            // Icon container
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: color.withOpacity(0.1),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Icon(icon, color: color, size: 22),
            ),
            const SizedBox(width: 16),

  // Text columns
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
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

            // Arrow indicator
            Icon(
              Icons.arrow_forward_ios,
              size: 14,
              color: Color(0xFFC1C7D0),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildWaitTime(BuildContext context) {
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
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            'في الانتظار حالياً',
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.bold,
              color: Color(0xFF161C23),
            ),
          ),
          const SizedBox(height: 8),
          LinearProgressIndicator(
            value: 0.4,
            backgroundColor: Color(0xFFE8F2FF),
            color: Color(0xFF1C6090),
          ),
          const SizedBox(height: 8),
          Text(
            '47 شخصًا في الانتظار',
            style: TextStyle(
              fontSize: 11,
              color: Color(0xFF717880),
            ),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }
}