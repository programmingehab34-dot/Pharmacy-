import 'package:flutter/material.dart';

import '../core/app_theme.dart';
import '../widgets/app_widgets.dart';
import 'pharmacist_chat_screen.dart';

class HelpSupportScreen extends StatefulWidget {
  const HelpSupportScreen({super.key});

  @override
  State<HelpSupportScreen> createState() => _HelpSupportScreenState();
}

class _HelpSupportScreenState extends State<HelpSupportScreen> {
  final _name = TextEditingController();
  final _email = TextEditingController();
  final _message = TextEditingController();
  bool _sending = false;

  static const _faqs = <(String, String)>[
    (
      'كيف يمكنني إعادة ضبط كلمة المرور؟',
      'استخدم خيار "نسيت كلمة المرور" في صفحة الدخول، وأدخل بريدك الإلكتروني أو رقم جوالك لتعيين كلمة مرور جديدة.'
    ),
    (
      'كيف ألغي الطلب؟',
      'يمكنك إلغاء الطلب خلال 30 دقيقة من إنشائه من قسم "طلباتي" بشرط ألا يكون قد خرج للتوصيل.'
    ),
    (
      'ما هي طرق الدفع المتاحة؟',
      'نقبل الدفع النقدي عند الاستلام، وبطاقات مدى/فيزا/ماستركارد، والمحفظة الإلكترونية.'
    ),
    (
      'ما مدة التوصيل؟',
      'داخل صنعاء من 30 إلى 45 دقيقة. للمحافظات الأخرى من 1 إلى 3 أيام عمل.'
    ),
    (
      'هل يمكنني إرجاع دواء؟',
      'يمكن إرجاع الأدوية المغلقة وغير المستخدمة خلال 7 أيام مع الفاتورة، عدا الأدوية التي تتطلب حفظاً خاصاً.'
    ),
  ];

  @override
  void dispose() {
    _name.dispose();
    _email.dispose();
    _message.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('المساعدة والدعم')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(18, 4, 18, 26),
        children: [
          Container(
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(22),
              gradient: const LinearGradient(
                begin: Alignment.topRight,
                end: Alignment.bottomLeft,
                colors: [AppColors.primaryLight, AppColors.primaryDark],
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('كيف نقدر نساعدك؟',
                    style: TextStyle(
                        color: Colors.white,
                        fontSize: 18,
                        fontWeight: FontWeight.w700)),
                const SizedBox(height: 4),
                const Text('فريق العلا فارما متاح لخدمتك كل يوم من 8 صباحاً حتى 11 مساءً.',
                    style: TextStyle(
                        color: Colors.white70,
                        fontSize: 11.5,
                        height: 1.6)),
                const SizedBox(height: 14),
                Row(
                  children: [
                    Expanded(
                      child: FilledButton.icon(
                        onPressed: () => Navigator.of(context).push(
                          MaterialPageRoute(
                              builder: (_) =>
                                  const PharmacistChatScreen()),
                        ),
                        icon: const Icon(
                            Icons.chat_bubble_outline_rounded,
                            size: 17),
                        label: const Text('محادثة فورية'),
                        style: FilledButton.styleFrom(
                          backgroundColor: Colors.white,
                          foregroundColor: AppColors.primaryDark,
                          minimumSize: const Size.fromHeight(42),
                          textStyle: const TextStyle(
                              fontSize: 12, fontWeight: FontWeight.w700),
                        ),
                      ),
                    ),
                    const SizedBox(width: 9),
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: () => _toast(
                            'سيتم الاتصال بك على الرقم 920001234'),
                        icon: const Icon(Icons.call_rounded, size: 17),
                        label: const Text('اتصال'),
                        style: OutlinedButton.styleFrom(
                          foregroundColor: Colors.white,
                          side: BorderSide(
                              color: Colors.white.withOpacity(0.4)),
                          minimumSize: const Size.fromHeight(42),
                          textStyle: const TextStyle(
                              fontSize: 12, fontWeight: FontWeight.w600),
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),
          const SectionHeader(title: 'تواصل سريع'),
          Row(
            children: [
              Expanded(
                child: _ContactTile(
                  icon: Icons.call_outlined,
                  title: 'اتصال هاتفي',
                  subtitle: '920001234',
                  color: AppColors.primary,
                  onTap: () => _toast('جاري الاتصال بالدعم...'),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _ContactTile(
                  icon: Icons.chat_outlined,
                  title: 'واتساب',
                  subtitle: '0554829103',
                  color: AppColors.success,
                  onTap: () => _toast('جاري فتح واتساب...'),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _ContactTile(
                  icon: Icons.mail_outline_rounded,
                  title: 'بريد',
                  subtitle: 'care@alola.com',
                  color: AppColors.coral,
                  onTap: () => _toast('care@alola.com'),
                ),
              ),
            ],
          ),
          const SizedBox(height: 22),
          const SectionHeader(title: 'الأسئلة الشائعة'),
          AppCard(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 2),
            child: Column(
              children: [
                for (var i = 0; i < _faqs.length; i++) ...[
                  if (i > 0) const Divider(),
                  _FAQItem(
                    question: _faqs[i].$1,
                    answer: _faqs[i].$2,
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(height: 22),
          const SectionHeader(title: 'أرسل لنا رسالة'),
          AppCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                TextField(
                  controller: _name,
                  decoration: const InputDecoration(
                    hintText: 'اسمك الكامل',
                    prefixIcon:
                        Icon(Icons.person_outline_rounded, size: 20),
                  ),
                ),
                const SizedBox(height: 11),
                TextField(
                  controller: _email,
                  keyboardType: TextInputType.emailAddress,
                  decoration: const InputDecoration(
                    hintText: 'البريد الإلكتروني أو رقم الجوال',
                    prefixIcon: Icon(Icons.mail_outline_rounded, size: 20),
                  ),
                ),
                const SizedBox(height: 11),
                TextField(
                  controller: _message,
                  maxLines: 4,
                  decoration: const InputDecoration(
                    hintText: 'اكتب استفسارك أو مشكلتك بالتفصيل...',
                  ),
                ),
                const SizedBox(height: 14),
                PrimaryButton(
                  label: 'إرسال الرسالة',
                  icon: Icons.send_rounded,
                  loading: _sending,
                  onPressed: _send,
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),
          AppCard(
            color: AppColors.ice,
            border: const BorderSide(color: AppColors.iceDeep),
            child: const Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(Icons.location_on_outlined,
                    size: 19, color: AppColors.primary),
                SizedBox(width: 8),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('فرعنا الرئيسي',
                          style: TextStyle(
                              fontSize: 12.5,
                              fontWeight: FontWeight.w700,
                              color: AppColors.primaryDark)),
                      SizedBox(height: 3),
                      Text(
                        'صنعاء - شارع حدة - أمام مستشفى السعودي الألماني\nالسبت إلى الخميس: 8:00 ص - 11:00 م',
                        style: TextStyle(
                            fontSize: 11,
                            height: 1.65,
                            color: AppColors.primary),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  void _toast(String message) {
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(message)));
  }

  Future<void> _send() async {
    if (_name.text.trim().isEmpty || _message.text.trim().isEmpty) {
      _toast('يرجى إدخال اسمك ورسالتك');
      return;
    }
    setState(() => _sending = true);
    await Future.delayed(const Duration(milliseconds: 600));
    if (!mounted) return;
    setState(() => _sending = false);
    _name.clear();
    _email.clear();
    _message.clear();
    _toast('تم إرسال رسالتك، وسنرد عليك خلال 24 ساعة');
  }
}

class _ContactTile extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final Color color;
  final VoidCallback onTap;

  const _ContactTile({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.color,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return AppCard(
      onTap: onTap,
      padding: const EdgeInsets.symmetric(vertical: 13, horizontal: 8),
      child: Column(
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: color.withOpacity(0.12),
              borderRadius: BorderRadius.circular(11),
            ),
            child: Icon(icon, color: color, size: 20),
          ),
          const SizedBox(height: 7),
          Text(title,
              style: const TextStyle(
                  fontSize: 11.5, fontWeight: FontWeight.w600)),
          const SizedBox(height: 1),
          Text(subtitle,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                  fontSize: 8.5, color: AppColors.grayLight)),
        ],
      ),
    );
  }
}

class _FAQItem extends StatelessWidget {
  final String question;
  final String answer;

  const _FAQItem({required this.question, required this.answer});

  @override
  Widget build(BuildContext context) {
    return Theme(
      data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
      child: ExpansionTile(
        tilePadding: EdgeInsets.zero,
        childrenPadding:
            const EdgeInsets.only(bottom: 10, left: 6, right: 6),
        iconColor: AppColors.primary,
        collapsedIconColor: AppColors.grayLight,
        title: Text(question,
            style: const TextStyle(
                fontSize: 12.5,
                fontWeight: FontWeight.w600,
                color: AppColors.ink)),
        children: [
          Text(answer,
              style: const TextStyle(
                  fontSize: 11.5,
                  height: 1.7,
                  color: AppColors.gray)),
        ],
      ),
    );
  }
}
