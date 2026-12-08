import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

class EditProfileScreen extends StatelessWidget {
  const EditProfileScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final ColorScheme colorScheme = Theme.of(context).colorScheme;

    // Sample user data
    final user = {
      'name': 'أحمد محمد',
      'email': 'ahmed@alola.sa',
      'phone': '501234567',
      'address': 'الرياض، شارع الملك فهد',
    };

    return Scaffold(
      appBar: AppBar(
        title: Text('تعديل الملف',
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
            // Profile picture
            _buildProfilePicture(),
            const SizedBox(height: 32),

            // Name field
            _buildTextFieldWithLabel(context, 'الاسم الكامل', user['name'],
                Icons.person, colorScheme),
            const SizedBox(height: 16),

            // Email field
            _buildTextFieldWithLabel(context, 'البريد الإلكتروني', user['email'],
                Icons.email, colorScheme),
            const SizedBox(height: 16),

            // Phone field
            _buildTextFieldWithLabel(context, 'رقم الهاتف', user['phone'],
                Icons.phone, colorScheme),
            const SizedBox(height: 16),

            // Address field
            _buildTextFieldWithLabel(context, 'العنوان', user['address'],
                Icons.location_on, colorScheme),
            const SizedBox(height: 32),

            // Save button
            ElevatedButton(
              onPressed: () {
                // TODO: Save changes
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: Color(0xFF1C6090),
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(vertical: 16),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              child: const Text('حفظ التغييرات',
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

  Widget _buildProfilePicture() {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Color(0xFFE8F2FF),
        borderRadius: BorderRadius.circular(50),
      ),
      child: CircleAvatar(
        radius: 50,
        backgroundColor: Color(0xFFE8F2FF),
        child: Icon(
          Icons.person,
          size: 50,
          color: Color(0xFF1C6090),
        ),
      ),
    );
  }

  Widget _buildTextFieldWithLabel(
      BuildContext context, String label, String initialValue, IconData icon,
      ColorScheme colorScheme) {
    return TextField(
      decoration: InputDecoration(
        labelText: label,
        labelStyle: TextStyle(color: Color(0xFF717880)),
        hintText: 'أدخل ${label.lowerCase}',
        hintStyle: TextStyle(color: Color(0xFF717880)),
        prefixIcon: Icon(icon, color: Color(0xFF1C6090)),
        filled: true,
        fillColor: Colors.white,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide.none,
        ),
        contentPadding: const EdgeInsets.symmetric(vertical: 14, horizontal: 16),
      ),
    );
  }
}