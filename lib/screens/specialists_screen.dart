import 'package:flutter/material.dart';

import '../core/app_theme.dart';
import '../widgets/app_widgets.dart';
import 'consult_setup_screen.dart';
import 'pharmacist_call_screen.dart';
import 'pharmacist_chat_screen.dart';

class SpecialistsScreen extends StatelessWidget {
  const SpecialistsScreen({super.key});

  static const _specialists = <_Specialist>[
    _Specialist(
      name: 'د. سارة الحميري',
      specialty: 'صيدلانية سريرية',
      experience: '8 سنوات خبرة',
      rating: 4.9,
      available: true,
      color: AppColors.primary,
    ),
    _Specialist(
      name: 'د. مها الشريف',
      specialty: 'أمراض باطنة',
      experience: '15 سنة خبرة',
      rating: 4.8,
      available: true,
      color: AppColors.coral,
    ),
    _Specialist(
      name: 'د. نايف الحربي',
      specialty: 'قلب وأوعية دموية',
      experience: '12 سنة خبرة',
      rating: 4.9,
      available: false,
      color: AppColors.success,
    ),
    _Specialist(
      name: 'د. أسماء الناصر',
      specialty: 'نساء وتوليد',
      experience: '10 سنوات خبرة',
      rating: 4.7,
      available: true,
      color: AppColors.warning,
    ),
    _Specialist(
      name: 'د. خالد المقطري',
      specialty: 'طب الأطفال',
      experience: '9 سنوات خبرة',
      rating: 4.8,
      available: true,
      color: AppColors.primaryLight,
    ),
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('استشارة الصيدلاني'),
        actions: [
          IconButton(
            onPressed: () => Navigator.of(context).push(
              MaterialPageRoute(
                  builder: (_) => const PharmacistCallScreen()),
            ),
            icon: const Icon(Icons.call_outlined),
          ),
          const SizedBox(width: 6),
        ],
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
                          Text('متاح الآن • رد خلال دقائق',
                              style: TextStyle(
                                  color: Colors.white70, fontSize: 11)),
                        ],
                      ),
                    ),
                    Container(
                      width: 9,
                      height: 9,
                      decoration: const BoxDecoration(
                        color: Color(0xFF57E6A8),
                        shape: BoxShape.circle,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                const Text(
                  'اسأل عن الجرعات، التفاعلات الدوائية، أو أي عرض صحي بسيط وسيساعدك صيدلاني مختص.',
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
                              builder: (_) =>
                                  const PharmacistChatScreen()),
                        ),
                        icon: const Icon(Icons.chat_bubble_outline_rounded,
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
                        onPressed: () => Navigator.of(context).push(
                          MaterialPageRoute(
                              builder: (_) =>
                                  const PharmacistCallScreen()),
                        ),
                        icon: const Icon(Icons.call_rounded, size: 17),
                        label: const Text('اتصال صوتي'),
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
          const SectionHeader(title: 'فريق العناية'),
          ..._specialists.map(
            (specialist) => Padding(
              padding: const EdgeInsets.only(bottom: 11),
              child: _SpecialistCard(specialist: specialist),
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
              builder: (_) => const PharmacistChatScreen()),
        ),
      ),
    );
  }
}

class _Specialist {
  final String name;
  final String specialty;
  final String experience;
  final double rating;
  final bool available;
  final Color color;

  const _Specialist({
    required this.name,
    required this.specialty,
    required this.experience,
    required this.rating,
    required this.available,
    required this.color,
  });
}

class _SpecialistCard extends StatelessWidget {
  final _Specialist specialist;

  const _SpecialistCard({required this.specialist});

  @override
  Widget build(BuildContext context) {
    return AppCard(
      child: Column(
        children: [
          Row(
            children: [
              Container(
                width: 52,
                height: 52,
                decoration: BoxDecoration(
                  color: specialist.color.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(15),
                ),
                alignment: Alignment.center,
                child: Text(
                  specialist.name.replaceFirst('د. ', '').substring(0, 1),
                  style: TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.w700,
                      color: specialist.color),
                ),
              ),
              const SizedBox(width: 11),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(specialist.name,
                        style: const TextStyle(
                            fontSize: 13.5,
                            fontWeight: FontWeight.w700,
                            color: AppColors.ink)),
                    const SizedBox(height: 2),
                    Text('${specialist.specialty} • ${specialist.experience}',
                        style: const TextStyle(
                            fontSize: 10.5, color: AppColors.gray)),
                    const SizedBox(height: 4),
                    Row(
                      children: [
                        const Icon(Icons.star_rounded,
                            size: 13, color: Color(0xFFF5A623)),
                        const SizedBox(width: 2),
                        Text('${specialist.rating}',
                            style: const TextStyle(
                                fontSize: 10.5,
                                fontWeight: FontWeight.w600)),
                        const SizedBox(width: 8),
                        Pill(
                          text: specialist.available ? 'متاح الآن' : 'غير متاح',
                          color: specialist.available
                              ? AppColors.success
                              : AppColors.gray,
                          background: specialist.available
                              ? AppColors.successSoft
                              : AppColors.bg,
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 11),
          Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: () => Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (_) => PharmacistChatScreen(
                        doctorName: specialist.name,
                      ),
                    ),
                  ),
                  icon: const Icon(Icons.chat_bubble_outline_rounded,
                      size: 16),
                  label: const Text('محادثة'),
                  style: OutlinedButton.styleFrom(
                    minimumSize: const Size.fromHeight(38),
                    textStyle: const TextStyle(
                        fontSize: 11.5, fontWeight: FontWeight.w600),
                  ),
                ),
              ),
              const SizedBox(width: 9),
              Expanded(
                child: FilledButton(
                  onPressed: specialist.available
                      ? () => Navigator.of(context).push(
                            MaterialPageRoute(
                              builder: (_) => ConsultSetupScreen(
                                doctorName: specialist.name,
                              ),
                            ),
                          )
                      : null,
                  style: FilledButton.styleFrom(
                    minimumSize: const Size.fromHeight(38),
                    textStyle: const TextStyle(
                        fontSize: 11.5, fontWeight: FontWeight.w600),
                  ),
                  child: const Text('حجز موعد'),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
