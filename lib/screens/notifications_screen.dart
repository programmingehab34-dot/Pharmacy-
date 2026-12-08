import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../core/app_theme.dart';
import '../models/models.dart';
import '../state/app_state.dart';
import '../widgets/app_widgets.dart';

class NotificationsScreen extends StatelessWidget {
  const NotificationsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final notifications = state.notifications;

    return Scaffold(
      appBar: AppBar(
        title: const Text('الإشعارات'),
        actions: [
          if (state.unreadNotifications > 0)
            TextButton(
              onPressed: () => state.markAllNotificationsRead(),
              child: const Text('تمييز الكل',
                  style: TextStyle(fontSize: 11.5)),
            ),
          const SizedBox(width: 8),
        ],
      ),
      body: notifications.isEmpty
          ? const EmptyState(
              icon: Icons.notifications_none_rounded,
              title: 'لا توجد إشعارات',
              subtitle:
                  'ستظهر هنا تحديثات طلباتك وتذكيرات الأدوية والعروض.',
            )
          : ListView.separated(
              padding: const EdgeInsets.fromLTRB(18, 4, 18, 26),
              itemCount: notifications.length,
              separatorBuilder: (_, __) => const SizedBox(height: 10),
              itemBuilder: (context, index) => _NotificationCard(
                notification: notifications[index],
              ),
            ),
    );
  }
}

class _NotificationCard extends StatelessWidget {
  final AppNotification notification;

  const _NotificationCard({required this.notification});

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final icon = _iconFor(notification.title);
    final color = _colorFor(notification.title);
    return AppCard(
      color: notification.isRead ? Colors.white : const Color(0xFFF3F9FF),
      border: BorderSide(
          color: notification.isRead ? AppColors.line : AppColors.iceDeep),
      onTap: () async {
        await state.markNotificationRead(notification);
        if (!context.mounted) return;
        showModalBottomSheet<void>(
          context: context,
          builder: (_) => Padding(
            padding: const EdgeInsets.fromLTRB(22, 4, 22, 26),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      width: 44,
                      height: 44,
                      decoration: BoxDecoration(
                        color: color.withOpacity(0.12),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Icon(icon, color: color, size: 22),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(notification.title,
                          style: const TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.w700)),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                Text(notification.body,
                    style: const TextStyle(
                        fontSize: 13,
                        height: 1.7,
                        color: AppColors.gray)),
                const SizedBox(height: 16),
                PrimaryButton(
                  label: 'تم',
                  onPressed: () => Navigator.of(context).pop(),
                ),
              ],
            ),
          ),
        );
      },
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              color: color.withOpacity(0.12),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(icon, color: color, size: 22),
          ),
          const SizedBox(width: 11),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(notification.title,
                          style: TextStyle(
                              fontSize: 13,
                              fontWeight: notification.isRead
                                  ? FontWeight.w600
                                  : FontWeight.w700,
                              color: AppColors.ink)),
                    ),
                    if (!notification.isRead)
                      Container(
                        width: 8,
                        height: 8,
                        decoration: const BoxDecoration(
                          color: AppColors.coral,
                          shape: BoxShape.circle,
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 4),
                Text(notification.body,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                        fontSize: 11.5,
                        height: 1.55,
                        color: AppColors.gray)),
                const SizedBox(height: 5),
                Text(_timeAgo(notification.createdAt),
                    style: const TextStyle(
                        fontSize: 9.5, color: AppColors.grayLight)),
              ],
            ),
          ),
        ],
      ),
    );
  }

  static IconData _iconFor(String title) {
    if (title.contains('طلب') || title.contains('توصيل')) {
      return Icons.local_shipping_rounded;
    }
    if (title.contains('تذكير') || title.contains('دواء')) {
      return Icons.alarm_rounded;
    }
    if (title.contains('خصم') || title.contains('عرض')) {
      return Icons.local_offer_rounded;
    }
    return Icons.notifications_rounded;
  }

  static Color _colorFor(String title) {
    if (title.contains('طلب') || title.contains('توصيل')) {
      return AppColors.primary;
    }
    if (title.contains('تذكير') || title.contains('دواء')) {
      return AppColors.success;
    }
    if (title.contains('خصم') || title.contains('عرض')) {
      return AppColors.coral;
    }
    return AppColors.warning;
  }

  static String _timeAgo(String iso) {
    try {
      final date = DateTime.parse(iso);
      final diff = DateTime.now().difference(date);
      if (diff.inMinutes < 60) return 'قبل ${diff.inMinutes} دقيقة';
      if (diff.inHours < 24) return 'قبل ${diff.inHours} ساعة';
      return 'قبل ${diff.inDays} يوم';
    } catch (_) {
      return iso;
    }
  }
}
