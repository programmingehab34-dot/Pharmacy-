int chatAsInt(dynamic value, [int fallback = 0]) {
  if (value is int) return value;
  if (value is num) return value.toInt();
  if (value is String) return int.tryParse(value) ?? fallback;
  return fallback;
}

DateTime? chatAsDate(dynamic value) {
  if (value == null) return null;
  final parsed = DateTime.tryParse(value.toString());
  return parsed?.toLocal();
}

String chatText(dynamic value, [String fallback = '']) {
  if (value == null) return fallback;
  return value.toString();
}

String chatMessagePreview({
  required String kind,
  required String body,
}) {
  switch (kind) {
    case 'image':
      return '📷 صورة';
    case 'audio':
      return '🎤 رسالة صوتية';
    case 'file':
      return '📎 مرفق';
    default:
      return body.trim();
  }
}

String chatRelativeTime(DateTime? date) {
  if (date == null) return '';
  final now = DateTime.now();
  final local = date.toLocal();
  final today = DateTime(now.year, now.month, now.day);
  final day = DateTime(local.year, local.month, local.day);
  final diff = today.difference(day).inDays;

  if (diff <= 0) {
    return '${local.hour.toString().padLeft(2, '0')}:'
        '${local.minute.toString().padLeft(2, '0')}';
  }
  if (diff == 1) return 'أمس';
  if (diff < 7) return 'منذ $diff أيام';
  return '${local.day.toString().padLeft(2, '0')}/'
      '${local.month.toString().padLeft(2, '0')}/'
      '${local.year.toString().substring(2)}';
}

String chatClockTime(DateTime date) {
  final local = date.toLocal();
  return '${local.hour.toString().padLeft(2, '0')}:'
      '${local.minute.toString().padLeft(2, '0')}';
}

String chatDurationLabel(int? milliseconds) {
  if (milliseconds == null || milliseconds <= 0) return '0:00';
  final total = milliseconds ~/ 1000;
  final minutes = total ~/ 60;
  final seconds = total % 60;
  return '$minutes:${seconds.toString().padLeft(2, '0')}';
}

class ChatConversation {
  final int id;
  final int userId;
  final int? pharmacistId;
  final String pharmacistName;
  final String topic;
  final String notes;
  final String status;
  final DateTime createdAt;
  final DateTime? lastMessageAt;
  final String lastMessagePreview;
  final String? lastMessageSender;
  final int userUnreadCount;
  final int pharmacistUnreadCount;
  final String userName;
  final String userEmail;
  final String userPhone;

  const ChatConversation({
    required this.id,
    required this.userId,
    this.pharmacistId,
    required this.pharmacistName,
    required this.topic,
    required this.notes,
    required this.status,
    required this.createdAt,
    this.lastMessageAt,
    required this.lastMessagePreview,
    this.lastMessageSender,
    required this.userUnreadCount,
    required this.pharmacistUnreadCount,
    required this.userName,
    required this.userEmail,
    required this.userPhone,
  });

  DateTime get lastActivity => lastMessageAt ?? createdAt;

  bool get isClosed => status == 'completed' || status == 'cancelled';

  bool get waitingForPharmacist =>
      !isClosed && lastMessageSender == 'user';

  String displayName({required bool asPharmacist}) {
    if (asPharmacist) {
      return userName.trim().isEmpty ? 'مريض' : userName.trim();
    }
    return pharmacistName.trim().isEmpty
        ? 'فريق صيدليات العلا'
        : pharmacistName.trim();
  }

  String get preview {
    final value = lastMessagePreview.trim();
    return value.isEmpty ? 'ابدأ المحادثة مع الصيدلاني' : value;
  }

  int unreadFor({required bool asPharmacist}) =>
      asPharmacist ? pharmacistUnreadCount : userUnreadCount;

  factory ChatConversation.fromMap(Map<String, dynamic> row) {
    final profile = row['profile'];
    final profileMap = profile is Map
        ? Map<String, dynamic>.from(profile)
        : const <String, dynamic>{};
    return ChatConversation(
      id: chatAsInt(row['id']),
      userId: chatAsInt(row['user_id']),
      pharmacistId: row['pharmacist_id'] == null
          ? null
          : chatAsInt(row['pharmacist_id']),
      pharmacistName: chatText(row['pharmacist_name'],
          'فريق صيدليات العلا'),
      topic: chatText(row['topic']),
      notes: chatText(row['notes']),
      status: chatText(row['status'], 'pending'),
      createdAt: chatAsDate(row['created_at']) ?? DateTime.now(),
      lastMessageAt: chatAsDate(row['last_message_at']),
      lastMessagePreview: chatText(row['last_message_preview']),
      lastMessageSender: row['last_message_sender'] == null
          ? null
          : chatText(row['last_message_sender']),
      userUnreadCount: chatAsInt(row['user_unread_count']),
      pharmacistUnreadCount: chatAsInt(row['pharmacist_unread_count']),
      userName: chatText(profileMap['name']),
      userEmail: chatText(profileMap['email']),
      userPhone: chatText(profileMap['phone']),
    );
  }
}

class ChatMessage {
  final int id;
  final int consultationId;
  final String sender;
  final String body;
  final String kind;
  final String? mediaPath;
  final String? mediaMime;
  final String? mediaName;
  final int? mediaSize;
  final int? durationMs;
  final int? width;
  final int? height;
  final DateTime createdAt;
  final DateTime? readByUserAt;
  final DateTime? readByPharmacistAt;
  final String? clientId;

  const ChatMessage({
    required this.id,
    required this.consultationId,
    required this.sender,
    required this.body,
    required this.kind,
    this.mediaPath,
    this.mediaMime,
    this.mediaName,
    this.mediaSize,
    this.durationMs,
    this.width,
    this.height,
    required this.createdAt,
    this.readByUserAt,
    this.readByPharmacistAt,
    this.clientId,
  });

  bool isMine({required bool asPharmacist}) =>
      sender == (asPharmacist ? 'pharmacist' : 'user');

  bool isReadByOther({required bool asPharmacist}) {
    if (asPharmacist) return readByUserAt != null;
    return readByPharmacistAt != null;
  }

  bool get hasMedia => mediaPath != null && mediaPath!.trim().isNotEmpty;

  String get preview => chatMessagePreview(kind: kind, body: body);

  factory ChatMessage.fromMap(Map<String, dynamic> row) {
    return ChatMessage(
      id: chatAsInt(row['id']),
      consultationId: chatAsInt(row['consultation_id']),
      sender: chatText(row['sender'], 'user'),
      body: chatText(row['body']),
      kind: chatText(row['kind'], 'text'),
      mediaPath: row['media_path'] == null
          ? null
          : chatText(row['media_path']),
      mediaMime: row['media_mime'] == null
          ? null
          : chatText(row['media_mime']),
      mediaName: row['media_name'] == null
          ? null
          : chatText(row['media_name']),
      mediaSize:
          row['media_size'] == null ? null : chatAsInt(row['media_size']),
      durationMs:
          row['duration_ms'] == null ? null : chatAsInt(row['duration_ms']),
      width: row['width'] == null ? null : chatAsInt(row['width']),
      height: row['height'] == null ? null : chatAsInt(row['height']),
      createdAt: chatAsDate(row['created_at']) ?? DateTime.now(),
      readByUserAt: chatAsDate(row['read_by_user_at']),
      readByPharmacistAt: chatAsDate(row['read_by_pharmacist_at']),
      clientId: row['client_id'] == null ? null : chatText(row['client_id']),
    );
  }
}
