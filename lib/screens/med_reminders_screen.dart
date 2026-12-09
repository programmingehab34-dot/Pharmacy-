import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../core/app_theme.dart';
import '../models/models.dart';
import '../state/app_state.dart';
import '../widgets/app_widgets.dart';

class MedRemindersScreen extends StatelessWidget {
  const MedRemindersScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final reminders = state.reminders;
    final takenToday = reminders.where(_takenToday).length;

    return Scaffold(
      appBar: AppBar(
        title: const Text('تذكير الأدوية'),
        actions: [
          Padding(
            padding: const EdgeInsets.only(left: 16, top: 8, bottom: 8),
            child: SoftButton(
              icon: Icons.add_rounded,
              onPressed: () => _openForm(context, state),
            ),
          ),
        ],
      ),
      body: reminders.isEmpty
          ? EmptyState(
              icon: Icons.alarm_add_outlined,
              title: 'لا توجد تذكيرات',
              subtitle:
                  'أضف تذكيراً لأدويتك اليومية وسنذكرك في الوقت المناسب.',
              actionText: 'إضافة تذكير',
              onAction: () => _openForm(context, state),
            )
          : ListView(
              padding: const EdgeInsets.fromLTRB(18, 4, 18, 26),
              children: [
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                      begin: Alignment.topRight,
                      end: Alignment.bottomLeft,
                      colors: [AppColors.primaryLight, AppColors.primaryDark],
                    ),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          const Icon(Icons.alarm_on_rounded,
                              color: Colors.white, size: 22),
                          const SizedBox(width: 8),
                          const Text('جدول اليوم',
                              style: TextStyle(
                                  color: Colors.white,
                                  fontSize: 15,
                                  fontWeight: FontWeight.w700)),
                          const Spacer(),
                          Text('$takenToday / ${reminders.length}',
                              style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 13,
                                  fontWeight: FontWeight.w700)),
                        ],
                      ),
                      const SizedBox(height: 12),
                      ClipRRect(
                        borderRadius: BorderRadius.circular(6),
                        child: LinearProgressIndicator(
                          value: reminders.isEmpty
                              ? 0
                              : takenToday / reminders.length,
                          minHeight: 7,
                          backgroundColor: Colors.white.withOpacity(0.2),
                          valueColor: const AlwaysStoppedAnimation(
                              AppColors.coral),
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        takenToday == reminders.length && reminders.isNotEmpty
                            ? 'أحسنت! لقد تناولت جميع أدويتك اليوم 🎉'
                            : 'متبقي ${reminders.length - takenToday} جرعات اليوم',
                        style: const TextStyle(
                            color: Colors.white70, fontSize: 11),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 20),
                const SectionHeader(title: 'تذكيراتي'),
                ...reminders.map(
                  (reminder) => Padding(
                    padding: const EdgeInsets.only(bottom: 11),
                    child: _ReminderCard(reminder: reminder),
                  ),
                ),
                const SizedBox(height: 4),
                OutlinedButton.icon(
                  onPressed: () => _openForm(context, state),
                  icon: const Icon(Icons.add_alarm_rounded, size: 19),
                  label: const Text('إضافة تذكير جديد'),
                ),
              ],
            ),
    );
  }

  static bool _takenToday(Reminder reminder) {
    if (reminder.lastTaken.isEmpty) return false;
    try {
      final date = DateTime.parse(reminder.lastTaken);
      final now = DateTime.now();
      return date.year == now.year &&
          date.month == now.month &&
          date.day == now.day;
    } catch (_) {
      return false;
    }
  }

  static Future<void> _openForm(BuildContext context, AppState state) async {
    final user = state.user;
    if (user == null) return;
    final reminder = await showModalBottomSheet<Reminder>(
      context: context,
      isScrollControlled: true,
      builder: (_) => _ReminderFormSheet(userId: user.id ?? 0),
    );
    if (reminder == null || !context.mounted) return;
    final ok = await state.addReminder(reminder);
    if (!context.mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(ok
            ? 'تمت إضافة التذكير بنجاح'
            : (state.lastError ?? 'تعذر حفظ التذكير، حاول مرة أخرى')),
      ),
    );
  }
}

class _ReminderCard extends StatelessWidget {
  final Reminder reminder;

  const _ReminderCard({required this.reminder});

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final taken = MedRemindersScreen._takenToday(reminder);
    return AppCard(
      color: reminder.active ? Colors.white : AppColors.bg,
      child: Row(
        children: [
          Container(
            width: 54,
            height: 54,
            decoration: BoxDecoration(
              color: taken ? AppColors.successSoft : AppColors.ice,
              borderRadius: BorderRadius.circular(14),
            ),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(
                    taken
                        ? Icons.check_rounded
                        : Icons.medication_rounded,
                    color:
                        taken ? AppColors.success : AppColors.primary,
                    size: 20),
                const SizedBox(height: 1),
                Text(reminder.time,
                    style: TextStyle(
                        fontSize: 9.5,
                        fontWeight: FontWeight.w700,
                        color: taken
                            ? AppColors.success
                            : AppColors.primary)),
              ],
            ),
          ),
          const SizedBox(width: 11),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(reminder.medicine,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                        fontSize: 13.5,
                        fontWeight: FontWeight.w700,
                        color: AppColors.ink)),
                const SizedBox(height: 2),
                Text('${reminder.dosage} • ${reminder.frequency}',
                    style: const TextStyle(
                        fontSize: 10.5, color: AppColors.gray)),
                const SizedBox(height: 7),
                if (taken)
                  const Pill(
                      text: 'تم التناول اليوم',
                      icon: Icons.check_circle_rounded,
                      color: AppColors.success,
                      background: AppColors.successSoft)
                else
                  SizedBox(
                    height: 30,
                    child: FilledButton(
                      onPressed: reminder.active
                          ? () async {
                              final ok =
                                  await state.markReminderTaken(reminder);
                              if (!context.mounted) return;
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(
                                  content: Text(ok
                                      ? 'تم تسجيل تناول ${reminder.medicine}'
                                      : (state.lastError ??
                                          'تعذر تسجيل التناول، حاول مرة أخرى')),
                                ),
                              );
                            }
                          : null,
                      style: FilledButton.styleFrom(
                        minimumSize: const Size(0, 30),
                        padding:
                            const EdgeInsets.symmetric(horizontal: 12),
                        textStyle: const TextStyle(
                            fontSize: 10.5, fontWeight: FontWeight.w600),
                      ),
                      child: const Text('تم التناول'),
                    ),
                  ),
              ],
            ),
          ),
          Column(
            children: [
              Switch(
                value: reminder.active,
                onChanged: (value) =>
                    state.toggleReminder(reminder, value),
              ),
              InkWell(
                onTap: () => _confirmDelete(context, state, reminder),
                borderRadius: BorderRadius.circular(8),
                child: const Padding(
                  padding: EdgeInsets.all(4),
                  child: Icon(Icons.delete_outline_rounded,
                      size: 17, color: AppColors.grayLight),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Future<void> _confirmDelete(
      BuildContext context, AppState state, Reminder reminder) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('حذف التذكير'),
        content: Text('هل تريد حذف تذكير ${reminder.medicine}؟'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('إلغاء'),
          ),
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text('حذف',
                style: TextStyle(color: AppColors.danger)),
          ),
        ],
      ),
    );
    if (confirmed == true) await state.deleteReminder(reminder);
  }
}

class _ReminderFormSheet extends StatefulWidget {
  final int userId;

  const _ReminderFormSheet({required this.userId});

  @override
  State<_ReminderFormSheet> createState() => _ReminderFormSheetState();
}

class _ReminderFormSheetState extends State<_ReminderFormSheet> {
  final _medicine = TextEditingController();
  final _dosage = TextEditingController();
  TimeOfDay _time = const TimeOfDay(hour: 9, minute: 0);
  String _frequency = 'يومياً';
  String? _error;

  @override
  void dispose() {
    _medicine.dispose();
    _dosage.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(
          bottom: MediaQuery.of(context).viewInsets.bottom),
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Text('إضافة تذكير جديد',
                style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w700,
                    color: AppColors.ink)),
            const SizedBox(height: 4),
            const Text('سنذكرك بتناول الدواء في الوقت المحدد.',
                style: TextStyle(fontSize: 11.5, color: AppColors.gray)),
            const SizedBox(height: 16),
            _label('اسم الدواء'),
            TextField(
              controller: _medicine,
              decoration:
                  const InputDecoration(hintText: 'مثال: بانادول 500 مجم'),
            ),
            const SizedBox(height: 12),
            _label('الجرعة / التعليمات'),
            TextField(
              controller: _dosage,
              decoration:
                  const InputDecoration(hintText: 'قرص بعد الأكل'),
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: InkWell(
                    onTap: _pickTime,
                    borderRadius: BorderRadius.circular(14),
                    child: Container(
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(color: AppColors.line),
                      ),
                      child: Row(
                        children: [
                          const Icon(Icons.access_time_rounded,
                              size: 19, color: AppColors.primary),
                          const SizedBox(width: 8),
                          Text(_time.format(context),
                              style: const TextStyle(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w600)),
                        ],
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: DropdownButtonFormField<String>(
                    value: _frequency,
                    items: const [
                      DropdownMenuItem(value: 'يومياً', child: Text('يومياً')),
                      DropdownMenuItem(
                          value: 'مرتين يومياً', child: Text('مرتين يومياً')),
                      DropdownMenuItem(
                          value: 'أسبوعياً', child: Text('أسبوعياً')),
                      DropdownMenuItem(
                          value: 'عند الحاجة', child: Text('عند الحاجة')),
                    ],
                    onChanged: (value) =>
                        setState(() => _frequency = value ?? 'يومياً'),
                  ),
                ),
              ],
            ),
            if (_error != null) ...[
              const SizedBox(height: 8),
              Text(_error!,
                  style: const TextStyle(
                      fontSize: 11.5, color: AppColors.danger)),
            ],
            const SizedBox(height: 16),
            PrimaryButton(
                label: 'حفظ التذكير',
                icon: Icons.alarm_add_rounded,
                onPressed: _submit),
          ],
        ),
      ),
    );
  }

  Widget _label(String text) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 5),
      child: Text(text,
          style: const TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: AppColors.ink)),
    );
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

  void _submit() {
    if (_medicine.text.trim().isEmpty || _dosage.text.trim().isEmpty) {
      setState(() => _error = 'يرجى إدخال اسم الدواء والجرعة');
      return;
    }
    Navigator.of(context).pop(Reminder(
      userId: widget.userId,
      medicine: _medicine.text.trim(),
      dosage: _dosage.text.trim(),
      time: _time.format(context),
      frequency: _frequency,
      active: true,
    ));
  }
}
