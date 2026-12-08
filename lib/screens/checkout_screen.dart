import 'package:flutter/material.dart';

class CheckoutScreen extends StatelessWidget {
  const CheckoutScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final ColorScheme colorScheme = Theme.of(context).colorScheme;

    // Sample items in cart
    final List<Map<String, dynamic>> items = [
      {'name': 'أسيتامينوفن 500 مجم', 'quantity': 2, 'price': 15.50},
      {'name': 'إيبوبروفين 400 مجم', 'quantity': 1, 'price': 22.00},
    ];

    // Calculate total
    double total = items.fold<double>(
        0.0,
        (sum, item) =>
            sum + (item['price'] as double) * (item['quantity'] as int));

    return Scaffold(
      appBar: AppBar(
        title: Text('إنهاء الطلب',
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
            // Order summary
            _buildOrderSummary(context, items, total),
            const SizedBox(height: 32),

            // Payment method
            _buildPaymentMethod(context, colorScheme),
            const SizedBox(height: 32),

            // Address selection
            _buildAddressSelection(context, colorScheme),
            const SizedBox(height: 32),

            // Place order button
            ElevatedButton(
              onPressed: () {
                // TODO: Place order
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: Color(0xFF1C6090),
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(vertical: 16),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              child: const Text('تأكيد الطلب',
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                  )),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildOrderSummary(BuildContext context, List items, double total) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Color(0xFFF8F9FE),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            'ملخص الطلب',
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.bold,
              color: Color(0xFF161C23),
            ),
          ),
          const SizedBox(height: 12),
          
          // Items list in summary
          ...items.map((item) => _buildSummaryItem(context, item)).toList(),
          const SizedBox(height: 16),
          
          // Divider
          Container(
            height: 1,
            color: Color(0xFFE0E0E0),
          ),
          const SizedBox(height: 16),
          
          // Total row
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'الإجمالي',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                  color: Color(0xFF161C23),
                ),
              ),
              Text(
                '\$${total.toStringAsFixed(2)}',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                  color: Color(0xFF1C6090),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildSummaryItem(BuildContext context, Map<String, dynamic> item) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          item['name'],
          style: TextStyle(
            fontSize: 12,
            color: Color(0xFF717880),
          ),
        ),
        Text(
          '${item['quantity']} × \$${item['price'].toStringAsFixed(2)}',
          style: TextStyle(
            fontSize: 12,
            color: Color(0xFF717880),
          ),
        ),
      ],
    );
  }

  Widget _buildPaymentMethod(BuildContext context, ColorScheme colorScheme) {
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
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            'طريقة الدفع',
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.bold,
              color: Color(0xFF161C23),
            ),
          ),
          const SizedBox(height: 16),

          // Cash on delivery
          _buildPaymentOption(context, 'الدفع عند الاستلام', Icons.payment,
              'ادفع المبلغ نقداً عند التسليم', Color(0xFF1C6090)),
          const SizedBox(height: 16),

          // Bank transfer
          _buildPaymentOption(context, 'التحويل البنكي', Icons.account_balance,
              'ادفع عن طريق التحويل البنكي', Color(0xFF717880)),
        ],
      ),
    );
  }

  Widget _buildPaymentOption(
      BuildContext context, String title, IconData icon, String subtitle, Color color) {
    final colorScheme = Theme.of(context).colorScheme;
    return InkWell(
      onTap: () {},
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
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: color.withOpacity(0.1),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Icon(icon, color: color, size: 20),
            ),
            const SizedBox(width: 16),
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
            Icon(Icons.check_circle, size: 16, color: Color(0xFF1C6090)),
          ],
        ),
      ),
    );
  }

  Widget _buildAddressSelection(BuildContext context, ColorScheme colorScheme) {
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
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            'عنوان التوصيل',
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.bold,
              color: Color(0xFF161C23),
            ),
          ),
          const SizedBox(height: 12),
          // Simulated address selection
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: Color(0xFFE8F2FF),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Row(
              children: [
                Icon(Icons.location_on, size: 20, color: Color(0xFF1C6090)),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'الرياض - شارع الملك فهد',
                    style: TextStyle(
                      fontSize: 13,
                      color: Color(0xFF161C23),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}