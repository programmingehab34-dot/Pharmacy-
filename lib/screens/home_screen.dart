import 'package:flutter/material.dart';

import 'cart_screen.dart';
import 'menu_screen.dart';
import 'order_tracking_screen.dart';
import 'pharmacist_call_screen.dart';
import 'product_showcase_screen.dart';
import 'profile_screen.dart';
import 'specialists_screen.dart';

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final ColorScheme colorScheme = Theme.of(context).colorScheme;

    return Scaffold(
      extendBody: true,
      body: Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              colorScheme.background,
              colorScheme.surface,
            ],
          ),
        ),
        child: SafeArea(
          child: SingleChildScrollView(
            padding: EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // شعار وبحث
                _buildHeader(context, colorScheme),
                const SizedBox(height: 24),

                // عنوان الأقسام
                _buildSectionTitle(context, 'التصنيفات'),
                const SizedBox(height: 12),

                // شبكة التصنيفات
                _buildCategoriesGrid(context),
                const SizedBox(height: 24),

                // عنوان الخدمات
                _buildSectionTitle(context, 'خدماتنا'),
                const SizedBox(height: 12),

                //services
                _buildServicesSection(context),
                const SizedBox(height: 24),

                // إجراءات سريعة
                _buildQuickActions(context),
                const SizedBox(height: 40),
              ],
            ),
          ),
        ),
      ),

      // Floating cart button
      floatingActionButton: FloatingActionButton(
        onPressed: () {
          Navigator.of(context).push(
            MaterialPageRoute(builder: (_) => const CartScreen()),
          );
        },
        backgroundColor: const Color(0xFF1C6090),
        child: const Icon(Icons.shopping_cart, color: Colors.white),
        elevation: 4,
      ),
    );
  }

  Widget _buildHeader(BuildContext context, ColorScheme colorScheme) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Color(0xFFE8F2FF),
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.05),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(12),
            ),
            child: const Icon(
              Icons.medical_services,
              color: Color(0xFF1C6090),
              size: 28,
            ),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: TextField(
              decoration: InputDecoration(
                hintText: 'ابحث عن دواء أو منتج',
                hintStyle: TextStyle(color: Color(0xFF717880)),
                filled: true,
                fillColor: Colors.white,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: BorderSide.none,
                ),
                prefixIcon: const Icon(Icons.search, color: Color(0xFF717880)),
                contentPadding: const EdgeInsets.symmetric(vertical: 12),
              ),
            ),
          ),
          IconButton(
            tooltip: 'كل الشاشات',
            icon: const Icon(Icons.apps, color: Color(0xFF1C6090)),
            onPressed: () {
              Navigator.of(context).push(
                MaterialPageRoute(builder: (_) => const MenuScreen()),
              );
            },
          ),
        ],
      ),
    );
  }

  Widget _buildSectionTitle(BuildContext context, String title) {
    return Text(
      title,
      style: TextStyle(
        fontSize: 18,
        fontWeight: FontWeight.bold,
        color: Color(0xFF161C23),
      ),
    );
  }

  Widget _buildCategoriesGrid(BuildContext context) {
    return GridView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 3,
        crossAxisSpacing: 8,
        mainAxisSpacing: 8,
        childAspectRatio: 1,
      ),
      itemCount: 6,
      itemBuilder: (context, index) => _buildCategoryCard(
        context,
        icon: _getCategoryIcon(index),
        label: _getCategoryLabel(index),
        color: _getCategoryColor(index),
      ),
    );
  }

  IconData _getCategoryIcon(int index) {
    switch (index) {
      case 0:
        return Icons.local_pharmacy;
      case 1:
        return Icons.health_and_safety;
      case 2:
        return Icons.schedule;
      case 3:
        return Icons.chat;
      case 4:
        return Icons.local_hospital;
      case 5:
        return Icons.medication;
      default:
        return Icons.medical_services;
    }
  }

  String _getCategoryLabel(int index) {
    switch (index) {
      case 0:
        return 'الصيدليات';
      case 1:
        return 'الأمان الصحي';
      case 2:
        return 'المواعيد';
      case 3:
        return 'الدردشة';
      case 4:
        return 'المستشفيات';
      case 5:
        return 'الأدوية';
      default:
        return 'الصيدليات';
    }
  }

  Color _getCategoryColor(int index) {
    switch (index) {
      case 0:
        return Color(0xFF1C6090);
      case 1:
        return Color(0xFF004A75);
      case 2:
        return Color(0xFFE8F2FF);
      case 3:
        return Color(0xFFFF7A59);
      case 4:
        return Color(0xFF1C6090);
      case 5:
        return Color(0xFFA7391E);
      default:
        return Color(0xFF1C6090);
    }
  }

  Widget _buildCategoryCard(
      BuildContext context, {
        required IconData icon,
        required String label,
        required Color color,
      }) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.05),
            blurRadius: 6,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: color.withOpacity(0.1),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(icon, color: color, size: 24),
          ),
          const SizedBox(height: 6),
          Text(
            label,
            style: TextStyle(
              fontSize: 10,
              fontWeight: FontWeight.w600,
              color: color,
            ),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ],
      ),
    );
  }

  Widget _buildServicesSection(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: List.generate(4, (index) => _buildServiceItem(context, index)),
    );
  }

  Widget _buildServiceItem(BuildContext context, int index) {
    return InkWell(
      borderRadius: BorderRadius.circular(16),
      onTap: () {
        switch (index) {
          case 0:
            Navigator.of(context).push(MaterialPageRoute(
                builder: (_) => const ProductShowcaseScreen()));
            break;
          case 1:
            Navigator.of(context).push(
                MaterialPageRoute(builder: (_) => const SpecialistsScreen()));
            break;
          case 2:
            Navigator.of(context).push(MaterialPageRoute(
                builder: (_) => const PharmacistCallScreen()));
            break;
          case 3:
            Navigator.of(context).push(MaterialPageRoute(
                builder: (_) => const OrderTrackingScreen()));
            break;
        }
      },
      child: Container(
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
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: Color(0xFF1C6090).withOpacity(0.1),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(
              _getServiceIcon(index),
              color: Color(0xFF1C6090),
              size: 24,
            ),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  _getServiceTitle(index),
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                    color: Color(0xFF161C23),
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  _getServiceDescription(index),
                  style: TextStyle(
                    fontSize: 11,
                    color: Color(0xFF717880),
                  ),
                ),
              ],
            ),
          ),
          Icon(
            Icons.arrow_forward_ios,
            size: 12,
            color: Color(0xFFC1C7D0),
          ),
        ],
      ),
      ),
    );
  }

  IconData _getServiceIcon(int index) {
    switch (index) {
      case 0:
        return Icons.local_pharmacy;
      case 1:
        return Icons.calendar_today;
      case 2:
        return Icons.chat;
      case 3:
        return Icons.local_shipping;
      default:
        return Icons.medical_services;
    }
  }

  String _getServiceTitle(int index) {
    switch (index) {
      case 0:
        return 'طلب دواء';
      case 1:
        return 'المواعيد الطبية';
      case 2:
        return 'استشارة صيدلي';
      case 3:
        return 'تتبع الطلب';
      default:
        return 'طلب دواء';
    }
  }

  String _getServiceDescription(int index) {
    switch (index) {
      case 0:
        return 'احجز دوائك واستلمه في المنزل';
      case 1:
        return 'اختصر وقتك وحجز موعد';
      case 2:
        return 'تحدث مع صيدلي الآن';
      case 3:
        return 'متابعة حالة الطلب';
      default:
        return 'احجز دوائك';
    }
  }

  Widget _buildQuickActions(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        _buildQuickActionItem(
          context,
          icon: Icons.local_pharmacy,
          label: 'الصيدليات',
          color: const Color(0xFF1C6090),
          onTap: () => Navigator.of(context).push(
            MaterialPageRoute(builder: (_) => const MenuScreen()),
          ),
        ),
        _buildQuickActionItem(
          context,
          icon: Icons.person,
          label: 'حسابي',
          color: const Color(0xFFA7391E),
          onTap: () => Navigator.of(context).push(
            MaterialPageRoute(builder: (_) => const ProfileScreen()),
          ),
        ),
      ],
    );
  }

  Widget _buildQuickActionItem(
      BuildContext context, {
        required IconData icon,
        required String label,
        required Color color,
        required VoidCallback onTap,
      }) {
      return InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(20),
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 14),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(20),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withOpacity(0.05),
                blurRadius: 4,
                offset: const Offset(0, 2),
              ),
            ],
          ),
          child: Row(
            children: [
              Icon(icon, color: color, size: 18),
              const SizedBox(width: 6),
              Text(
                label,
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w600,
                  color: color,
                ),
              ),
            ],
          ),
        ),
      );
    }
  }
