import 'package:flutter/material.dart';

import 'chat_inbox_screen.dart';

/// صندوق الصيدلاني/المدير: محادثات المرضى فقط.
class AdminConsultsScreen extends StatelessWidget {
  const AdminConsultsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return const ChatInboxScreen(asPharmacist: true);
  }
}
