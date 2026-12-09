import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../core/app_theme.dart';
import '../state/app_state.dart';
import '../widgets/app_widgets.dart';

class ReturnComplaintScreen extends StatefulWidget {
  const ReturnComplaintScreen({super.key});

  @override
  State<ReturnComplaintScreen> createState() =>
      _ReturnComplaintScreenState();
}

class _ReturnComplaintScreenState extends State<ReturnComplaintScreen> {
  final _details = TextEditingController();
  String _type = 'إرجاع منتج';
  int? _orderId;
  bool _sending = false;

  static const _types = [
    'إرجاع منتج',
    'شكوى',
    'منتج تالف',
    'تأخر التوصيل',
    'خطأ في الطلب',
  ];

  @override
  void dispose() {
    _details.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final orders = state.orders;

    return Scaffold(
      appBar: AppBar(title: const Text('الإرجاع والشكاوى')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(18, 4, 18, 26),
        children: [
          AppCard(
            color: AppColors.ice,
            border: const BorderSide(color: AppColors.iceDeep),
            child: const Row(
              children: [
                Icon(Icons.support_agent_rounded,
                    color: AppColors.primary, size: 23),
                SizedBox(width: 9),
                Expanded(
                  child: Text(
                    'رضاك أولويتنا. أخبرنا بالمشكلة وسيتواصل معك فريق خدمة العملاء خلال 24 ساعة.',
                    style: TextStyle(
                        fontSize: 11.5,
                        height: 1.6,
                        color: AppColors.primary),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),
          const SectionHeader(title: 'نوع الطلب'),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: _types
                .map(
                  (type) => ChoiceChip(
                    label: Text(type),
                    selected: _type == type,
                    onSelected: (_) => setState(() => _type = type),
                    showCheckmark: false,
                    labelStyle: TextStyle(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w600,
                        color: _type == type
                            ? Colors.white
                            : AppColors.ink),
                    selectedColor: AppColors.primary,
                  ),
                )
                .toList(),
          ),
          const SizedBox(height: 18),
          const SectionHeader(title: 'الطلب المرتبط'),
          if (orders.isEmpty)
            const AppCard(
              child: Text(
                'لا توجد طلبات سابقة مرتبطة بحسابك. يمكنك إرسال الشكوى دون ربط طلب.',
                style: TextStyle(fontSize: 11.5, color: AppColors.gray),
              ),
            )
          else
            DropdownButtonFormField<int>(
              value: _orderId ?? orders.first.id,
              items: orders
                  .map(
                    (order) => DropdownMenuItem(
                      value: order.id,
                      child: Text(
                          'طلب #${order.id} • ${formatMoney(order.total)}'),
                    ),
                  )
                  .toList(),
              onChanged: (value) => setState(() => _orderId = value),
            ),
          const SizedBox(height: 18),
          const SectionHeader(title: 'تفاصيل المشكلة'),
          TextField(
            controller: _details,
            maxLines: 5,
            decoration: const InputDecoration(
              hintText:
                  'اشرح لنا المشكلة بالتفصيل: اسم المنتج، سبب الإرجاع، حالة العبوة...',
            ),
          ),
          const SizedBox(height: 20),
          PrimaryButton(
            label: 'إرسال الطلب',
            icon: Icons.send_rounded,
            loading: _sending,
            onPressed: _submit,
          ),
          const SizedBox(height: 10),
          const Center(
            child: Text(
              'يمكنك متابعة طلبك أو شكواك من قسم الطلبات، أو إرسال رسالة لنا من شاشة الدعم.',
              style: TextStyle(fontSize: 10.5, color: AppColors.grayLight),
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _submit() async {
    if (_details.text.trim().length < 10) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
            content: Text('يرجى كتابة تفاصيل المشكلة (10 أحرف على الأقل)')),
      );
      return;
    }
    setState(() => _sending = true);
    final state = context.read<AppState>();
    final orders = state.orders;
    final linkedOrder =
        _orderId ?? (orders.isEmpty ? null : orders.first.id);
    final ok = await state.submitSupportTicket(
      subject: '$_type${linkedOrder == null ? '' : ' • طلب #$linkedOrder'}',
      message: _details.text.trim(),
    );
    if (!mounted) return;
    setState(() => _sending = false);
    if (!ok) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content:
              Text(state.lastError ?? 'تعذر إرسال الطلب، حاول مرة أخرى'),
        ),
      );
      return;
    }
    await showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        icon: const Icon(Icons.check_circle_rounded,
            color: AppColors.success, size: 44),
        title: const Text('تم استلام طلبك'),
        content: const Text(
            'شكراً لتواصلك. تم تسجيل طلبك وسيتواصل معك فريق خدمة العملاء خلال 24 ساعة.',
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 12.5, height: 1.7)),
        actions: [
          TextButton(
            onPressed: () {
              Navigator.of(dialogContext).pop();
              Navigator.of(context).pop();
            },
            child: const Text('حسناً'),
          ),
        ],
      ),
    );
  }
}
