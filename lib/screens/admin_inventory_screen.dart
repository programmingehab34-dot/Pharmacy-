import 'package:flutter/material.dart';

class AdminInventoryScreen extends StatelessWidget {
  const AdminInventoryScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final ColorScheme colorScheme = Theme.of(context).colorScheme;

    // Sample medicines data
    final List<Map<String, dynamic>> medicines = [
      {
        'name': 'أسيتامينوفن 500 مجم',
        'quantity': 120,
        'minQuantity': 30,
        'status': 'good',
      },
      {
        'name': 'إيبوبروفين 400 مجم',
        'quantity': 15,
        'minQuantity': 20,
        'status': 'low',
      },
      {
        'name': 'أموكسيسيلين 250 مجم',
        'quantity': 85,
        'minQuantity': 25,
        'status': 'good',
      },
    ];

    return Scaffold(
      appBar: AppBar(
        title: Text('المخزون',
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
            // إحصائيات سريعة
            Row(
              children: [
                _buildStatBox(context, 'إجمالي الأصناف', '45', Color(0xFF1C6090)),
                const SizedBox(width: 12),
                _buildStatBox(context, 'مخزون منخفض', '8', Color(0xFFBA1A1A)),
              ],
            ),
            const SizedBox(height: 24),

  // قائمة الأدوية
            Text(
              'قائمة الأدوية',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
                color: colorScheme.onBackground,
              ),
            ),
            const SizedBox(height: 12),

            ...medicines.map((medicine) {
              final bool isLow = medicine['status'] == 'low';
              final Color color =
                  isLow ? const Color(0xFFBA1A1A) : const Color(0xFF1C6090);
              return _buildMedicineCard(
                context,
                medicine['name'] as String,
                '${medicine['quantity']}',
                '${medicine['minQuantity']}',
                medicine['status'] as String,
                color,
              );
            }),

            const SizedBox(height: 32),

            // زر إعادة ordering
            ElevatedButton(
              onPressed: () {
                // TODO: Handle reorder
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: Color(0xFF1C6090),
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(vertical: 16),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              child: const Text('طلب جديد',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                  )),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildStatBox(BuildContext context, String label, String value, Color color) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: color.withOpacity(0.1),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        children: [
          Text(
            value,
            style: TextStyle(
              fontSize: 24,
              fontWeight: FontWeight.bold,
              color: color,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            label,
            style: TextStyle(
              fontSize: 12,
              color: Color(0xFF717880),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMedicineCard(BuildContext context, String name, String quantity, String minQuantity, String status, Color color) {
    bool isLow = status == 'low';
    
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
          // أيقونة الدواء
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: color.withOpacity(0.1),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(
              Icons.medication,
              color: color,
              size: 24,
            ),
          ),
          const SizedBox(width: 16),

          // معلومات الدواء
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  name,
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.bold,
                    color: Color(0xFF161C23),
                  ),
                ),
                const SizedBox(height: 4),
                Row(
                  children: [
                    Text(
                      'الكمية: ',
                      style: TextStyle(fontSize: 12, color: Color(0xFF717880)),
                    ),
                    Text(
                      '$quantity',
                      style: TextStyle(
                        fontSize: 12,
                        color: isLow ? Color(0xFFBA1A1A) : Color(0xFF1C6090),
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
                if (isLow)
                  Padding(
                    padding: const EdgeInsets.only(top: 4),
                    child: Text(
                      'تنبيه: مخزون منخفض',
                      style: TextStyle(
                        fontSize: 10,
                        color: Color(0xFFBA1A1A),
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
              ],
            ),
          ),

          // زر actions
          IconButton(
            onPressed: () {},
            icon: Icon(Icons.edit, size: 20, color: Color(0xFF1C6090)),
            tooltip: 'Edit',
          ),
        ],
      ),
    );
  }
}