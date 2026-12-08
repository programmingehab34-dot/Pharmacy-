import 'package:flutter/material.dart';

class HelpSupportScreen extends StatelessWidget {
  const HelpSupportScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final ColorScheme colorScheme = Theme.of(context).colorScheme;

    return Scaffold(
      appBar: AppBar(
        title: Text('المساعدة والدعم',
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
              'مركز المساعدة',
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.bold,
                color: colorScheme.onBackground,
              ),
            ),
            const SizedBox(height: 24),

            // Quick contacts
            _buildQuickContact(context, colorScheme),
            const SizedBox(height: 32),

            // FAQ categories
            _buildFAQSection(context, colorScheme),
            const SizedBox(height: 32),

            // Contact form
            _buildContactForm(context, colorScheme),
          ],
        ),
      ),
    );
  }

  Widget _buildQuickContact(BuildContext context, ColorScheme colorScheme) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Color(0xFFE8F2FF),
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.05),
            blurRadius: 6,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _buildQuickContactItem(context, Icons.phone, 'اتصال مباشر',
              'اتصال بالطوارئ: 920001234', Color(0xFF1C6090)),
          const Divider(height: 32),
          _buildQuickContactItem(context, Icons.chat, 'чат حي',
              'رسالة فورية مع الدعم', Color(0xFFFF7A59)),
        ],
      ),
    );
  }

  Widget _buildQuickContactItem(
      BuildContext context, IconData icon, String title, String subtitle, Color color) {
    final colorScheme = Theme.of(context).colorScheme;
    return InkWell(
      onTap: () {},
      borderRadius: BorderRadius.circular(12),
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
          Icon(Icons.arrow_forward_ios, size: 14, color: Color(0xFFC1C7D0)),
        ],
      ),
    );
  }

  Widget _buildFAQSection(BuildContext context, ColorScheme colorScheme) {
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
            'أسئلة شائعة',
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.bold,
              color: Color(0xFF161C23),
            ),
          ),
          const SizedBox(height: 16),
          
          // FAQ items
          _FAQItem(
            question: 'كيف يمكنني إعادة ضبط كلمة المرور؟',
            answer: 'يمكنك استخدام خيار "نسيت كلمة المرور" في صفحة الدخول.',
          ),
          _FAQItem(
            question: 'كيف أقوم بإلغاء الطلب؟',
            answer: 'يمكنك إلغاء الطلب خلال 30 دقيقة من إنشائه من قسم "طلباتي".',
          ),
          _FAQItem(
            question: 'ما هي طرق الدفع المتاحة؟',
            answer: 'نقبل الدفع النقدي عند التسليم والتحويل البنكي.',
          ),
        ],
      ),
    );
  }

  Widget _buildContactForm(BuildContext context, ColorScheme colorScheme) {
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
            'تواصل معنا',
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.bold,
              color: Color(0xFF161C23),
            ),
          ),
          const SizedBox(height: 16),
          
          // Name field
          _buildFormField(context, label: 'اسمك', hint: 'اسمك الكامل', icon: Icons.person),
          const SizedBox(height: 12),
          
          // Email field
          _buildFormField(context, label: 'البريد الإلكتروني', hint: 'example@email.com', icon: Icons.email),
          const SizedBox(height: 12),
          
          // Subject field
          _buildFormField(context, label: 'الموضوع', hint: 'نوع المشكلة', icon: Icons.subject),
          const SizedBox(height: 12),
          
          // Message field
          _buildFormField(context, label: 'الوصف', hint: 'تفصيل المشكلة', icon: Icons.description, maxLines: 4),
          const SizedBox(height: 24),
          
          // Send button
          ElevatedButton(
            onPressed: () {
              // TODO: Send message
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: Color(0xFF1C6090),
              foregroundColor: Colors.white,
              padding: const EdgeInsets.symmetric(vertical: 16),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
            child: const Text('إرسال الرسالة',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                )),
          ),
        ],
      ),
    );
  }

  Widget _buildFormField(BuildContext context, {
    required String label,
    required String hint,
    required IconData icon,
    int maxLines = 1,
  }) {
    return TextField(
      maxLines: maxLines,
      decoration: InputDecoration(
        labelText: label,
        labelStyle: TextStyle(color: Color(0xFF717880)),
        hintText: hint,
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

// FAQ helper widget
class _FAQItem extends StatelessWidget {
  final String question;
  final String answer;
  const _FAQItem({required this.question, required this.answer});

  @override
  Widget build(BuildContext context) {
    return ExpansionTile(
      title: Text(
        question,
        style: TextStyle(
          fontSize: 14,
          fontWeight: FontWeight.bold,
          color: Color(0xFF161C23),
        ),
      ),
      children: [
        Padding(
          padding: const EdgeInsets.only(left: 16, top: 8),
          child: Text(
            answer,
            style: TextStyle(
              fontSize: 12,
              color: Color(0xFF717880),
            ),
          ),
        ),
      ],
    );
  }
}