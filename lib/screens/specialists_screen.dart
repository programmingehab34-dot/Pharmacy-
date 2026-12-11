import 'package:flutter/material.dart';

import 'chat_inbox_screen.dart';

/// تبويب الصيدلاني للعميل: المحادثات فقط، دون حجز أو اتصال.
class SpecialistsScreen extends StatelessWidget {
  const SpecialistsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return const ChatInboxScreen(asPharmacist: false);
  }
}
