import 'package:flutter/material.dart';

class AdminOrdersScreen extends StatelessWidget {
  const AdminOrdersScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final ColorScheme colorScheme = Theme.of(context).colorScheme;

    // Sample orders data
    final List<Map<String, dynamic>> orders = [
      {
        'id': '#ORD-001',
        'customer': 'محمد أحمد',
        'items': 'أسيتامينوفن × 2, إيبوبروفين × 1',
        'total': 45.50,
        'status': 'delivered',
        'date': '2026-12-05',
      },
      {
        'id': '#ORD-002',
        'customer': 'فاطمة علي',
        'items': 'أموكسيسيلين × 3',
        'total': 68.00,
        'status': 'processing',
        'date': '2026-12-06',
      },
      {
        'id': '#ORD-003',
        'customer': 'خالد سالم',
        'items': 'دواء ضغط × 1',
        'total': 32.20,
        'status': 'pending',
        'date': '2026-12-07',
      },
    ];

    return Scaffold(
      appBar: AppBar(
        title: Text('طلباتي',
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
              'طلبات العملاء',
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.bold,
                color: colorScheme.onBackground,
              ),
            ),
            const SizedBox(height: 24),

            // قائمة الطلبات
            ...orders.map((order) => _buildOrderCard(context, order)).toList(),
          ],
        ),
      ),
    );
  }

  Widget _buildOrderCard(BuildContext context, Map<String, dynamic> order) {
    final colorScheme = Theme.of(context).colorScheme;
    // Determine status color
    Color statusColor;
    String statusText;
    switch (order['status']) {
      case 'delivered':
        statusColor = Color(0xFF1C6090);
        statusText = 'تم التوصيل';
        break;
      case 'processing':
        statusColor = Color(0xFF1C6090);
        statusText = 'قيد المعالجة';
        break;
      case 'pending':
        statusColor = Color(0xFFFF7A59); // coral
        statusText = 'في انتظار';
        break;
      default:
        statusColor = Color(0xFF717880);
        statusText = 'غير معروف';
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
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Header order info
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                order['id'],
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.bold,
                  color: colorScheme.onBackground,
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(vertical: 4, horizontal: 8),
                decoration: BoxDecoration(
                  color: statusColor.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: statusColor),
                ),
                child: Text(
                  statusText,
                  style: TextStyle(
                    fontSize: 10,
                    fontWeight: FontWeight.bold,
                    color: statusColor,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),

          // Customer and items
          Text(
            'العميل: ${order['customer']}',
            style: TextStyle(
              fontSize: 12,
              color: Color(0xFF717880),
            ),
          ),
          const SizedBox(height: 4),
          Text(
            'المنتجات: ${order['items']}',
            style: TextStyle(
              fontSize: 12,
              color: Color(0xFF717880),
            ),
          ),
          const SizedBox(height: 4),
          Text(
            'الإجمالي: \$${order['total']}',
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.bold,
              color: Color(0xFF1C6090),
            ),
          ),
          const SizedBox(height: 8),

          // Operation buttons
          Row(
            mainAxisAlignment: MainAxisAlignment.end,
            children: [
              ElevatedButton(
                onPressed: () {},
                style: ElevatedButton.styleFrom(
                  backgroundColor: Color(0xFF1C6090),
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(20),
                  ),
                ),
                child: Text('تفاصيل',
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.bold,
                    )),
              ),
              const SizedBox(width: 8),
              ElevatedButton(
                onPressed: () {},
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.transparent,
                  foregroundColor: Color(0xFF1C6090),
                  elevation: 0,
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(20),
                    side: BorderSide(color: Color(0xFF1C6090)),
                  ),
                ),
                child: Text('تحديث الحالة',
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.bold,
                    )),
              ),
            ],
          ),
        ],
      ),
    );
  }
}