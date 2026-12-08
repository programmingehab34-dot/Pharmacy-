import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

class PaymentFailedScreen extends StatelessWidget {
  const PaymentFailedScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final ColorScheme colorScheme = Theme.of(context).colorScheme;

    return Scaffold(
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            // Error icon
            Container(
              padding: EdgeInsets.all(40),
              decoration: BoxDecoration(
                color: Color(0xFFF8F9FE),
                borderRadius: BorderRadius.circular(50),
              ),
              child: Icon(
                Icons.error_outline,
                size: 80,
                color: Color(0xFFBA1A1A),
              ),
            ),
            const SizedBox(height: 32),

            // Title
            Text(
              'فشل الدفع',
              style: TextStyle(
                fontSize: 24,
                fontWeight: FontWeight.bold,
                color: Color(0xFF161C23),
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 8),

            // Message
            Text(
              'حدث خطأ أثناء معالجة الدفع',
              style: TextStyle(
                fontSize: 16,
                color: Color(0xFF717880),
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 32),

            // Try again button
            ElevatedButton(
              onPressed: () {
                // TODO: Try payment again
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: Color(0xFF1C6090),
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(vertical: 16),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(30),
                ),
              ),
              child: Text('もう一度支払',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                  )),
            ),
            const SizedBox(height: 16),

            // Alternative payment text
            Text(
              'يمكنك المحاولة باستخدام طريقة دفع أخرى',
              style: TextStyle(
                fontSize: 12,
                color: Color(0xFF717880),
              ),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }
}