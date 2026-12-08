import 'package:flutter/material.dart';

import '../core/app_theme.dart';
import '../widgets/app_widgets.dart';

class AdminShiftsScreen extends StatefulWidget {
  const AdminShiftsScreen({super.key});

  @override
  State<AdminShiftsScreen> createState() => _AdminShiftsScreenState();
}

class _AdminShiftsScreenState extends State<AdminShiftsScreen> {
  static const _days = ['السبت', 'الأحد', 'الاثنين', 'الثلاثاء', 'الأربعاء', 'الخميس', 'الجمعة'];

  final _shifts = <_StaffShift>[
    _StaffShift('د. سارة الحميري', 'صيدلانية سريرية', 'صباحي', '8:00 - 4:00', 'السبت'),
    _StaffShift('د. نايف الحربي', 'صيدلاني', 'مسائي', '4:00 - 11:00', 'الأحد'),
    _StaffShift('أ. هدى المقطري', 'فني صيدلة', 'صباحي', '8:00 - 4:00', 'الاثنين'),
    _StaffShift('د. خالد المقطري', 'صيدلاني', 'ليلي', '11:00 - 8:00', 'الثلاثاء'),
    _StaffShift('أ. منى الحداد', 'فني صيدلة', 'مسائي', '4:00 - 11:00', 'الأربعاء'),
  ];

  String _day = 'all';

  @override
  Widget build(BuildContext context) {
    final filtered = _day == 'all'
        ? _shifts
        : _shifts.where((shift) => shift.day == _day).toList();

    return Scaffold(
      appBar: AppBar(
        title: const Text('جدول المناوبات'),
        actions: [
          IconButton(
            onPressed: () => _openForm(context),
            icon: const Icon(Icons.add_rounded),
          ),
          const SizedBox(width: 6),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(18, 4, 18, 26),
        children: [
          Row(
            children: [
              Expanded(
                child: _ShiftStat(
                  icon: Icons.groups_rounded,
                  value: '${_shifts.length}',
                  label: 'موظف',
                  color: AppColors.primary,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _ShiftStat(
                  icon: Icons.wb_sunny_outlined,
                  value:
                      '${_shifts.where((item) => item.shift == 'صباحي').length}',
                  label: 'صباحي',
                  color: AppColors.warning,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _ShiftStat(
                  icon: Icons.nights_stay_outlined,
                  value:
                      '${_shifts.where((item) => item.shift == 'ليلي').length}',
                  label: 'ليلي',
                  color: AppColors.coral,
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          SizedBox(
            height: 42,
            child: ListView(
              scrollDirection: Axis.horizontal,
              children: [
                _dayChip('all', 'كل الأيام'),
                ..._days.map((day) => _dayChip(day, day)),
              ],
            ),
          ),
          const SizedBox(height: 14),
          if (filtered.isEmpty)
            const EmptyState(
              icon: Icons.event_busy_outlined,
              title: 'لا توجد مناوبات',
              subtitle: 'لا يوجد موظفون مجدولون في هذا اليوم.',
            )
          else
            ...filtered.map(
              (shift) => Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: _ShiftCard(
                  shift: shift,
                  onDelete: () => setState(() => _shifts.remove(shift)),
                ),
              ),
            ),
          const SizedBox(height: 6),
          OutlinedButton.icon(
            onPressed: () => _openForm(context),
            icon: const Icon(Icons.add_alarm_rounded, size: 19),
            label: const Text('إضافة مناوبة'),
          ),
        ],
      ),
    );
  }

  Widget _dayChip(String value, String label) {
    final selected = _day == value;
    return Padding(
      padding: const EdgeInsets.only(left: 7),
      child: ChoiceChip(
        label: Text(label),
        selected: selected,
        onSelected: (_) => setState(() => _day = value),
        showCheckmark: false,
        labelStyle: TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.w600,
          color: selected ? Colors.white : AppColors.ink,
        ),
        selectedColor: AppColors.primary,
      ),
    );
  }

  Future<void> _openForm(BuildContext context) async {
    final name = TextEditingController();
    final role = TextEditingController();
    var shift = 'صباحي';
    var day = _days.first;
    final result = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      builder: (sheetContext) => StatefulBuilder(
        builder: (context, setSheetState) => Padding(
          padding: EdgeInsets.only(
              bottom: MediaQuery.of(context).viewInsets.bottom),
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const Text('إضافة مناوبة جديدة',
                    style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w700,
                        color: AppColors.ink)),
                const SizedBox(height: 16),
                TextField(
                  controller: name,
                  decoration: const InputDecoration(
                    hintText: 'اسم الموظف',
                    prefixIcon:
                        Icon(Icons.person_outline_rounded, size: 20),
                  ),
                ),
                const SizedBox(height: 11),
                TextField(
                  controller: role,
                  decoration: const InputDecoration(
                    hintText: 'المسمى الوظيفي',
                    prefixIcon:
                        Icon(Icons.badge_outlined, size: 20),
                  ),
                ),
                const SizedBox(height: 11),
                Row(
                  children: [
                    Expanded(
                      child: DropdownButtonFormField<String>(
                        value: shift,
                        items: const [
                          DropdownMenuItem(
                              value: 'صباحي', child: Text('صباحي')),
                          DropdownMenuItem(
                              value: 'مسائي', child: Text('مسائي')),
                          DropdownMenuItem(
                              value: 'ليلي', child: Text('ليلي')),
                        ],
                        onChanged: (value) => setSheetState(
                            () => shift = value ?? 'صباحي'),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: DropdownButtonFormField<String>(
                        value: day,
                        items: _days
                            .map((day) => DropdownMenuItem(
                                value: day, child: Text(day)))
                            .toList(),
                        onChanged: (value) => setSheetState(
                            () => day = value ?? _days.first),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                PrimaryButton(
                  label: 'حفظ المناوبة',
                  icon: Icons.check_rounded,
                  onPressed: () {
                    if (name.text.trim().isEmpty) return;
                    _shifts.add(_StaffShift(
                      name.text.trim(),
                      role.text.trim().isEmpty
                          ? 'صيدلاني'
                          : role.text.trim(),
                      shift,
                      shift == 'صباحي'
                          ? '8:00 - 4:00'
                          : shift == 'مسائي'
                              ? '4:00 - 11:00'
                              : '11:00 - 8:00',
                      day,
                    ));
                    Navigator.of(sheetContext).pop(true);
                  },
                ),
              ],
            ),
          ),
        ),
      ),
    );
    name.dispose();
    role.dispose();
    if (result == true) {
      setState(() {});
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('تمت إضافة المناوبة')),
      );
    }
  }
}

class _StaffShift {
  final String name;
  final String role;
  final String shift;
  final String time;
  final String day;

  _StaffShift(this.name, this.role, this.shift, this.time, this.day);
}

class _ShiftStat extends StatelessWidget {
  final IconData icon;
  final String value;
  final String label;
  final Color color;

  const _ShiftStat({
    required this.icon,
    required this.value,
    required this.label,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return AppCard(
      padding: const EdgeInsets.all(11),
      child: Column(
        children: [
          Icon(icon, size: 19, color: color),
          const SizedBox(height: 6),
          Text(value,
              style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                  color: AppColors.ink)),
          Text(label,
              style: const TextStyle(
                  fontSize: 9, color: AppColors.grayLight)),
        ],
      ),
    );
  }
}

class _ShiftCard extends StatelessWidget {
  final _StaffShift shift;
  final VoidCallback onDelete;

  const _ShiftCard({required this.shift, required this.onDelete});

  @override
  Widget build(BuildContext context) {
    final color = shift.shift == 'صباحي'
        ? AppColors.warning
        : shift.shift == 'مسائي'
            ? AppColors.primary
            : AppColors.coral;
    return AppCard(
      child: Row(
        children: [
          AppAvatar(name: shift.name, size: 46),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(shift.name,
                    style: const TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w700,
                        color: AppColors.ink)),
                Text(shift.role,
                    style: const TextStyle(
                        fontSize: 10, color: AppColors.grayLight)),
                const SizedBox(height: 5),
                Row(
                  children: [
                    Pill(
                      text: shift.shift,
                      icon: shift.shift == 'ليلي'
                          ? Icons.nights_stay_rounded
                          : Icons.wb_sunny_rounded,
                      color: color,
                      background: color.withOpacity(0.1),
                    ),
                    const SizedBox(width: 6),
                    Text('${shift.day} • ${shift.time}',
                        style: const TextStyle(
                            fontSize: 10, color: AppColors.gray)),
                  ],
                ),
              ],
            ),
          ),
          IconButton(
            onPressed: onDelete,
            icon: const Icon(Icons.delete_outline_rounded,
                size: 18, color: AppColors.danger),
          ),
        ],
      ),
    );
  }
}
