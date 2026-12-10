import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../core/app_theme.dart';
import '../state/app_state.dart';
import '../widgets/app_widgets.dart';
import '../widgets/visuals.dart';
import 'consult_setup_screen.dart';

class HelpSupportScreen extends StatefulWidget {
  const HelpSupportScreen({super.key});

  @override
  State<HelpSupportScreen> createState() => _HelpSupportScreenState();
}

class _HelpSupportScreenState extends State<HelpSupportScreen> {
  final _name = TextEditingController();
  final _email = TextEditingController();
  final _subject = TextEditingController();
  final _message = TextEditingController();
  final _faqSearch = TextEditingController();
  bool _sending = false;
  String _faqQuery = '';

  static const _faqs = <(String, String)>[
    (
      'كيف يمكنني إعادة ضبط كلمة المرور؟',
      'تواصل مع الدعم من هذه الصفحة، وسنساعدك في استعادة حسابك بعد التحقق من بياناتك. وإذا كنت مسجلاً، يمكنك تغيير كلمة المرور من تعديل الملف الشخصي.'
    ),
    (
      'كيف ألغي الطلب؟',
      'يمكنك إلغاء الطلب من قسم "طلباتي" أثناء مرحلة الانتظار أو التأكيد، قبل أن يبدأ تجهيزه.'
    ),
    (
      'ما هي طرق الدفع المتاحة؟',
      'الدفع عند الاستلام فقط حالياً. الدفع الإلكتروني والبطاقات قيد التطوير وسيتوفر لاحقاً.'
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
  void initState() {
    super.initState();
    final user = context.read<AppState>().user;
    _name.text = user?.name ?? '';
    _email.text = user?.email ?? '';
  }

  @override
  void dispose() {
    _name.dispose();
    _email.dispose();
    _subject.dispose();
    _message.dispose();
    _faqSearch.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final settings = context.watch<AppState>().settings;
    final query = _faqQuery.trim();
    final filteredFaqs = query.isEmpty
        ? _faqs
        : _faqs
            .where((faq) =>
                faq.$1.contains(query) || faq.$2.contains(query))
            .toList();

    return Scaffold(
      appBar: AppBar(title: const Text('المساعدة والدعم')),
      body: RefreshIndicator(
        onRefresh: () => context.read<AppState>().refreshAll(),
        child: ListView(
          padding: const EdgeInsets.fromLTRB(18, 4, 18, 26),
          physics: const AlwaysScrollableScrollPhysics(),
          children: [
            _SupportHero(
              supportHours: settings.supportHours,
              onChat: () => Navigator.of(context).push(
                MaterialPageRoute(builder: (_) => const ConsultSetupScreen()),
              ),
              onCall: () => Navigator.of(context).push(
                MaterialPageRoute(
                  builder: (_) =>
                      const ConsultSetupScreen(initialType: 'call'),
                ),
              ),
            ),
            const SizedBox(height: 20),
            const SectionHeader(title: 'الأسئلة الشائعة'),
            const SizedBox(height: 6),
            AppCard(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 2),
              child: TextField(
                controller: _faqSearch,
                onChanged: (value) => setState(() => _faqQuery = value),
                decoration: InputDecoration(
                  hintText: 'ابحث في الأسئلة الشائعة...',
                  border: InputBorder.none,
                  prefixIcon:
                      const Icon(Icons.search_rounded, size: 20),
                  suffixIcon: _faqQuery.isEmpty
                      ? null
                      : IconButton(
                          onPressed: () {
                            _faqSearch.clear();
                            setState(() => _faqQuery = '');
                          },
                          icon: const Icon(Icons.close_rounded, size: 18),
                          tooltip: 'مسح البحث',
                        ),
                ),
              ),
            ),
            const SizedBox(height: 10),
            if (filteredFaqs.isEmpty)
              AppCard(
                padding: const EdgeInsets.fromLTRB(20, 24, 20, 18),
                child: Column(
                  children: [
                    Container(
                      width: 58,
                      height: 58,
                      decoration: const BoxDecoration(
                        color: AppColors.ice,
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(Icons.search_off_rounded,
                          color: AppColors.primary, size: 27),
                    ),
                    const SizedBox(height: 10),
                    const Text(
                      'لا توجد نتيجة مطابقة',
                      style: TextStyle(
                          fontSize: 13.5,
                          fontWeight: FontWeight.w700,
                          color: AppColors.ink),
                    ),
                    const SizedBox(height: 3),
                    const Text(
                      'جرّب كلمات أخرى أو أرسل لنا رسالة مباشرة.',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                          fontSize: 11, color: AppColors.gray),
                    ),
                    const SizedBox(height: 5),
                    TextButton(
                      onPressed: () {
                        _faqSearch.clear();
                        setState(() => _faqQuery = '');
                      },
                      child: const Text('عرض كل الأسئلة',
                          style: TextStyle(fontSize: 11.5)),
                    ),
                  ],
                ),
              )
            else
              AppCard(
                padding:
                    const EdgeInsets.symmetric(horizontal: 14, vertical: 2),
                child: Column(
                  children: [
                    for (var i = 0; i < filteredFaqs.length; i++) ...[
                      if (i > 0) const Divider(),
                      _FAQItem(
                        question: filteredFaqs[i].$1,
                        answer: filteredFaqs[i].$2,
                      ),
                    ],
                  ],
                ),
              ),
            const SizedBox(height: 22),
            const SectionHeader(title: 'أرسل لنا رسالة'),
            const SizedBox(height: 6),
            AppCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  TextField(
                    controller: _name,
                    textInputAction: TextInputAction.next,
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
                    textInputAction: TextInputAction.next,
                    decoration: const InputDecoration(
                      hintText: 'البريد الإلكتروني أو رقم الجوال',
                      prefixIcon:
                          Icon(Icons.mail_outline_rounded, size: 20),
                    ),
                  ),
                  const SizedBox(height: 11),
                  TextField(
                    controller: _subject,
                    textInputAction: TextInputAction.next,
                    decoration: const InputDecoration(
                      hintText: 'موضوع الرسالة (اختياري)',
                      prefixIcon:
                          Icon(Icons.subject_rounded, size: 20),
                    ),
                  ),
                  const SizedBox(height: 11),
                  TextField(
                    controller: _message,
                    maxLines: 4,
                    maxLength: 600,
                    decoration: const InputDecoration(
                      hintText: 'اكتب استفسارك أو مشكلتك بالتفصيل...',
                    ),
                  ),
                  const SizedBox(height: 4),
                  PrimaryButton(
                    label: 'إرسال الرسالة',
                    icon: Icons.send_rounded,
                    loading: _sending,
                    onPressed: _sending ? null : _send,
                  ),
                ],
              ),
            ),
            const SizedBox(height: 20),
            AppCard(
              color: AppColors.ice,
              border: const BorderSide(color: AppColors.iceDeep),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Icon(Icons.location_on_outlined,
                      size: 19, color: AppColors.primary),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text('فرعنا الرئيسي',
                            style: TextStyle(
                                fontSize: 12.5,
                                fontWeight: FontWeight.w700,
                                color: AppColors.primaryDark)),
                        const SizedBox(height: 3),
                        Text(
                          settings.pharmacyAddress.isNotEmpty
                              ? settings.pharmacyAddress
                              : 'صنعاء - شارع حدة - أمام مستشفى السعودي الألماني',
                          style: const TextStyle(
                              fontSize: 11,
                              height: 1.65,
                              color: AppColors.primary),
                        ),
                        if (settings.supportHours.isNotEmpty) ...[
                          const SizedBox(height: 2),
                          Text(
                            settings.supportHours,
                            style: const TextStyle(
                                fontSize: 11,
                                height: 1.65,
                                color: AppColors.primary),
                          ),
                        ],
                        if (settings.pharmacyPhone.isNotEmpty) ...[
                          const SizedBox(height: 2),
                          Text(
                            'هاتف: ${settings.pharmacyPhone}',
                            style: const TextStyle(
                                fontSize: 11,
                                height: 1.65,
                                color: AppColors.primary),
                          ),
                        ],
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _toast(String message) {
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(message)));
  }

  Future<void> _send() async {
    if (_message.text.trim().isEmpty) {
      _toast('يرجى كتابة رسالتك أولاً');
      return;
    }
    final state = context.read<AppState>();
    setState(() => _sending = true);
    final contact = _email.text.trim();
    final message = contact.isEmpty
        ? _message.text.trim()
        : 'بيانات التواصل: $contact\n\n${_message.text.trim()}';
    final defaultSubject = _name.text.trim().isEmpty
        ? 'استفسار عبر التطبيق'
        : 'رسالة من ${_name.text.trim()}';
    final ok = await state.submitSupportTicket(
      subject: _subject.text.trim().isEmpty
          ? defaultSubject
          : _subject.text.trim(),
      message: message,
    );
    if (!mounted) return;
    setState(() => _sending = false);
    if (!ok) {
      _toast(state.lastError ?? 'تعذر إرسال الرسالة، حاول مرة أخرى');
      return;
    }
    _message.clear();
    _subject.clear();
    _toast('تم إرسال رسالتك، وسنرد عليك خلال 24 ساعة');
  }
}

class _SupportHero extends StatelessWidget {
  final String supportHours;
  final VoidCallback onChat;
  final VoidCallback onCall;

  const _SupportHero({
    required this.supportHours,
    required this.onChat,
    required this.onCall,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(18),
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        gradient: AppGradients.night,
        borderRadius: BorderRadius.circular(22),
        boxShadow: AppShadows.floating,
      ),
      child: Stack(
        children: [
          Positioned(
            top: -58,
            left: -36,
            child: GlowOrb(size: 155, opacity: 0.08),
          ),
          Positioned(
            bottom: -64,
            right: -30,
            child: GlowOrb(
              size: 150,
              color: AppColors.gold,
              opacity: 0.13,
            ),
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    width: 44,
                    height: 44,
                    decoration: BoxDecoration(
                      color: Colors.white.withOpacity(0.12),
                      borderRadius: BorderRadius.circular(13),
                      border: Border.all(
                          color: Colors.white.withOpacity(0.16)),
                    ),
                    child: const Icon(Icons.support_agent_rounded,
                        color: Colors.white, size: 23),
                  ),
                  const SizedBox(width: 11),
                  const Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'كيف نقدر نساعدك؟',
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 17,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        SizedBox(height: 2),
                        Text(
                          'دعم بشري من فريق العلا فارما',
                          style: TextStyle(
                            color: AppColors.goldLight,
                            fontSize: 10.5,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 9, vertical: 5),
                    decoration: BoxDecoration(
                      color: Colors.white.withOpacity(0.11),
                      borderRadius: BorderRadius.circular(99),
                      border: Border.all(
                          color: Colors.white.withOpacity(0.14)),
                    ),
                    child: const Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(Icons.bolt_rounded,
                            size: 12, color: AppColors.goldLight),
                        SizedBox(width: 3),
                        Text(
                          'رد سريع',
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 9.5,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 11),
              Text(
                supportHours.isNotEmpty
                    ? 'فريق العلا فارما متاح لخدمتك $supportHours.'
                    : 'فريق العلا فارما متاح لخدمتك كل يوم من 8 صباحاً حتى 11 مساءً.',
                style: TextStyle(
                  color: Colors.white.withOpacity(0.72),
                  fontSize: 11.5,
                  height: 1.65,
                ),
              ),
              const SizedBox(height: 14),
              Row(
                children: [
                  Expanded(
                    child: FilledButton.icon(
                      onPressed: onChat,
                      icon: const Icon(Icons.chat_bubble_outline_rounded,
                          size: 17),
                      label: const Text('محادثة فورية'),
                      style: FilledButton.styleFrom(
                        backgroundColor: Colors.white,
                        foregroundColor: AppColors.primaryDark,
                        minimumSize: const Size.fromHeight(43),
                        textStyle: const TextStyle(
                            fontSize: 12, fontWeight: FontWeight.w700),
                      ),
                    ),
                  ),
                  const SizedBox(width: 9),
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: onCall,
                      icon: const Icon(Icons.call_rounded, size: 17),
                      label: const Text('اتصال'),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: Colors.white,
                        side: BorderSide(
                            color: Colors.white.withOpacity(0.4)),
                        minimumSize: const Size.fromHeight(43),
                        textStyle: const TextStyle(
                            fontSize: 12, fontWeight: FontWeight.w600),
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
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
