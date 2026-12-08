import 'package:flutter/material.dart';

class OrderTrackingScreen extends StatelessWidget {
  const OrderTrackingScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final ColorScheme colorScheme = Theme.of(context).colorScheme;

    // Sample order tracking data
    final order = {
      'id': '#ORD-003',
      'customer': 'خالد سالم',
      'items': 'أسيتامينوفن × 2, إيبوبروفين × 1',
      'status': 'in_transit',
      'currentLocation': 'المستشفى المركزي',
      'progress': 0.65,
      'estimatedDelivery': '2026-12-08 14:30',
    };

    // Status color
    Color statusColor;
    String statusText;
    switch (order['status']) {
      case 'delivered':
        statusColor = Color(0xFF1C6090);
        statusText = 'مكتمل';
        break;
      case 'out_for_delivery':
        statusColor = Color(0xFFFF7A59);
        statusText = 'في طريق التوصيل';
        break;
      case 'in_transit':
        statusColor = Color(0xFF1C6090);
        statusText = 'في الطريق';
        break;
      case 'pending':
        statusColor = Color(0xFFFF7A59);
        statusText = 'في انتظار';
        break;
      default:
        statusColor = Color(0xFF717880);
        statusText = 'غير معروف';
    }

    return Scaffold(
      appBar: AppBar(
        title: Text(' تتبع الطلب',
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
            // Order header
            _buildOrderHeader(context, order, statusColor, statusText),
            const SizedBox(height: 24),

  // Progress bar
            _buildProgressBar(context, (order['progress'] as num).toDouble()),
            const SizedBox(height: 24),

  // Status card
            _buildStatusCard(context, order, statusColor),

            const SizedBox(height: 32),

  // Estimated delivery
            _buildEstimatedDelivery(context, order),

            const SizedBox(height: 32),

  // Contact support
            ElevatedButton.icon(
              onPressed: () {
                // TODO: Contact support
              },
              icon: Icon(Icons.phone, size: 20),
              label: Text('اتصال بالدعم',
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.bold,
                  )),
              style: ElevatedButton.styleFrom(
                backgroundColor: Color(0xFFE8F2FF),
                foregroundColor: Color(0xFF1C6090),
                padding: const EdgeInsets.symmetric(vertical: 12),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                  side: BorderSide(color: Color(0xFF1C6090)),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildOrderHeader(BuildContext context, Map<String, dynamic> order,
      Color statusColor, String statusText) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Color(0xFFF8F9FE),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                order['id'],
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                  color: Color(0xFF161C23),
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(vertical: 6, horizontal: 12),
                decoration: BoxDecoration(
                  color: statusColor.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: statusColor),
                ),
                child: Text(
                  statusText,
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.bold,
                    color: statusColor,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),

          // Customer
          Row(
            children: [
              Icon(
                Icons.person_outline,
                size: 14,
                color: Color(0xFF717880),
              ),
              const SizedBox(width: 6),
              Text(
                'العميل: ${order['customer']}',
                style: TextStyle(
                  fontSize: 12,
                  color: Color(0xFF717880),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildProgressBar(BuildContext context, double progress) {
    return Container(
      height: 8,
      decoration: BoxDecoration(
        color: Color(0xFFE8F2FF),
        borderRadius: BorderRadius.circular(4),
      ),
      child: LinearProgressIndicator(
        value: progress.clamp(0.0, 1.0).toDouble(),
        backgroundColor: Colors.transparent,
        valueColor: const AlwaysStoppedAnimation(Color(0xFF1C6090)),
        minHeight: 8,
      ),
    );
  }

  Widget _buildStatusCard(BuildContext context, Map<String, dynamic> order, Color statusColor) {
    final colorScheme = Theme.of(context).colorScheme;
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
      child: Row(
        children: [
          // Status circle
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: statusColor.withOpacity(0.1),
              borderRadius: BorderRadius.circular(20),
            ),
            child: Icon(
              Icons.check_circle,
              color: statusColor,
              size: 24,
            ),
          ),
          const SizedBox(width: 16),

  // Status details
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'حالة الطلب',
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.bold,
                    color: Color(0xFF161C23),
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  '${order['status'].toString().replaceAll('_', ' ')}',
                  style: TextStyle(
                    fontSize: 14,
                    color: colorScheme.onBackground,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  'التاريخ: ${order['estimatedDelivery']}',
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

  Widget _buildEstimatedDelivery(BuildContext context, Map<String, dynamic> order) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Color(0xFFF8F9FE),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        children: [
          Icon(
            Icons.calendar_today,
            size: 20,
            color: Color(0xFF1C6090),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              'التوصيل المتوقع: ${order['estimatedDelivery']}',
              style: TextStyle(
                fontSize: 14,
                color: Color(0xFF161C23),
              ),
            ),
          ),
        ],
      ),
    );
  }
}