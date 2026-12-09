import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../core/app_theme.dart';
import '../state/app_state.dart';
import '../widgets/app_widgets.dart';
import 'pharmacist_chat_screen.dart';

class ConsultSetupScreen extends StatefulWidget {
  const ConsultSetupScreen({super.key, this.doctorName, this.initialType});

  final String? doctorName;
  final String? initialType;

  @override
  State<ConsultSetupScreen> createState() => _ConsultSetupScreenState();
}

class _ConsultSetupScreenState extends State<ConsultSetupScreen> {
  final _notes = TextEditingController();
  String _type = 'chat';
  String _specialty = 'استشارة عامة';
  DateTime _date = DateTime.now();
  TimeOfDay _time = const TimeOfDay(hour: 18, minute: 0);
  bool _submitting = false;

  @override
  void initState() {
    super.initState();
    if (widget.initialType == 'call') _type = 'call';
  }

  @override
  void dispose() {
    _notes.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('حجز استشارة')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(18, 4, 18, 26),
        children: [
          AppCard(
            child: Row(
              children: [
                AppAvatar(name: widget.doctorName ?? 'فريق العلا', size: 54),
                const SizedBox(width: 11),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(widget.doctorName ?? 'فريق صيدليات العلا',
                          style: const TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w700)),
                      const SizedBox(height: 2),
                      const Text('استشارة صيدلانية • رد خلال ساعات العمل',
                          style: TextStyle(
                              fontSize: 10.5, color: AppColors.gray)),
                      const SizedBox(height: 5),
                      const Pill(
                        text: 'عبر التطبيق',
                        icon: Icons.verified_outlined,
                        color: AppColors.primary,
                        background: AppColors.ice,
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),
          const SectionHeader(title: 'نوع الاستشارة'),
          Row(
            children: [
              Expanded(
                child: _TypeCard(
                  icon: Icons.chat_bubble_outline_rounded,
                  label: 'محادثة',
                  value: 'chat',
                  selected: _type == 'chat',
                  onTap: () => setState(() => _type = 'chat'),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _TypeCard(
                  icon: Icons.call_outlined,
                  label: 'طلب اتصال',
                  value: 'call',
                  selected: _type == 'call',
                  onTap: () => setState(() => _type = 'call'),
                ),
              ),
            ],
          ),
          const SizedBox(height: 18),
          const SectionHeader(title: 'التخصص'),
          DropdownButtonFormField<String>(
            value: _specialty,
            items: const [
              DropdownMenuItem(
                  value: 'استشارة عامة', child: Text('استشارة عامة')),
              DropdownMenuItem(
                  value: 'جرعات الأدوية', child: Text('جرعات الأدوية')),
              DropdownMenuItem(
                  value: 'تفاعلات دوائية', child: Text('تفاعلات دوائية')),
              DropdownMenuItem(
                  value: 'صحة الأم والطفل',
                  child: Text('صحة الأم والطفل')),
              DropdownMenuItem(
                  value: 'الأمراض المزمنة',
                  child: Text('الأمراض المزمنة')),
            ],
            onChanged: (value) =>
                setState(() => _specialty = value ?? 'استشارة عامة'),
          ),
          const SizedBox(height: 18),
          const SectionHeader(title: 'الموعد المفضل'),
          Row(
            children: [
              Expanded(
                child: _PickerTile(
                  icon: Icons.calendar_today_rounded,
                  label: 'التاريخ',
                  value:
                      '${_date.year}/${_date.month.toString().padLeft(2, '0')}/${_date.day.toString().padLeft(2, '0')}',
                  onTap: _pickDate,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _PickerTile(
                  icon: Icons.access_time_rounded,
                  label: 'الوقت',
                  value: _time.format(context),
                  onTap: _pickTime,
                ),
              ),
            ],
          ),
          const SizedBox(height: 18),
          const SectionHeader(title: 'وصف الحالة'),
          TextField(
            controller: _notes,
            maxLines: 4,
            decoration: const InputDecoration(
              hintText:
                  'اكتب الأعراض أو الأدوية التي تتناولها أو أي سؤال تريد طرحه...',
            ),
          ),
          const SizedBox(height: 20),
          AppCard(
            color: AppColors.ice,
            border: const BorderSide(color: AppColors.iceDeep),
            child: const Row(
              children: [
                Icon(Icons.info_outline_rounded,
                    color: AppColors.primary, size: 19),
                SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'الاستشارة مجانية بالكامل. في الحالات الطارئة يرجى التوجه إلى أقرب مستشفى.',
                    style: TextStyle(
                        fontSize: 11, height: 1.6, color: AppColors.primary),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 18),
          PrimaryButton(
            label: 'تأكيد الحجز',
            icon: Icons.check_circle_outline_rounded,
            loading: _submitting,
            onPressed: _submit,
          ),
        ],
      ),
    );
  }

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _date,
      firstDate: DateTime.now(),
      lastDate: DateTime.now().add(const Duration(days: 30)),
      builder: (context, child) => Directionality(
        textDirection: TextDirection.rtl,
        child: child ?? const SizedBox.shrink(),
      ),
    );
    if (picked != null) setState(() => _date = picked);
  }

  Future<void> _pickTime() async {
    final picked = await showTimePicker(
      context: context,
      initialTime: _time,
      builder: (context, child) => Directionality(
        textDirection: TextDirection.rtl,
        child: child ?? const SizedBox.shrink(),
      ),
    );
    if (picked != null) setState(() => _time = picked);
  }

  Future<void> _submit() async {
    if (_notes.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('يرجى كتابة وصف الحالة أو سؤالك')),
      );
      return;
    }

    final state = context.read<AppState>();
    final scheduled = DateTime(
      _date.year,
      _date.month,
      _date.day,
      _time.hour,
      _time.minute,
    );

    setState(() => _submitting = true);
    final id = await state.createConsultation(
      topic: _type == 'call' ? 'طلب اتصال - $_specialty' : _specialty,
      notes: _notes.text.trim(),
      scheduledAt: scheduled.toIso8601String(),
    );
    if (!mounted) return;
    setState(() => _submitting = false);

    if (id == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content:
              Text(state.lastError ?? 'تعذر حجز الاستشارة، حاول مرة أخرى'),
        ),
      );
      return;
    }

    if (_type == 'call') {
      await showDialog<void>(
        context: context,
        builder: (dialogContext) => AlertDialog(
          title: const Text('تم تسجيل طلب الاتصال'),
          content: const Text(
            'سيتواصل معك الصيدلاني في الموعد المحدد. يمكنك متابعة الاستشارة من قسم الاستشارات.',
            style: TextStyle(height: 1.6),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(),
              child: const Text('حسناً'),
            ),
          ],
        ),
      );
      if (mounted) Navigator.of(context).pop();
      return;
    }

    Navigator.of(context).pushReplacement(
      MaterialPageRoute(
        builder: (_) => PharmacistChatScreen(consultationId: id),
      ),
    );
  }
}

class _TypeCard extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;
  final bool selected;
  final VoidCallback onTap;

  const _TypeCard({
    required this.icon,
    required this.label,
    required this.value,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return AppCard(
      onTap: onTap,
      border: BorderSide(
          color: selected ? AppColors.primary : AppColors.line,
          width: selected ? 1.5 : 1),
      color: selected ? AppColors.ice.withOpacity(0.4) : Colors.white,
      child: Column(
        children: [
          Container(
            width: 42,
            height: 42,
            decoration: BoxDecoration(
              color: selected ? AppColors.primary : AppColors.ice,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(icon,
                size: 21,
                color: selected ? Colors.white : AppColors.primary),
          ),
          const SizedBox(height: 7),
          Text(label,
              style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: selected ? AppColors.primary : AppColors.ink)),
        ],
      ),
    );
  }
}

class _PickerTile extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;
  final VoidCallback onTap;

  const _PickerTile({
    required this.icon,
    required this.label,
    required this.value,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return AppCard(
      onTap: onTap,
      padding: const EdgeInsets.all(13),
      child: Row(
        children: [
          Icon(icon, size: 19, color: AppColors.primary),
          const SizedBox(width: 8),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(label,
                    style: const TextStyle(
                        fontSize: 9.5, color: AppColors.grayLight)),
                Text(value,
                    style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: AppColors.ink)),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
