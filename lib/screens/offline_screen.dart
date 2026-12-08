import 'package:flutter/material.dart';

import '../core/app_theme.dart';
import '../widgets/app_widgets.dart';

class OfflineScreen extends StatefulWidget {
  const OfflineScreen({super.key});

  @override
  State<OfflineScreen> createState() => _OfflineScreenState();
}

class _OfflineScreenState extends State<OfflineScreen> {
  bool _checking = false;

  Future<void> _retry() async {
    setState(() => _checking = true);
    await Future.delayed(const Duration(milliseconds: 900));
    if (!mounted) return;
    setState(() => _checking = false);
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
          content: Text('لا يزال الاتصال ضعيفاً، تحقق من الشبكة وحاول مجدداً')),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('الاتصال بالإنترنت')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(24, 16, 24, 26),
        children: [
          Center(
            child: Container(
              width: 120,
              height: 120,
              decoration: const BoxDecoration(
                color: AppColors.ice,
                shape: BoxShape.circle,
              ),
              child: const Icon(Icons.wifi_off_rounded,
                  size: 58, color: AppColors.primary),
            ),
          ),
          const SizedBox(height: 24),
          const Text(
            'لا يوجد اتصال بالإنترنت',
            textAlign: TextAlign.center,
            style: TextStyle(
                fontSize: 21,
                fontWeight: FontWeight.w700,
                color: AppColors.ink),
          ),
          const SizedBox(height: 8),
          const Text(
            'تحقق من شبكة الواي فاي أو بيانات الجوال ثم أعد المحاولة. يمكنك تصفح المنتجات المحفوظة مسبقاً دون اتصال.',
            textAlign: TextAlign.center,
            style: TextStyle(
                fontSize: 12.5, height: 1.7, color: AppColors.gray),
          ),
          const SizedBox(height: 24),
          const AppCard(
            color: AppColors.ice,
            border: BorderSide(color: AppColors.iceDeep),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('جرب هذه الخطوات',
                    style: TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w700,
                        color: AppColors.primaryDark)),
                SizedBox(height: 8),
                _OfflineTip('تأكد من تفعيل بيانات الجوال أو الواي فاي'),
                _OfflineTip('أعد تشغيل الراوتر إذا كنت تستخدم الواي فاي'),
                _OfflineTip('تحقق من وضع الطيران في جهازك'),
              ],
            ),
          ),
          const SizedBox(height: 24),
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
            label: const Text('متابعة التصفح دون اتصال'),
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
      padding: const EdgeInsets.only(bottom: 5),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Padding(
            padding: EdgeInsets.only(top: 5),
            child: Icon(Icons.circle,
                size: 4, color: AppColors.primary),
          ),
          const SizedBox(width: 7),
          Expanded(
            child: Text(text,
                style: const TextStyle(
                    fontSize: 11, height: 1.6, color: AppColors.primary)),
          ),
        ],
      ),
    );
  }
}
