import 'package:flutter/material.dart';

class CartScreen extends StatelessWidget {
  const CartScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final ColorScheme colorScheme = Theme.of(context).colorScheme;

    // Sample cart items
    final List<Map<String, dynamic>> cartItems = [
      {
        'name': 'أسيتامينوفن 500 مجم',
        'quantity': 2,
        'price': 15.50,
      },
      {
        'name': 'إيبوبروفين 400 مجم',
        'quantity': 1,
        'price': 22.00,
      },
    ];

    final double total = cartItems.fold(
      0.0,
      (sum, item) =>
          sum +
          (item['price'] as num).toDouble() * (item['quantity'] as int),
    );

    return Scaffold(
      appBar: AppBar(
        title: Text('عربة التسوق',
            style: TextStyle(color: colorScheme.onBackground)),
        backgroundColor: Colors.transparent,
        elevation: 0,
        iconTheme: IconThemeData(color: colorScheme.onBackground),
      ),
      body: Padding(
        padding: EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // إذا كانت العربة فارغة أو تحتوي منتجات
            Expanded(
              child: cartItems.isEmpty
                  ? Center(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(
                            Icons.shopping_cart_outlined,
                            size: 80,
                            color: Color(0xFFC1C7D0),
                          ),
                          const SizedBox(height: 16),
                          Text(
                            'العربة فارغة',
                            style: TextStyle(
                              fontSize: 18,
                              color: Color(0xFF717880),
                            ),
                          ),
                          const SizedBox(height: 8),
                          Text(
                            'ابدأ بإضافة منتجات',
                            style: TextStyle(
                              fontSize: 14,
                              color: Color(0xFF717880),
                            ),
                          ),
                        ],
                      ),
                    )
                  : ListView.builder(
                      itemCount: cartItems.length,
                      itemBuilder: (context, index) {
                        final item = cartItems[index];
                        final double price =
                            (item['price'] as num).toDouble();
                        final int quantity = item['quantity'] as int;
                        return Container(
                          margin: const EdgeInsets.only(bottom: 12),
                          padding: const EdgeInsets.all(16),
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(16),
                            boxShadow: [
                              BoxShadow(
                                color: Colors.black.withOpacity(0.04),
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
                                  color: const Color(0xFF1C6090)
                                      .withOpacity(0.1),
                                  borderRadius: BorderRadius.circular(10),
                                ),
                                child: const Icon(
                                  Icons.medication,
                                  color: Color(0xFF1C6090),
                                ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Text(
                                  item['name'] as String,
                                  style: const TextStyle(
                                    fontSize: 14,
                                    fontWeight: FontWeight.bold,
                                    color: Color(0xFF161C23),
                                  ),
                                ),
                              ),
                              Text(
                                '$quantity × \$${price.toStringAsFixed(2)}',
                                style: const TextStyle(
                                  fontSize: 13,
                                  color: Color(0xFF1C6090),
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ],
                          ),
                        );
                      },
                    ),
            ),
            
            // مجموع السعر
            Container(
              padding: EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(16),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withOpacity(0.05),
                    blurRadius: 4,
                    offset: const Offset(0, 2),
                  ),
                ],
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'المجموع',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                      color: colorScheme.onBackground,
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
            ),
            const SizedBox(height: 24),

            // زر الخروج
            ElevatedButton(
              onPressed: () {
                // TODO: Handle checkout
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: Color(0xFF1C6090),
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(vertical: 16),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              child: const Text(' الخروج',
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
}

// Widget for cart item (commented out for now)
// Widget _CartItemCard({
//   required String name,
//   required int quantity,
//   required double price,
// }) {
//   return Card(
//     margin: EdgeInsets.only(bottom: 12),
//     child: Padding(
//     padding: EdgeInsets.all(12),
//     child: Row(
//       mainAxisAlignment: MainAxisAlignment.spaceBetween,
//       children: [
//         Text(name),
//         Text('${quantity} × \$${price.toStringAsFixed(2)}'),
//       ],
//     ),
//   ),
//   );
// }