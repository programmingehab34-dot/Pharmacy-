import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

class AddressScreen extends StatelessWidget {
  const AddressScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final ColorScheme colorScheme = Theme.of(context).colorScheme;

    // Sample addresses
    final List<Map<String, dynamic>> addresses = [
      {
        'id': 'HOME',
        'label': 'عنوان المنزل',
        'street': 'شارع الملك فهد، المبنى 12',
        'city': 'الرياض',
        'phone': '555012345',
        'isDefault': true,
      },
      {
        'id': 'WORK',
        'label': 'عنوان العمل',
        'street': 'شارع العليا، الطابق 3',
        'city': 'الرياض',
        'phone': '555098765',
        'isDefault': false,
      },
    ];

    return Scaffold(
      appBar: AppBar(
        title: Text('العناوين',
            style: TextStyle(color: colorScheme.onBackground)),
        backgroundColor: Colors.transparent,
        elevation: 0,
        iconTheme: IconThemeData(color: colorScheme.onBackground),
      ),
      body: SingleChildScrollView(
        padding: EdgeInsets.all(20),
        child: Column(
          crossAxis: CrossAxisAlignment.stretch,
          children: [
            Text(
              'إدارة العناوين',
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.bold,
                color: colorScheme.onBackground,
              ),
            ),
            const SizedBox(height: 24),

            // Address list
            ...addresses.map((addr) => _buildAddressItem(context, addr)).toList(),

            const SizedBox(height: 32),

            // Add new address button
            ElevatedButton.icon(
              onPressed: () {
                // TODO: Add new address
              },
              icon: const Icon(Icons.add),
              label: const Text('عنوان جديد'),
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

  Widget _buildAddressItem(BuildContext context, Map<String, dynamic> addr) {
    bool isDefault = addr['isDefault'] as bool;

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
          // Default badge
          if (isDefault)
            Container(
              padding: const EdgeInsets.symmetric(vertical: 4, horizontal: 8),
              decoration: BoxDecoration(
                color: Color(0xFF1C6090),
                borderRadius: BorderRadius.circular(20),
              ),
              const Text(
                'الرئيسي',
                style: TextStyle(
                  fontSize: 10,
                  fontWeight: FontWeight.bold,
                  color: Colors.white,
                ),
              ),
            ),
          const Spacer(),

          // Edit button
          IconButton(
            onPressed: () {},
            icon: Icon(Icons.edit, size: 18, color: Color(0xFF1C6090)),
            tooltip: 'Edit',
          ),
        ],
      ),
    );
  }
}