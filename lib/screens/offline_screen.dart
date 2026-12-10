import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../core/app_theme.dart';
import '../state/app_state.dart';
import '../widgets/app_widgets.dart';
import '../widgets/visuals.dart';

class OfflineScreen extends StatefulWidget {
  const OfflineScreen({super.key});

  @override
  State<OfflineScreen> createState() => _OfflineScreenState();
}

class _OfflineScreenState extends State<OfflineScreen> {
  bool _checking = false;

  Future<void> _retry() async {
    if (_checking) return;
    setState(() => _checking = true);
    final state = context.read<AppState>();
    await state.refreshAll();
    if (!mounted) return;
    setState(() => _checking = false);

    if (state.lastError == null && state.initError == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('تم استعادة الاتصال بنجاح'),
          backgroundColor: AppColors.successText,
        ),
      );
      Navigator.of(context).maybePop();
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('لا يزال الاتصال غير مستقر، تحقق من الشبكة وحاول مجدداً'),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('الاتصال بالإنترنت')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(18, 4, 18, 26),
        children: [
          Container(
            padding: const EdgeInsets.fromLTRB(18, 22, 18, 20),
            clipBehavior: Clip.antiAlias,
            decoration: BoxDecoration(
              gradient: AppGradients.night,
              borderRadius: BorderRadius.circular(26),
              boxShadow: AppShadows.floating,
            ),
            child: Stack(
              children: [
                Positioned(
                  top: -54,
                  left: -38,
                  child: GlowOrb(size: 150, opacity: 0.08),
                ),
                Positioned(
                  bottom: -58,
                  right: -26,
                  child: GlowOrb(
                      size: 150,
                      color: AppColors.coral,
                      opacity: 0.14),
                ),
                Column(
                  children: [
                    Row(
                      children: [
                        Container(
                          width: 56,
                          height: 56,
                          decoration: BoxDecoration(
                            color: Colors.white.withOpacity(0.12),
                            shape: BoxShape.circle,
                            border: Border.all(
                                color: Colors.white.withOpacity(0.18)),
                          ),
                          child: const Icon(Icons.wifi_off_rounded,
                              color: Colors.white, size: 27),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const LiveBadge(
                                label: 'بانتظار الاتصال',
                                color: AppColors.coral,
                              ),
                              const SizedBox(height: 7),
                              const Text(
                                'أنت غير متصل بالإنترنت',
                                style: TextStyle(
                                  color: Colors.white,
                                  fontSize: 19,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                              const SizedBox(height: 3),
                              Text(
                                'تحقق من شبكة الواي فاي أو بيانات الجوال، ثم أعد المحاولة.',
                                style: TextStyle(
                                  color: Colors.white.withOpacity(0.72),
                                  fontSize: 12,
                                  height: 1.6,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 18),
          const StatusBanner(
            icon: Icons.info_outline_rounded,
            message:
                'قد تظهر بعض البيانات القديمة حتى تعود الشبكة. سنحدّث كل شيء تلقائياً بعد الاتصال.',
            color: AppColors.warningText,
            background: AppColors.warningSoft,
          ),
          const SizedBox(height: 18),
          const AppCard(
            color: AppColors.ice,
            border: BorderSide(color: AppColors.iceDeep),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'جرب هذه الخطوات',
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w800,
                    color: AppColors.primaryDark,
                  ),
                ),
                SizedBox(height: 9),
                _OfflineTip('تأكد من تفعيل بيانات الجوال أو الواي فاي'),
                _OfflineTip('أعد تشغيل الراوتر إذا كنت تستخدم الواي فاي'),
                _OfflineTip('تحقق من وضع الطيران في جهازك'),
              ],
            ),
          ),
          const SizedBox(height: 22),
          PrimaryButton(
            label: 'إعادة المحاولة',
            icon: Icons.refresh_rounded,
            loading: _checking,
            onPressed: _retry,
          ),
          const SizedBox(height: 10),
          OutlinedButton.icon(
            onPressed: () => Navigator.of(context).maybePop(),
            icon: const Icon(Icons.storefront_rounded, size: 18),
            label: const Text('متابعة التصفح'),
          ),
        ],
      ),
    );
  }
}

class _OfflineTip extends StatelessWidget {
  const _OfflineTip(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Padding(
            padding: EdgeInsets.only(top: 5),
            child: Icon(Icons.circle, size: 4, color: AppColors.primary),
          ),
          const SizedBox(width: 7),
          Expanded(
            child: Text(
              text,
              style: const TextStyle(
                fontSize: 11.5,
                height: 1.6,
                color: AppColors.primaryDark,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
