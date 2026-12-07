import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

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
          crossAxis: CrossAxisAlignment.stretch,
          children: [
            // إذا كانت العربة فارغة
            Expanded(
              child: Center(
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
              ),
            ),
            
            // إذا كان فيها منتجات
            /*if (cartItems.isNotEmpty)
              Expanded(
                child: ListView.builder(
                  itemCount: cartItems.length,
                  itemBuilder: (context, index) {
                    final item = cartItems[index];
                    return _CartItemCard(
                      name: item['name'],
                      quantity: item['quantity'],
                      price: item['price'],
                    );
                  },
                ),
              ),*/
            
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
                    '\$${(37.50).toStringAsFixed(2)}',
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