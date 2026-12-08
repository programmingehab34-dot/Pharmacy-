import 'dart:async';

import 'package:flutter/material.dart';

import '../core/app_theme.dart';
import '../widgets/app_widgets.dart';
import 'pharmacist_chat_screen.dart';

class PharmacistCallScreen extends StatefulWidget {
  const PharmacistCallScreen({super.key});

  @override
  State<PharmacistCallScreen> createState() => _PharmacistCallScreenState();
}

class _PharmacistCallScreenState extends State<PharmacistCallScreen> {
  bool _connected = false;
  bool _muted = false;
  bool _speaker = false;
  int _seconds = 0;
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    Future.delayed(const Duration(seconds: 2), () {
      if (!mounted) return;
      setState(() => _connected = true);
      _timer = Timer.periodic(const Duration(seconds: 1), (timer) {
        if (!mounted) return;
        setState(() => _seconds++);
      });
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  String get _duration {
    final minutes = (_seconds ~/ 60).toString().padLeft(2, '0');
    final seconds = (_seconds % 60).toString().padLeft(2, '0');
    return '$minutes:$seconds';
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.primaryDark,
      body: SafeArea(
        child: Column(
          children: [
            const SizedBox(height: 16),
            Row(
              children: [
                IconButton(
                  onPressed: () => Navigator.of(context).pop(),
                  icon: const Icon(Icons.keyboard_arrow_down_rounded,
                      color: Colors.white, size: 30),
                ),
                const Spacer(),
                const Pill(
                  text: 'استشارة صوتية',
                  color: Colors.white,
                  background: Color(0x33FFFFFF),
                ),
                const Spacer(),
                const SizedBox(width: 44),
              ],
            ),
            const Spacer(),
            Container(
              padding: const EdgeInsets.all(3),
              decoration: const BoxDecoration(
                color: Colors.white,
                shape: BoxShape.circle,
              ),
              child: const AppAvatar(name: 'سارة الحميري', size: 104),
            ),
            const SizedBox(height: 18),
            const Text('د. سارة الحميري',
                style: TextStyle(
                    color: Colors.white,
                    fontSize: 21,
                    fontWeight: FontWeight.w700)),
            const SizedBox(height: 4),
            const Text('صيدلانية سريرية',
                style: TextStyle(color: Colors.white70, fontSize: 12)),
            const SizedBox(height: 12),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                if (_connected)
                  Container(
                    width: 8,
                    height: 8,
                    decoration: const BoxDecoration(
                      color: Color(0xFF57E6A8),
                      shape: BoxShape.circle,
                    ),
                  ),
                if (_connected) const SizedBox(width: 6),
                Text(
                  _connected ? 'متصل • $_duration' : 'جارٍ الاتصال...',
                  style: const TextStyle(
                      color: Colors.white, fontSize: 13),
                ),
              ],
            ),
            const Spacer(),
            Container(
              margin: const EdgeInsets.symmetric(horizontal: 26),
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: Colors.white.withOpacity(0.08),
                borderRadius: BorderRadius.circular(16),
              ),
              child: const Row(
                children: [
                  Icon(Icons.lock_outline_rounded,
                      size: 16, color: Colors.white70),
                  SizedBox(width: 7),
                  Expanded(
                    child: Text(
                      'المكالمة مشفرة وسرية. يمكنك سؤال الصيدلاني عن أي دواء أو عرض صحي.',
                      style: TextStyle(
                          color: Colors.white70,
                          fontSize: 10.5,
                          height: 1.5),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 26),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
              children: [
                _CircleButton(
                  icon: _muted ? Icons.mic_off_rounded : Icons.mic_rounded,
                  label: 'كتم',
                  active: _muted,
                  onTap: () => setState(() => _muted = !_muted),
                ),
                _CircleButton(
                  icon: _speaker
                      ? Icons.volume_up_rounded
                      : Icons.volume_down_rounded,
                  label: 'مكبر',
                  active: _speaker,
                  onTap: () => setState(() => _speaker = !_speaker),
                ),
                _CircleButton(
                  icon: Icons.chat_bubble_outline_rounded,
                  label: 'محادثة',
                  onTap: () => Navigator.of(context).pushReplacement(
                    MaterialPageRoute(
                        builder: (_) => const PharmacistChatScreen()),
                  ),
                ),
                _CircleButton(
                  icon: Icons.call_end_rounded,
                  label: 'إنهاء',
                  danger: true,
                  onTap: () => Navigator.of(context).pop(),
                ),
              ],
            ),
            const SizedBox(height: 34),
          ],
        ),
      ),
    );
  }
}

class _CircleButton extends StatelessWidget {
  final IconData icon;
  final String label;
  final bool active;
  final bool danger;
  final VoidCallback onTap;

  const _CircleButton({
    required this.icon,
    required this.label,
    this.active = false,
    this.danger = false,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final background = danger
        ? const Color(0xFFE5484D)
        : active
            ? Colors.white
            : Colors.white.withOpacity(0.12);
    final color = danger
        ? Colors.white
        : active
            ? AppColors.primaryDark
            : Colors.white;
    return Column(
      children: [
        InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(30),
          child: Container(
            width: 58,
            height: 58,
            decoration: BoxDecoration(
              color: background,
              shape: BoxShape.circle,
            ),
            child: Icon(icon, color: color, size: 25),
          ),
        ),
        const SizedBox(height: 7),
        Text(label,
            style: const TextStyle(color: Colors.white70, fontSize: 10.5)),
      ],
    );
  }
}
