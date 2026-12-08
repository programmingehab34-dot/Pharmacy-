import 'package:flutter/material.dart';

class NotificationsScreen extends StatelessWidget {
  const NotificationsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final ColorScheme colorScheme = Theme.of(context).colorScheme;

    // Sample notifications data
    final List<Map<String, dynamic>> notifications = [
      {
        'icon': Icons.medical_services,
        'title': 'طلب جديد',
        'message': 'عميل جديد قام بطلب أدوية',
        'time': 'منذ 10 دقائق',
        'isRead': false,
      },
      {
        'icon': Icons.shopping_cart,
        'title': 'طلب جاهز',
        'message': 'طلب #ORD-003 جاهز للتسليم',
        'time': 'منذ ساعة',
        'isRead': true,
      },
      {
        'icon': Icons.person,
        'title': 'تحديث الملف',
        'message': 'تم تحديث بيانات الملف الشخصي',
        'time': 'منذ 2 يوم',
        'isRead': true,
      },
    ];

    return Scaffold(
      appBar: AppBar(
        title: Text('الإشعارات',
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
              'إشعاراتك',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
                color: colorScheme.onBackground,
              ),
            ),
            const SizedBox(height: 24),

            // Notifications list
            ...notifications.map((notif) => _buildNotificationItem(context, notif)).toList(),

            const SizedBox(height: 32),

            // Mark all as read button
            Align(
              alignment: Alignment.centerRight,
              child: TextButton(
                onPressed: () {
                  // TODO: Mark all as read
                },
                child: Text(
                  'تمييز الكل كمقروء',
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

  Widget _buildNotificationItem(BuildContext context, Map<String, dynamic> notif) {
    final colorScheme = Theme.of(context).colorScheme;
    bool isRead = notif['isRead'] as bool;
    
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
        color: isRead ? null : Color(0xFFF8F9FE),
      ),
      child: Row(
        children: [
          // Icon
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: Color(0xFFE8F2FF),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(
              notif['icon'],
              size: 20,
              color: Color(0xFF1C6090),
            ),
          ),
          const SizedBox(width: 12),

          // Content
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  notif['title'],
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.bold,
                    color: isRead ? Color(0xFF717880) : colorScheme.onBackground,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  notif['message'],
                  style: TextStyle(
                    fontSize: 11,
                    color: isRead ? Color(0xFF717880) : Color(0xFF161C23),
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  notif['time'],
                  style: TextStyle(
                    fontSize: 10,
                    color: Color(0xFF717880),
                  ),
                ),
              ],
            ),
          ),

          // Read indicator
          if (!isRead)
            Container(
              width: 8,
              height: 8,
              decoration: BoxDecoration(
                color: Color(0xFF1C6090),
                borderRadius: BorderRadius.circular(4),
              ),
            ),
        ],
      ),
    );
  }
}