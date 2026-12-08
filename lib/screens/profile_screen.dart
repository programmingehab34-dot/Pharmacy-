import 'package:flutter/material.dart';

class ProfileScreen extends StatelessWidget {
  const ProfileScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final ColorScheme colorScheme = Theme.of(context).colorScheme;

    // User data (sample)
    final String userName = 'أحمد محمد';
    final String userPhone = '+966 50 123 4567';
    final String userEmail = 'ahmed@alola.sa';

    return Scaffold(
      appBar: AppBar(
        title: Text('حسابي',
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
            // ملف المستخدم
            _buildProfileHeader(colorScheme, userName, userPhone, userEmail),
            const SizedBox(height: 24),

  // الأقسام
            _buildSectionTitle(context, 'إعدادات الحساب'),
            _buildSettingTile(
              context,
              icon: Icons.person_outline,
              title: 'بيانات الملف الشخصي',
              onTap: () {
                // TODO: Navigate to profile edit
              },
            ),
            _buildSettingTile(
              context,
              icon: Icons.security_outlined,
              title: 'الأمان وكلمة المرور',
              onTap: () {
                // TODO: Navigate to security settings
              },
            ),
            _buildSettingTile(
              context,
              icon: Icons.notifications_outlined,
              title: 'إشعارات',
              onTap: () {
                // TODO: Navigate to notifications
              },
            ),
            _buildSettingTile(
              context,
              icon: Icons.help_outline,
              title: 'المساعدة والدعم',
              onTap: () {
                // TODO: Navigate to help
              },
            ),
            const SizedBox(height: 32),

  // تسجيل الخروج
            ElevatedButton.icon(
              onPressed: () {
                // TODO: Handle logout
              },
              icon: const Icon(Icons.logout),
              label: const Text('تسجيل الخروج'),
              style: ElevatedButton.styleFrom(
                backgroundColor: Color(0xFFBA1A1A),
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

  Widget _buildProfileHeader(
      ColorScheme colorScheme, String name, String phone, String email) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Color(0xFFE8F2FF),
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
        children: [
          // صورة الملف (باستخدامcircle avatar)
          CircleAvatar(
            radius: 50,
            backgroundColor: Color(0xFFE8F2FF),
            child: Icon(
              Icons.person,
              size: 50,
              color: Color(0xFF1C6090),
            ),
          ),
          const SizedBox(height: 12),
          Text(
            name,
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.bold,
              color: colorScheme.onBackground,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            email,
            style: TextStyle(
              fontSize: 14,
              color: Color(0xFF717880),
            ),
          ),
          const SizedBox(height: 2),
          Text(
            phone,
            style: TextStyle(
              fontSize: 12,
              color: Color(0xFF717880),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSectionTitle(BuildContext context, String title) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Text(
        title,
        style: TextStyle(
          fontSize: 16,
          fontWeight: FontWeight.w600,
          color: Color(0xFF161C23),
        ),
      ),
    );
  }

  Widget _buildSettingTile(
    BuildContext context, {
    required IconData icon,
    required String title,
    required VoidCallback onTap,
  }) {
    final colorScheme = Theme.of(context).colorScheme;
    return ListTile(
      leading: Container(
        padding: const EdgeInsets.all(8),
        decoration: BoxDecoration(
          color: Color(0xFFE8F2FF),
          borderRadius: BorderRadius.circular(8),
        ),
        child: Icon(icon, color: Color(0xFF1C6090), size: 20),
      ),
      title: Text(
        title,
        style: TextStyle(
          color: colorScheme.onBackground,
        ),
      ),
      trailing: const Icon(Icons.arrow_forward_ios, size: 16),
      onTap: onTap,
    );
  }
}