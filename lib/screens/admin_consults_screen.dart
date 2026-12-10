import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../core/app_theme.dart';
import '../state/app_state.dart';
import '../widgets/app_widgets.dart';
import 'pharmacist_chat_screen.dart';

class AdminConsultsScreen extends StatefulWidget {
  const AdminConsultsScreen({super.key});

  @override
  State<AdminConsultsScreen> createState() => _AdminConsultsScreenState();
}

class _AdminConsultsScreenState extends State<AdminConsultsScreen> {
  List<_Consult> _consults = [];
  bool _loading = true;
  String? _error;
  String _filter = 'all';

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final state = context.read<AppState>();
    final rows = await state.getConsultations();
    if (!mounted) return;
    setState(() {
      _consults = rows.map(_Consult.fromRow).toList();
      _loading = false;
      _error = rows.isEmpty ? state.lastError : null;
    });
  }

  Future<void> _setStatus(_Consult consult, String status) async {
    final ok = await context.read<AppState>().updateConsultationStatus(
          consult.id,
          status,
        );
    if (!mounted) return;
    if (!ok) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
            content: Text(
                context.read<AppState>().lastError ??
                'تعذر تحديث الاستشارة')),
      );
      return;
    }
    await _load();
  }

  @override
  Widget build(BuildContext context) {
    final filtered = _filter == 'all'
        ? _consults
        : _consults.where((consult) {
            if (_filter == 'pending') return consult.status == 'pending';
            if (_filter == 'answered') return consult.status == 'accepted';
            return consult.status == 'completed' ||
                consult.status == 'cancelled';
          }).toList();
    final pending =
        _consults.where((consult) => consult.status == 'pending').length;

    return Scaffold(
      appBar: AppBar(title: const Text('الاستشارات')),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : RefreshIndicator(
              onRefresh: _load,
              child: ListView(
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
                                    color: Colors.white70,
                                    fontSize: 10.5),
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
                        _chip('answered', 'قيد المتابعة'),
                        _chip('closed', 'مغلقة'),
                      ],
                    ),
                  ),
                  const SizedBox(height: 14),
                  if (_error != null)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 12),
                      child: AppCard(
                        color: AppColors.dangerSoft,
                        border: const BorderSide(color: AppColors.dangerSoft),
                        child: Row(
                          children: [
                            const Icon(Icons.error_outline_rounded,
                                size: 18, color: AppColors.danger),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(_error!,
                                  style: const TextStyle(
                                      fontSize: 11.5,
                                      color: AppColors.danger)),
                            ),
                            TextButton(
                              onPressed: _load,
                              child: const Text('تحديث'),
                            ),
                          ],
                        ),
                      ),
                    ),
                  if (filtered.isEmpty)
                    const EmptyState(
                      icon: Icons.forum_outlined,
                      title: 'لا توجد استشارات',
                      subtitle:
                          'ستظهر هنا طلبات الاستشارة التي يرسلها المرضى من التطبيق.',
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
                                builder: (_) => PharmacistChatScreen(
                                  consultationId: consult.id,
                                  asPharmacist: true,
                                  doctorName: consult.patient,
                                ),
                              ),
                            );
                            if (!mounted) return;
                            if (consult.status == 'pending') {
                              await _setStatus(consult, 'accepted');
                            } else {
                              await _load();
                            }
                          },
                          onClose: consult.status == 'completed' ||
                                  consult.status == 'cancelled'
                              ? null
                              : () => _setStatus(consult, 'completed'),
                        ),
                      ),
                    ),
                ],
              ),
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
  final int id;
  final String patient;
  final String issue;
  final String time;
  final String status;

  const _Consult({
    required this.id,
    required this.patient,
    required this.issue,
    required this.time,
    required this.status,
  });

  factory _Consult.fromRow(Map<String, dynamic> row) {
    final profile = row['profile'];
    final name = profile is Map ? (profile['name'] ?? '').toString() : '';
    final topic = (row['topic'] ?? '').toString();
    final notes = (row['notes'] ?? '').toString();
    final issue = notes.trim().isEmpty
        ? (topic.trim().isEmpty ? 'استشارة جديدة' : topic)
        : notes;
    final createdAt =
        DateTime.tryParse((row['created_at'] ?? '').toString());
    return _Consult(
      id: _asInt(row['id']),
      patient: name.trim().isEmpty ? 'مريض' : name,
      issue: issue,
      time: _relativeTime(createdAt),
      status: (row['status'] ?? 'pending').toString(),
    );
  }

  static int _asInt(dynamic value) {
    if (value is int) return value;
    if (value is num) return value.toInt();
    return int.tryParse(value?.toString() ?? '') ?? 0;
  }

  static String _relativeTime(DateTime? date) {
    if (date == null) return '';
    final diff = DateTime.now().difference(date);
    if (diff.inMinutes < 1) return 'الآن';
    if (diff.inMinutes < 60) return 'منذ ${diff.inMinutes} دقيقة';
    if (diff.inHours < 24) return 'منذ ${diff.inHours} ساعة';
    if (diff.inDays == 1) return 'أمس';
    if (diff.inDays < 7) return 'منذ ${diff.inDays} أيام';
    return '${date.year}/${date.month.toString().padLeft(2, '0')}/${date.day.toString().padLeft(2, '0')}';
  }
}

class _ConsultCard extends StatelessWidget {
  final _Consult consult;
  final VoidCallback onOpen;
  final VoidCallback? onClose;

  const _ConsultCard({
    required this.consult,
    required this.onOpen,
    required this.onClose,
  });

  @override
  Widget build(BuildContext context) {
    final (label, color, soft) = switch (consult.status) {
      'pending' => ('بانتظار الرد', AppColors.coralText, AppColors.coralSoft),
      'accepted' =>
        ('قيد المتابعة', AppColors.successText, AppColors.successSoft),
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
                        maxLines: 3,
                        overflow: TextOverflow.ellipsis,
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
                  onPressed: onClose,
                  icon: const Icon(Icons.check_rounded, size: 16),
                  label: const Text('إنهاء'),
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
                  onPressed: onOpen,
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
