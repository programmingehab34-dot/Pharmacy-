import 'package:flutter/material.dart';

class SpecialistsScreen extends StatelessWidget {
  const SpecialistsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final ColorScheme colorScheme = Theme.of(context).colorScheme;

    // Sample specialists data
    final List<Map<String, dynamic>> specialists = [
      {
        'name': 'د. مها الشريف',
        'specialty': 'أمراض باطنة',
        'image': 'assets/images/specialist1.jpg',
        'experience': '15 سنة',
        'rating': 4.8,
        'available': true,
      },
      {
        'name': 'د. نايف الحربي',
        'specialty': 'قلب أطفال',
        'image': 'assets/images/specialist2.jpg',
        'experience': '12 سنة',
        'rating': 4.9,
        'available': true,
      },
      {
        'name': 'د. أسماء الناصر',
        'specialty': 'نساء وتوليد',
        'image': 'assets/images/specialist3.jpg',
        'experience': '10 سنوات',
        'rating': 4.7,
        'available': false,
      },
    ];

    return Scaffold(
      appBar: AppBar(
        title: Text('التخصصات الطبية',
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
              'أفضل الأطباء',
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.bold,
                color: colorScheme.onBackground,
              ),
            ),
            const SizedBox(height: 24),

            // Specialists grid
            GridView.builder(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 2,
                crossAxisSpacing: 12,
                mainAxisSpacing: 12,
                childAspectRatio: 0.85,
              ),
              itemCount: specialists.length,
              itemBuilder: (context, index) => _buildSpecialistCard(
                context,
                specialists[index]['name'] as String,
                specialists[index]['specialty'] as String,
                specialists[index]['experience'] as String,
                specialists[index]['rating'] as double,
                specialists[index]['available'] as bool,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSpecialistCard(
      BuildContext context,
      String name,
      String specialty,
      String experience,
      double rating,
      bool available) {
    final colorScheme = Theme.of(context).colorScheme;
    Color statusColor = available ? Color(0xFF1C6090) : Color(0xFFBA1A1A);
    String statusText = available ? 'متاح' : 'غير متاح';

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
          // Image placeholder
          Container(
            height: 80,
            decoration: BoxDecoration(
              color: Color(0xFFE8F2FF),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(
              Icons.person,
              size: 36,
              color: Color(0xFF1C6090),
            ),
          ),
          const SizedBox(height: 12),

          // Name and rating
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                name,
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                  color: colorScheme.onBackground,
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
              Row(
                children: [
                  Icon(
                    Icons.star,
                    size: 14,
                    color: Color(0xFFFF7A59),
                  ),
                  const SizedBox(width: 2),
                  Text(
                    rating.toStringAsFixed(1),
                    style: TextStyle(
                      fontSize: 12,
                      color: Color(0xFF161C23),
                    ),
                  ),
            ],),
            ],),
          const SizedBox(height: 4),

          // Specialty and experience
          Row(
            children: [
              Container(
                padding: const EdgeInsets.symmetric(vertical: 4, horizontal: 8),
                decoration: BoxDecoration(
                  color: Color(0xFFE8F2FF),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  specialty,
                  style: TextStyle(
                    fontSize: 10,
                    fontWeight: FontWeight.w500,
                    color: Color(0xFF1C6090),
                  ),
                ),
              ),
              const Spacer(),
              Text(
                experience,
                style: TextStyle(
                  fontSize: 11,
                  color: Color(0xFF717880),
                ),
              ),
            ],
          ),

          // Availability badge
          Container(
            margin: const EdgeInsets.only(top: 8),
            padding: const EdgeInsets.symmetric(vertical: 6, horizontal: 12),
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
    );
  }
}