import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../core/app_theme.dart';
import '../models/models.dart';
import '../state/app_state.dart';
import '../widgets/app_widgets.dart';
import '../widgets/visuals.dart';

class MedRemindersScreen extends StatelessWidget {
  const MedRemindersScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final reminders = state.reminders;
    final active = reminders.where((item) => item.active).toList();
    final takenToday = active.where(_takenToday).length;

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
      body: RefreshIndicator(
        onRefresh: () => context.read<AppState>().refreshAll(),
        child: ListView(
          padding: const EdgeInsets.fromLTRB(18, 4, 18, 26),
          physics: const AlwaysScrollableScrollPhysics(),
          children: [
            _ReminderHero(
              activeCount: active.length,
              totalCount: reminders.length,
              takenToday: takenToday,
            ),
            const SizedBox(height: 18),
            Row(
              children: [
                const Expanded(child: SectionHeader(title: 'تذكيراتي')),
                Text(
                  '${reminders.length} تذكير',
                  style: const TextStyle(
                      fontSize: 10.5, color: AppColors.grayLight),
                ),
              ],
            ),
            const SizedBox(height: 6),
            const Text(
              'سجّل تناول جرعاتك اليومية وتابع التزامك بالعلاج.',
              style: TextStyle(fontSize: 11.5, color: AppColors.gray),
            ),
            const SizedBox(height: 12),
            if (reminders.isEmpty)
              _EmptyReminderCard(
                onAdd: () => _openForm(context, state),
              )
            else
              ...reminders.map(
                (reminder) => Padding(
                  padding: const EdgeInsets.only(bottom: 11),
                  child: _ReminderCard(reminder: reminder),
                ),
              ),
            if (reminders.isNotEmpty) ...[
              const SizedBox(height: 2),
              PrimaryButton(
                label: 'إضافة تذكير جديد',
                icon: Icons.add_alarm_rounded,
                onPressed: () => _openForm(context, state),
              ),
            ],
          ],
        ),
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
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(26)),
      ),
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

class _ReminderHero extends StatelessWidget {
  final int activeCount;
  final int totalCount;
  final int takenToday;

  const _ReminderHero({
    required this.activeCount,
    required this.totalCount,
    required this.takenToday,
  });

  @override
  Widget build(BuildContext context) {
    final progress = activeCount == 0 ? 0.0 : takenToday / activeCount;
    final allDone = activeCount > 0 && takenToday >= activeCount;
    final subtitle = totalCount == 0
        ? 'أضف أول تذكير لبدء متابعة أدويتك'
        : activeCount == 0
            ? 'كل تذكيراتك متوقفة مؤقتاً'
            : allDone
                ? 'أحسنت! أتممت جميع جرعات اليوم'
                : 'متبقي ${activeCount - takenToday} جرعات اليوم';

    return Container(
      padding: const EdgeInsets.all(16),
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        gradient: AppGradients.night,
        borderRadius: BorderRadius.circular(22),
        boxShadow: AppShadows.floating,
      ),
      child: Stack(
        children: [
          Positioned(
            top: -56,
            left: -36,
            child: GlowOrb(size: 150, opacity: 0.08),
          ),
          Positioned(
            bottom: -64,
            right: -30,
            child: GlowOrb(
              size: 148,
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
                    child: const Icon(Icons.alarm_on_rounded,
                        color: Colors.white, size: 22),
                  ),
                  const SizedBox(width: 11),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'جدول اليوم',
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 16,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          subtitle,
                          style: TextStyle(
                            color: allDone
                                ? AppColors.goldLight
                                : Colors.white.withOpacity(0.70),
                            fontSize: 11.5,
                            fontWeight:
                                allDone ? FontWeight.w700 : FontWeight.w400,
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
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          allDone
                              ? Icons.check_circle_rounded
                              : Icons.medication_rounded,
                          size: 12,
                          color: AppColors.goldLight,
                        ),
                        const SizedBox(width: 4),
                        Text(
                          activeCount == 0
                              ? '0'
                              : '$takenToday / $activeCount',
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 10.5,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              ClipRRect(
                borderRadius: BorderRadius.circular(6),
                child: LinearProgressIndicator(
                  value: progress.clamp(0.0, 1.0).toDouble(),
                  minHeight: 7,
                  backgroundColor: Colors.white.withOpacity(0.18),
                  valueColor: AlwaysStoppedAnimation(
                    allDone ? AppColors.goldLight : AppColors.coral,
                  ),
                ),
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  Icon(
                    allDone
                        ? Icons.celebration_rounded
                        : Icons.schedule_rounded,
                    size: 13,
                    color: Colors.white.withOpacity(0.60),
                  ),
                  const SizedBox(width: 5),
                  Expanded(
                    child: Text(
                      activeCount == 0
                          ? 'فعّل تذكيراً أو أضف تذكيراً جديداً للبدء'
                          : allDone
                              ? 'حافظ على التزامك، نراك غداً'
                              : 'التقدم ${(progress * 100).round()}%',
                      style: TextStyle(
                        color: Colors.white.withOpacity(0.60),
                        fontSize: 10.5,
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

class _EmptyReminderCard extends StatelessWidget {
  final VoidCallback onAdd;

  const _EmptyReminderCard({required this.onAdd});

  @override
  Widget build(BuildContext context) {
    return AppCard(
      padding: const EdgeInsets.fromLTRB(20, 26, 20, 20),
      child: Column(
        children: [
          Container(
            width: 68,
            height: 68,
            decoration: const BoxDecoration(
              color: AppColors.ice,
              shape: BoxShape.circle,
            ),
            child: const Icon(Icons.alarm_add_outlined,
                color: AppColors.primary, size: 30),
          ),
          const SizedBox(height: 12),
          const Text(
            'لا توجد تذكيرات',
            textAlign: TextAlign.center,
            style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w700,
                color: AppColors.ink),
          ),
          const SizedBox(height: 4),
          const Text(
            'أضف تذكيراً لأدويتك اليومية وسنذكرك في الوقت المناسب.',
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 11.5, color: AppColors.gray),
          ),
          const SizedBox(height: 14),
          PrimaryButton(
            label: 'إضافة تذكير',
            icon: Icons.add_alarm_rounded,
            expanded: false,
            onPressed: onAdd,
          ),
        ],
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
    final active = reminder.active;

    return AppCard(
      color: active ? Colors.white : AppColors.bg,
      border: const BorderSide(color: AppColors.line),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 54,
            height: 58,
            decoration: BoxDecoration(
              color: taken && active
                  ? AppColors.successSoft
                  : active
                      ? AppColors.ice
                      : AppColors.bg,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(
                color: taken && active
                    ? AppColors.successSoft
                    : active
                        ? AppColors.iceDeep
                        : AppColors.line,
              ),
            ),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(
                  !active
                      ? Icons.alarm_off_rounded
                      : taken
                          ? Icons.check_rounded
                          : Icons.medication_rounded,
                  color: !active
                      ? AppColors.grayLight
                      : taken
                          ? AppColors.success
                          : AppColors.primary,
                  size: 20,
                ),
                const SizedBox(height: 2),
                Text(
                  reminder.time,
                  style: TextStyle(
                    fontSize: 9.5,
                    fontWeight: FontWeight.w700,
                    color: !active
                        ? AppColors.grayLight
                        : taken
                            ? AppColors.success
                            : AppColors.primary,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 11),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        reminder.medicine,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 13.5,
                          fontWeight: FontWeight.w700,
                          color: active ? AppColors.ink : AppColors.gray,
                        ),
                      ),
                    ),
                    if (!active)
                      const Pill(
                        text: 'متوقف',
                        color: AppColors.gray,
                        background: AppColors.line,
                      ),
                  ],
                ),
                const SizedBox(height: 3),
                Text('${reminder.dosage} • ${reminder.frequency}',
                    style: const TextStyle(
                        fontSize: 10.5, color: AppColors.gray)),
                const SizedBox(height: 8),
                if (!active)
                  const Pill(
                    text: 'التذكير غير مفعّل',
                    icon: Icons.alarm_off_rounded,
                    color: AppColors.gray,
                    background: AppColors.bg,
                  )
                else if (taken)
                  const Pill(
                    text: 'تم التناول اليوم',
                    icon: Icons.check_circle_rounded,
                    color: AppColors.successText,
                    background: AppColors.successSoft,
                  )
                else
                  SizedBox(
                    height: 30,
                    child: FilledButton.icon(
                      onPressed: () => _markTaken(context, state),
                      icon: const Icon(Icons.check_rounded, size: 14),
                      label: const Text('تم التناول'),
                      style: FilledButton.styleFrom(
                        minimumSize: const Size(0, 30),
                        padding:
                            const EdgeInsets.symmetric(horizontal: 12),
                        textStyle: const TextStyle(
                            fontSize: 10.5, fontWeight: FontWeight.w600),
                      ),
                    ),
                  ),
              ],
            ),
          ),
          Column(
            children: [
              Transform.scale(
                scale: 0.85,
                child: Switch(
                  value: active,
                  onChanged: (value) =>
                      state.toggleReminder(reminder, value),
                ),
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

  Future<void> _markTaken(BuildContext context, AppState state) async {
    final ok = await state.markReminderTaken(reminder);
    if (!context.mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(ok
            ? 'تم تسجيل تناول ${reminder.medicine}'
            : (state.lastError ?? 'تعذر تسجيل التناول، حاول مرة أخرى')),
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
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Center(
              child: Container(
                width: 42,
                height: 4,
                decoration: BoxDecoration(
                  color: AppColors.line,
                  borderRadius: BorderRadius.circular(99),
                ),
              ),
            ),
            const SizedBox(height: 18),
            Row(
              children: [
                Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(
                    color: AppColors.ice,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: const Icon(Icons.alarm_add_rounded,
                      color: AppColors.primary, size: 21),
                ),
                const SizedBox(width: 10),
                const Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('إضافة تذكير جديد',
                          style: TextStyle(
                              fontSize: 17,
                              fontWeight: FontWeight.w700,
                              color: AppColors.ink)),
                      Text('سنذكرك بتناول الدواء في الوقت المحدد.',
                          style: TextStyle(
                              fontSize: 10.5, color: AppColors.grayLight)),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 18),
            _label('اسم الدواء'),
            TextField(
              controller: _medicine,
              textInputAction: TextInputAction.next,
              decoration: const InputDecoration(
                hintText: 'مثال: بانادول 500 مجم',
                prefixIcon:
                    Icon(Icons.medication_outlined, size: 20),
              ),
            ),
            const SizedBox(height: 12),
            _label('الجرعة / التعليمات'),
            TextField(
              controller: _dosage,
              textInputAction: TextInputAction.done,
              decoration: const InputDecoration(
                hintText: 'قرص بعد الأكل',
                prefixIcon: Icon(Icons.restaurant_outlined, size: 20),
              ),
            ),
            const SizedBox(height: 12),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _label('وقت التذكير'),
                      InkWell(
                        onTap: _pickTime,
                        borderRadius: BorderRadius.circular(14),
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 13, vertical: 14),
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(14),
                            border: Border.all(color: AppColors.line),
                          ),
                          child: Row(
                            children: [
                              const Icon(Icons.access_time_rounded,
                                  size: 19, color: AppColors.primary),
                              const SizedBox(width: 7),
                              Expanded(
                                child: Text(
                                  _time.format(context),
                                  style: const TextStyle(
                                      fontSize: 12.5,
                                      fontWeight: FontWeight.w600),
                                ),
                              ),
                              const Icon(Icons.expand_more_rounded,
                                  size: 18, color: AppColors.grayLight),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _label('التكرار'),
                      DropdownButtonFormField<String>(
                        value: _frequency,
                        isExpanded: true,
                        decoration: const InputDecoration(
                          contentPadding: EdgeInsets.symmetric(
                              horizontal: 12, vertical: 12),
                        ),
                        items: const [
                          DropdownMenuItem(
                              value: 'يومياً', child: Text('يومياً')),
                          DropdownMenuItem(
                              value: 'مرتين يومياً',
                              child: Text('مرتين يومياً')),
                          DropdownMenuItem(
                              value: 'أسبوعياً',
                              child: Text('أسبوعياً')),
                          DropdownMenuItem(
                              value: 'عند الحاجة',
                              child: Text('عند الحاجة')),
                        ],
                        onChanged: (value) =>
                            setState(() => _frequency = value ?? 'يومياً'),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            if (_error != null) ...[
              const SizedBox(height: 9),
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Icon(Icons.error_outline_rounded,
                      size: 14, color: AppColors.danger),
                  const SizedBox(width: 5),
                  Expanded(
                    child: Text(_error!,
                        style: const TextStyle(
                            fontSize: 11.5, color: AppColors.danger)),
                  ),
                ],
              ),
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
