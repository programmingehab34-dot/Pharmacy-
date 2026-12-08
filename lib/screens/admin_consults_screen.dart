import 'package:flutter/material.dart';

import '../core/app_theme.dart';
import '../widgets/app_widgets.dart';
import 'pharmacist_chat_screen.dart';

class AdminConsultsScreen extends StatefulWidget {
  const AdminConsultsScreen({super.key});

  @override
  State<AdminConsultsScreen> createState() => _AdminConsultsScreenState();
}

class _AdminConsultsScreenState extends State<AdminConsultsScreen> {
  String _filter = 'all';

  final _consults = <_Consult>[
    _Consult('أحمد محمد', 'ارتفاع الحرارة منذ يومين', 'منذ 10 دقائق', 'pending'),
    _Consult('فاطمة علي', 'سعال مزمن وجفاف في الحلق', 'منذ 25 دقيقة', 'pending'),
    _Consult('محمد سالم', 'صداع نصفي متكرر', 'منذ ساعة', 'answered'),
    _Consult('ريم عبدالله', 'استفسار عن جرعة فيتامين د للأطفال', 'منذ ساعتين', 'answered'),
    _Consult('خالد ناصر', 'تفاعل بين دواء الضغط والمسكن', 'أمس', 'closed'),
  ];

  @override
  Widget build(BuildContext context) {
    final filtered = _filter == 'all'
        ? _consults
        : _consults.where((consult) => consult.status == _filter).toList();
    final pending =
        _consults.where((consult) => consult.status == 'pending').length;

    return Scaffold(
      appBar: AppBar(title: const Text('الاستشارات')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(18, 4, 18, 26),
        children: [
          AppCard(
            color: AppColors.primaryDark,
            border: const BorderSide(color: AppColors.primaryDark),
            child: Row(
              children: [
                Container(
                  width: 46,
                  height: 46,
                  decoration: BoxDecoration(
                    color: Colors.white.withOpacity(0.15),
                    borderRadius: BorderRadius.circular(13),
                  ),
                  child: const Icon(Icons.support_agent_rounded,
                      color: Colors.white, size: 24),
                ),
                const SizedBox(width: 11),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text('استشارات بانتظار الرد',
                          style: TextStyle(
                              color: Colors.white,
                              fontSize: 14,
                              fontWeight: FontWeight.w700)),
                      const SizedBox(height: 2),
                      Text(
                        '$pending استشارة جديدة من المرضى',
                        style: const TextStyle(
                            color: Colors.white70, fontSize: 10.5),
                      ),
                    ],
                  ),
                ),
                Pill(
                  text: '$pending',
                  color: AppColors.primaryDark,
                  background: Colors.white,
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          SizedBox(
            height: 42,
            child: ListView(
              scrollDirection: Axis.horizontal,
              children: [
                _chip('all', 'الكل'),
                _chip('pending', 'بانتظار الرد'),
                _chip('answered', 'تم الرد'),
                _chip('closed', 'مغلقة'),
              ],
            ),
          ),
          const SizedBox(height: 14),
          if (filtered.isEmpty)
            const EmptyState(
              icon: Icons.forum_outlined,
              title: 'لا توجد استشارات',
              subtitle: 'لا توجد استشارات في هذه الحالة حالياً.',
            )
          else
            ...filtered.map(
              (consult) => Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: _ConsultCard(
                  consult: consult,
                  onOpen: () async {
                    await Navigator.of(context).push(
                      MaterialPageRoute(
                        builder: (_) =>
                            const PharmacistChatScreen(),
                      ),
                    );
                    if (!mounted) return;
                    setState(() => consult.status = 'answered');
                  },
                  onClose: () => setState(() => consult.status = 'closed'),
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _chip(String value, String label) {
    final selected = _filter == value;
    return Padding(
      padding: const EdgeInsets.only(left: 7),
      child: ChoiceChip(
        label: Text(label),
        selected: selected,
        onSelected: (_) => setState(() => _filter = value),
        showCheckmark: false,
        labelStyle: TextStyle(
          fontSize: 11.5,
          fontWeight: FontWeight.w600,
          color: selected ? Colors.white : AppColors.ink,
        ),
        selectedColor: AppColors.primary,
      ),
    );
  }
}

class _Consult {
  final String patient;
  final String issue;
  final String time;
  String status;

  _Consult(this.patient, this.issue, this.time, this.status);
}

class _ConsultCard extends StatelessWidget {
  final _Consult consult;
  final VoidCallback onOpen;
  final VoidCallback onClose;

  const _ConsultCard({
    required this.consult,
    required this.onOpen,
    required this.onClose,
  });

  @override
  Widget build(BuildContext context) {
    final (label, color, soft) = switch (consult.status) {
      'pending' => ('بانتظار الرد', AppColors.coral, AppColors.coralSoft),
      'answered' => ('تم الرد', AppColors.success, AppColors.successSoft),
      _ => ('مغلقة', AppColors.gray, AppColors.bg),
    };

    return AppCard(
      child: Column(
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              AppAvatar(name: consult.patient, size: 44),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(consult.patient,
                              style: const TextStyle(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w700,
                                  color: AppColors.ink)),
                        ),
                        Pill(
                            text: label, color: color, background: soft),
                      ],
                    ),
                    const SizedBox(height: 2),
                    Text(consult.time,
                        style: const TextStyle(
                            fontSize: 9.5, color: AppColors.grayLight)),
                    const SizedBox(height: 6),
                    Text(consult.issue,
                        style: const TextStyle(
                            fontSize: 11.5,
                            height: 1.55,
                            color: AppColors.gray)),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: consult.status == 'closed' ? null : onClose,
                  icon: const Icon(Icons.close_rounded, size: 16),
                  label: const Text('إغلاق'),
                  style: OutlinedButton.styleFrom(
                    minimumSize: const Size.fromHeight(36),
                    textStyle: const TextStyle(fontSize: 11),
                  ),
                ),
              ),
              const SizedBox(width: 9),
              Expanded(
                flex: 2,
                child: FilledButton.icon(
                  onPressed: consult.status == 'closed' ? null : onOpen,
                  icon: const Icon(Icons.chat_bubble_outline_rounded,
                      size: 16),
                  label: const Text('فتح المحادثة'),
                  style: FilledButton.styleFrom(
                    minimumSize: const Size.fromHeight(36),
                    textStyle: const TextStyle(fontSize: 11),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
