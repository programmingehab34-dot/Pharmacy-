import 'package:flutter/material.dart';

class ProductShowcaseScreen extends StatelessWidget {
  const ProductShowcaseScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final ColorScheme colorScheme = Theme.of(context).colorScheme;

    // Sample products
    final List<Map<String, dynamic>> products = [
      {
        'name': 'أسيتامينوفن 500 مجم',
        'brand': 'شركة أدوية الخليج',
        'price': 15.50,
        'image': 'assets/images/product1.jpg',
        'rating': 4.5,
      },
      {
        'name': 'إيبوبروفين 400 مجم',
        'brand': 'مصنعات الدوائية العالمية',
        'price': 22.00,
        'image': 'assets/images/product2.jpg',
        'rating': 4.8,
      },
      {
        'name': 'أموكسيسيلين 250 مجم',
        'brand': 'شركة الدوائية السعودية',
        'price': 32.00,
        'rating': 4.7,
      },
    ];

    return Scaffold(
      appBar: AppBar(
        title: Text('منتجاتنا',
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
              'أبرز المنتجات',
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.bold,
                color: colorScheme.onBackground,
              ),
            ),
            const SizedBox(height: 24),

            // Products grid
            GridView.builder(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 2,
                crossAxisSpacing: 12,
                mainAxisSpacing: 12,
                childAspectRatio: 0.65,
              ),
              itemCount: products.length,
              itemBuilder: (context, index) => _buildProductCard(
                context,
                products[index]['name'] as String,
                products[index]['brand'] as String,
                products[index]['price'] as double,
                products[index]['rating'] as double,
                products[index]['image'] as String,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildProductCard(BuildContext context, String name, String brand,
      double price, double rating, String image) {
    final colorScheme = Theme.of(context).colorScheme;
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
          // Product image placeholder
          Container(
            height: 120,
            decoration: BoxDecoration(
              color: Color(0xFFE8F2FF),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(
              Icons.medical_services,
              size: 40,
              color: Color(0xFF1C6090),
            ),
          ),
          const SizedBox(height: 12),

          // Product name
          Text(
            name,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.bold,
              color: colorScheme.onBackground,
            ),
          ),
          const SizedBox(height: 4),

          // Brand
          Text(
            brand,
            style: TextStyle(
              fontSize: 10,
              color: Color(0xFF717880),
            ),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
          const SizedBox(height: 8),

          // Price and rating
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                '\$${price.toStringAsFixed(2)}',
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.bold,
                  color: Color(0xFF1C6090),
                ),
              ),
              Row(
                children: [
                  Icon(
                    Icons.star,
                    size: 12,
                    color: Color(0xFFFF7A59),
                  ),
                  const SizedBox(width: 2),
                  Text(
                    rating.toStringAsFixed(1),
                    style: TextStyle(
                      fontSize: 11,
                      color: Color(0xFF161C23),
                    ),
                  ),
                ],
              ),
            ],
          ),

          const SizedBox(height: 12),

          // Add to cart button
          ElevatedButton(
            onPressed: () {},
            style: ElevatedButton.styleFrom(
              backgroundColor: Color(0xFF1C6090),
              foregroundColor: Colors.white,
              padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 12),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(20),
              ),
            ),
            child: Text('إضافة للسلة',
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