import 'package:flutter/material.dart';

class OrderDetailScreen extends StatelessWidget {
  const OrderDetailScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final ColorScheme colorScheme = Theme.of(context).colorScheme;

    // Sample order details
    final order = {
      'id': '#ORD-005',
      'customer': 'محمد سالم',
      'date': '2026-12-07',
      'status': 'delivered',
      'items': [
        {'name': 'أسيتامينوفن 500 مجم', 'quantity': 2, 'price': 15.50},
        {'name': 'إيبوبروفين 400 مجم', 'quantity': 1, 'price': 22.00},
      ],
      'total': 53.00,
      'payment': 'نفاذ الدفع',
      'delivery': 'توصيل',
    };

    // Status color
    Color statusColor;
    String statusText;
    switch (order['status']) {
      case 'delivered':
        statusColor = Color(0xFF1C6090);
        statusText = 'مكتمل';
        break;
      case 'processing':
        statusColor = Color(0xFF1C6090);
        statusText = 'قيد المعالجة';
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
        title: Text('تفاصيل الطلب',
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

  // Items list
            _buildItemsList(context, order['items'] as List<dynamic>),
            const SizedBox(height: 24),

  // Order info
            _buildOrderInfo(context, order),

            const SizedBox(height: 32),

            // Action buttons
            _buildActionButtons(context),
          ],
        ),
      ),
    );
  }

  Widget _buildOrderHeader(BuildContext context, Map<String, dynamic> order,
      Color statusColor, String statusText) {
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: Color(0xFFF8F9FE),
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
          const SizedBox(height: 12),

          // Customer info
          Row(
            children: [
              Icon(
                Icons.person_outline,
                size: 16,
                color: Color(0xFF717880),
              ),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  'العميل: ${order['customer']}',
                  style: TextStyle(
                    fontSize: 13,
                    color: Color(0xFF717880),
                  ),
                ),
              ),
            ],
          ),

          // Date
          Text(
            'التاريخ: ${order['date']}',
            style: TextStyle(
              fontSize: 12,
              color: Color(0xFF717880),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildItemsList(BuildContext context, List items) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: List.generate(items.length, (index) => _buildItemRow(context, items[index])),
    );
  }

  Widget _buildItemRow(BuildContext context, Map<String, dynamic> item) {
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
          // Medicine image/icon
          Container(
            width: 60,
            height: 60,
            decoration: BoxDecoration(
              color: Color(0xFFE8F2FF),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(
              Icons.medication,
              size: 28,
              color: Color(0xFF1C6090),
            ),
          ),
          const SizedBox(width: 16),

          // Medicine details
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  item['name'],
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.bold,
                    color: Color(0xFF161C23),
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 4),
                Text(
                  'الكمية: ${item['quantity']}',
                  style: TextStyle(
                    fontSize: 11,
                    color: Color(0xFF717880),
                  ),
                ),
              ],
            ),
          ),

          // Price
          Text(
            '\$${item['price'].toStringAsFixed(2)}',
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.bold,
              color: Color(0xFF1C6090),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildOrderInfo(BuildContext context, Map<String, dynamic> order) {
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
                'الإجمالي',
                style: TextStyle(
                  fontSize: 14,
                  color: Color(0xFF717880),
                ),
              ),
              Text(
                '\$${order['total']}',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                  color: Color(0xFF1C6090),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'طريقة الدفع',
                style: TextStyle(
                  fontSize: 14,
                  color: Color(0xFF717880),
                ),
              ),
              Text(
                '${order['payment']}',
                style: TextStyle(
                  fontSize: 14,
                  color: Color(0xFF161C23),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'طريقة التوصيل',
                style: TextStyle(
                  fontSize: 14,
                  color: Color(0xFF717880),
                ),
              ),
              Text(
                '${order['delivery']}',
                style: TextStyle(
                  fontSize: 14,
                  color: Color(0xFF161C23),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildActionButtons(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.end,
      children: [
        ElevatedButton(
          onPressed: () {},
          style: ElevatedButton.styleFrom(
            backgroundColor: Colors.transparent,
            foregroundColor: Color(0xFF1C6090),
            elevation: 0,
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
              side: BorderSide(color: Color(0xFF1C6090)),
            ),
          ),
          child: Text('اطلب مرة أخرى',
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.bold,
              )),
        ),
        const SizedBox(width: 8),
        ElevatedButton(
          onPressed: () {},
          style: ElevatedButton.styleFrom(
            backgroundColor: Color(0xFF1C6090),
            foregroundColor: Colors.white,
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
            ),
          ),
          child: Text(' طباعة الفاتورة',
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.bold,
              )),
        ),
      ],
    );
  }
}