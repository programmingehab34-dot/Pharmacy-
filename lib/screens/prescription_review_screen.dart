import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../core/app_theme.dart';
import '../models/models.dart';
import '../state/app_state.dart';
import '../widgets/app_feedback.dart';
import '../widgets/app_widgets.dart';
import 'cart_screen.dart';
import 'chat_inbox_screen.dart';

class PrescriptionReviewScreen extends StatefulWidget {
  const PrescriptionReviewScreen({super.key});

  @override
  State<PrescriptionReviewScreen> createState() =>
      _PrescriptionReviewScreenState();
}

class _PrescriptionReviewScreenState
    extends State<PrescriptionReviewScreen> {
  bool _adding = false;

  static const _requested = <(String, String, String)>[
    ('بانادول أدفانس 500 مجم', 'قرص كل 8 ساعات', '20 قرصاً'),
    ('بروفين 400 مجم', 'قرص بعد الأكل عند اللزوم', '10 أقراص'),
    ('أوجمنتين 1 جم', 'قرص كل 12 ساعة', '14 قرصاً'),
  ];

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final matches = <(String, String, String, Product?)>[];
    for (final item in _requested) {
      Product? match;
      for (final product in state.products) {
        if (product.name == item.$1) {
          match = product;
          break;
        }
      }
      matches.add((item.$1, item.$2, item.$3, match));
    }
    final total = matches.fold<double>(
        0, (sum, item) => sum + (item.$4?.price ?? 0));

    return Scaffold(
      appBar: AppBar(title: const Text('مراجعة الوصفة')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(18, 4, 18, 26),
        children: [
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: AppColors.warningSoft,
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: const Color(0xFFF2DFAE)),
            ),
            child: Row(
              children: [
                Container(
                  width: 44,
                  height: 44,
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: const Icon(Icons.hourglass_top_rounded,
                      color: AppColors.warning, size: 22),
                ),
                const SizedBox(width: 11),
                const Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('وصفتك قيد المراجعة',
                          style: TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w700,
                              color: AppColors.warning)),
                      SizedBox(height: 2),
                      Text('يراجعها فريق الصيدلية • الوقت المتوقع خلال ساعات العمل',
                          style: TextStyle(
                              fontSize: 10.5,
                              color: AppColors.warning)),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          AppCard(
            padding: const EdgeInsets.all(12),
            child: Row(
              children: [
                Container(
                  width: 64,
                  height: 74,
                  decoration: BoxDecoration(
                    color: AppColors.ice,
                    borderRadius: BorderRadius.circular(11),
                  ),
                  child: const Icon(Icons.description_rounded,
                      size: 32, color: AppColors.primary),
                ),
                const SizedBox(width: 11),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text('وصفة_طبية.jpg',
                          style: TextStyle(
                              fontSize: 12.5,
                              fontWeight: FontWeight.w600)),
                      const SizedBox(height: 3),
                      const Text('تم الرفع اليوم • 1.2 ميجابايت',
                          style: TextStyle(
                              fontSize: 10,
                              color: AppColors.grayLight)),
                      const SizedBox(height: 5),
                      const Pill(
                        text: 'تم استلامها',
                        icon: Icons.check_circle_rounded,
                        color: AppColors.success,
                        background: AppColors.successSoft,
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),
          const SectionHeader(title: 'الأدوية المقترحة'),
          ...matches.map(
            (item) => Padding(
              padding: const EdgeInsets.only(bottom: 9),
              child: AppCard(
                padding: const EdgeInsets.all(11),
                border: BorderSide(
                    color: item.$4 == null
                        ? AppColors.line
                        : AppColors.iceDeep),
                child: Row(
                  children: [
                    Container(
                      width: 42,
                      height: 42,
                      decoration: BoxDecoration(
                        color: AppColors.ice,
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: const Icon(Icons.medication_rounded,
                          color: AppColors.primary, size: 20),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(item.$1,
                              style: const TextStyle(
                                  fontSize: 12.5,
                                  fontWeight: FontWeight.w600)),
                          Text('${item.$2} • ${item.$3}',
                              style: const TextStyle(
                                  fontSize: 10,
                                  color: AppColors.grayLight)),
                        ],
                      ),
                    ),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        Text(
                          item.$4 == null
                              ? 'غير متوفر'
                              : formatMoney(item.$4!.price),
                          style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                              color: item.$4 == null
                                  ? AppColors.danger
                                  : AppColors.primary),
                        ),
                        const SizedBox(height: 2),
                        Text('الكمية: ${item.$3}',
                            style: const TextStyle(
                                fontSize: 8.5,
                                color: AppColors.grayLight)),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ),
          const SizedBox(height: 12),
          AppCard(
            color: AppColors.ice,
            border: const BorderSide(color: AppColors.iceDeep),
            child: const Row(
              children: [
                Icon(Icons.notes_rounded,
                    color: AppColors.primary, size: 20),
                SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'ملاحظة الصيدلاني: يُرجى الالتزام بالجرعات المحددة وعدم مشاركة المضاد الحيوي مع الآخرين.',
                    style: TextStyle(
                        fontSize: 11,
                        height: 1.6,
                        color: AppColors.primary),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              const Text('الإجمالي التقديري',
                  style: TextStyle(fontSize: 13, color: AppColors.gray)),
              const Spacer(),
              Text(formatMoney(total),
                  style: const TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w700,
                      color: AppColors.primary)),
            ],
          ),
          const SizedBox(height: 16),
          PrimaryButton(
            label: 'أضف الأدوية للسلة',
            icon: Icons.add_shopping_cart_rounded,
            loading: _adding,
            onPressed: matches.any((item) => item.$4 != null)
                ? () => _addAll(context, matches)
                : null,
          ),
          const SizedBox(height: 9),
          OutlinedButton.icon(
            onPressed: () => Navigator.of(context).push(
              MaterialPageRoute(
                builder: (_) => const ChatInboxScreen(asPharmacist: false),
              ),
            ),
            icon: const Icon(Icons.chat_bubble_outline_rounded, size: 18),
            label: const Text('استفسر من الصيدلاني'),
          ),
        ],
      ),
    );
  }

  Future<void> _addAll(
      BuildContext context,
      List<(String, String, String, Product?)> matches) async {
    final state = context.read<AppState>();
    setState(() => _adding = true);
    var added = 0;
    for (final item in matches) {
      if (item.$4 == null) continue;
      final ok = await state.addToCart(item.$4!);
      if (ok) added++;
    }
    if (!mounted) return;
    setState(() => _adding = false);
    if (added == 0) {
      AppFeedback.error(context, 'تعذر إضافة الأدوية للسلة');
      return;
    }
    AppFeedback.success(context, 'تمت إضافة $added من الأدوية إلى السلة');
    Navigator.of(context).push(
      MaterialPageRoute(builder: (_) => const CartScreen()),
    );
  }
}
