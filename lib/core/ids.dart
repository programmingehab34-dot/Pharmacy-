import 'dart:math';

/// مفتاح عشوائي 128-بت يُستخدم مرة واحدة لكل محاولة إتمام طلب.
/// نفس المفتاح يُعاد إرساله عند إعادة المحاولة حتى لا يتكرر الطلب.
String newClientOrderId() {
  final random = Random.secure();
  final bytes = List<int>.generate(16, (_) => random.nextInt(256));
  return bytes.map((byte) => byte.toRadixString(16).padLeft(2, '0')).join();
}
