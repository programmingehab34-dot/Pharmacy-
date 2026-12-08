import 'package:flutter/material.dart';

import '../core/app_theme.dart';
import '../widgets/app_widgets.dart';
import 'checkout_screen.dart';

class PaymentFailedScreen extends StatelessWidget {
  const PaymentFailedScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('فشل الدفع')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(24, 16, 24, 26),
        children: [
          Center(
            child: Container(
              width: 120,
              height: 120,
              decoration: const BoxDecoration(
                color: AppColors.dangerSoft,
                shape: BoxShape.circle,
              ),
              child: const Icon(Icons.credit_card_off_rounded,
                  size: 58, color: AppColors.danger),
            ),
          ),
          const SizedBox(height: 24),
          const Text(
            'لم تتم عملية الدفع',
            textAlign: TextAlign.center,
            style: TextStyle(
                fontSize: 21,
                fontWeight: FontWeight.w700,
                color: AppColors.ink),
          ),
          const SizedBox(height: 8),
          const Text(
            'رفض البنك عملية الدفع. لم يتم خصم أي مبلغ من حسابك، وطلبك ما زال محفوظاً في السلة.',
            textAlign: TextAlign.center,
            style: TextStyle(
                fontSize: 12.5, height: 1.7, color: AppColors.gray),
          ),
          const SizedBox(height: 24),
          AppCard(
            child: Column(
              children: [
                const InfoRow(
                  icon: Icons.error_outline_rounded,
                  label: 'سبب الرفض',
                  value: 'الرصيد غير كافٍ',
                  valueColor: AppColors.danger,
                ),
                const Divider(height: 20),
                const InfoRow(
                  icon: Icons.shield_outlined,
                  label: 'حالة العملية',
                  value: 'ملغاة بأمان',
                  valueColor: AppColors.success,
                ),
                const Divider(height: 20),
                InfoRow(
                  icon: Icons.receipt_long_outlined,
                  label: 'رقم المحاولة',
                  value: '#${DateTime.now().millisecondsSinceEpoch.toString().substring(6)}',
                ),
              ],
            ),
          ),
          const SizedBox(height: 24),
          PrimaryButton(
            label: 'إعادة المحاولة',
            icon: Icons.refresh_rounded,
            onPressed: () => Navigator.of(context).pushReplacement(
              MaterialPageRoute(builder: (_) => const CheckoutScreen()),
            ),
          ),
          const SizedBox(height: 10),
          OutlinedButton.icon(
            onPressed: () => Navigator.of(context).maybePop(),
            icon: const Icon(Icons.account_balance_wallet_outlined, size: 18),
            label: const Text('اختيار طريقة دفع أخرى'),
          ),
          const SizedBox(height: 16),
          const Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(Icons.lock_rounded, size: 14, color: AppColors.grayLight),
              SizedBox(width: 5),
              Text('مدفوعاتك محمية ومشفرة بالكامل',
                  style: TextStyle(
                      fontSize: 10.5, color: AppColors.grayLight)),
            ],
          ),
        ],
      ),
    );
  }
}
