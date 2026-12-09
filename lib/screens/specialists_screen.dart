import 'package:flutter/material.dart';

import '../core/app_theme.dart';
import '../widgets/app_widgets.dart';
import 'consult_setup_screen.dart';

class SpecialistsScreen extends StatelessWidget {
  const SpecialistsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('استشارة الصيدلاني'),
      ),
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
                Row(
                  children: [
                    Container(
                      width: 50,
                      height: 50,
                      decoration: BoxDecoration(
                        color: Colors.white.withOpacity(0.15),
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: const Icon(Icons.support_agent_rounded,
                          color: Colors.white, size: 26),
                    ),
                    const SizedBox(width: 11),
                    const Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('استشارة صيدلانية مجانية',
                              style: TextStyle(
                                  color: Colors.white,
                                  fontSize: 16,
                                  fontWeight: FontWeight.w700)),
                          SizedBox(height: 3),
                          Text('يرد عليك صيدلاني مختص خلال ساعات العمل',
                              style: TextStyle(
                                  color: Colors.white70, fontSize: 11)),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                const Text(
                  'اسأل عن الجرعات، التفاعلات الدوائية، طريقة استخدام الدواء، أو أي عرض صحي بسيط.',
                  style: TextStyle(
                      color: Colors.white70, fontSize: 11.5, height: 1.6),
                ),
                const SizedBox(height: 14),
                Row(
                  children: [
                    Expanded(
                      child: FilledButton.icon(
                        onPressed: () => Navigator.of(context).push(
                          MaterialPageRoute(
                              builder: (_) => const ConsultSetupScreen()),
                        ),
                        icon: const Icon(Icons.chat_bubble_outline_rounded,
                            size: 17),
                        label: const Text('بدء محادثة'),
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
                        onPressed: () => Navigator.of(context).push(
                          MaterialPageRoute(
                              builder: (_) =>
                                  const ConsultSetupScreen(initialType: 'call')),
                        ),
                        icon: const Icon(Icons.call_rounded, size: 17),
                        label: const Text('طلب اتصال'),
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
          const SectionHeader(title: 'استشارات سريعة'),
          SizedBox(
            height: 38,
            child: ListView(
              scrollDirection: Axis.horizontal,
              children: [
                _quick(context, 'جرعة الدواء', Icons.medication_rounded),
                _quick(context, 'تفاعل دوائي', Icons.science_outlined),
                _quick(context, 'أعراض بسيطة', Icons.healing_rounded),
                _quick(context, 'حساسية', Icons.warning_amber_rounded),
              ],
            ),
          ),
          const SizedBox(height: 20),
          const SectionHeader(title: 'كيف تعمل الاستشارة؟'),
          const _StepCard(
            number: '1',
            title: 'اكتب حالتك',
            body: 'أرسل وصفاً بسيطاً للأعراض أو اسم الدواء وسؤالك عنه.',
          ),
          const SizedBox(height: 9),
          const _StepCard(
            number: '2',
            title: 'يرد الصيدلاني',
            body: 'يصل طلبك إلى فريق الصيدلية ويتم الرد عليه من داخل التطبيق.',
          ),
          const SizedBox(height: 9),
          const _StepCard(
            number: '3',
            title: 'تابع المحادثة',
            body: 'ستجد الرد في قسم الاستشارات، ويمكنك متابعة الرسائل في أي وقت.',
          ),
          const SizedBox(height: 18),
          AppCard(
            color: AppColors.warningSoft,
            border: const BorderSide(color: AppColors.warningSoft),
            child: const Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(Icons.info_outline_rounded,
                    size: 19, color: AppColors.warning),
                SizedBox(width: 9),
                Expanded(
                  child: Text(
                    'الاستشارة الصيدلانية لا تغني عن زيارة الطبيب. في الحالات الطارئة توجه إلى أقرب مستشفى.',
                    style: TextStyle(
                        fontSize: 11,
                        height: 1.6,
                        color: AppColors.ink),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _quick(BuildContext context, String label, IconData icon) {
    return Padding(
      padding: const EdgeInsets.only(left: 8),
      child: ActionChip(
        avatar: Icon(icon, size: 15, color: AppColors.primary),
        label: Text(label),
        onPressed: () => Navigator.of(context).push(
          MaterialPageRoute(
              builder: (_) => const ConsultSetupScreen()),
        ),
      ),
    );
  }
}

class _StepCard extends StatelessWidget {
  final String number;
  final String title;
  final String body;

  const _StepCard({
    required this.number,
    required this.title,
    required this.body,
  });

  @override
  Widget build(BuildContext context) {
    return AppCard(
      padding: const EdgeInsets.all(13),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 34,
            height: 34,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: AppColors.ice,
              borderRadius: BorderRadius.circular(11),
            ),
            child: Text(number,
                style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                    color: AppColors.primary)),
          ),
          const SizedBox(width: 11),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title,
                    style: const TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w700,
                        color: AppColors.ink)),
                const SizedBox(height: 3),
                Text(body,
                    style: const TextStyle(
                        fontSize: 11,
                        height: 1.55,
                        color: AppColors.gray)),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
