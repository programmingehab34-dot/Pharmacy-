import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../core/app_theme.dart';
import '../models/models.dart';
import '../state/app_state.dart';
import '../widgets/app_feedback.dart';
import '../widgets/app_widgets.dart';
import '../widgets/visuals.dart';

enum _NotificationFilter { all, unread, orders }

bool _isOrderNotification(AppNotification notification) {
  return notification.title.contains('طلب') ||
      notification.title.contains('توصيل');
}

IconData _iconFor(String title) {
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

Color _colorFor(String title) {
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

String _timeAgo(String iso) {
  try {
    final date = DateTime.parse(iso);
    final diff = DateTime.now().difference(date);
    if (diff.isNegative || diff.inMinutes < 1) return 'الآن';
    if (diff.inMinutes < 60) return 'قبل ${diff.inMinutes} دقيقة';
    if (diff.inHours < 24) return 'قبل ${diff.inHours} ساعة';
    if (diff.inDays < 7) return 'قبل ${diff.inDays} يوم';
    return formatDateTime(iso);
  } catch (_) {
    return iso;
  }
}

class NotificationsScreen extends StatefulWidget {
  const NotificationsScreen({super.key});

  @override
  State<NotificationsScreen> createState() => _NotificationsScreenState();
}

class _NotificationsScreenState extends State<NotificationsScreen> {
  _NotificationFilter _filter = _NotificationFilter.all;

  List<AppNotification> _filtered(List<AppNotification> items) {
    switch (_filter) {
      case _NotificationFilter.all:
        return items;
      case _NotificationFilter.unread:
        return items.where((item) => !item.isRead).toList();
      case _NotificationFilter.orders:
        return items.where(_isOrderNotification).toList();
    }
  }

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    final notifications = state.notifications;
    final filtered = _filtered(notifications);
    final orderCount = notifications.where(_isOrderNotification).length;

    return Scaffold(
      appBar: AppBar(
        title: const Text('الإشعارات'),
        actions: [
          if (state.unreadNotifications > 0)
            TextButton.icon(
              onPressed: () async {
                await state.markAllNotificationsRead();
                if (!context.mounted) return;
                AppFeedback.info(
                  context,
                  'تم تمييز كل الإشعارات كمقروءة',
                );
              },
              icon: const Icon(Icons.done_all_rounded, size: 17),
              label: const Text('تمييز الكل',
                  style: TextStyle(fontSize: 11.5)),
              style: TextButton.styleFrom(
                padding: const EdgeInsets.symmetric(horizontal: 8),
              ),
            ),
          const SizedBox(width: 6),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: () => context.read<AppState>().refreshAll(),
        child: notifications.isEmpty
            ? LayoutBuilder(
                builder: (context, constraints) => SingleChildScrollView(
                  physics: const AlwaysScrollableScrollPhysics(),
                  child: SizedBox(
                    height: constraints.maxHeight,
                    child: const EmptyState(
                      icon: Icons.notifications_none_rounded,
                      title: 'لا توجد إشعارات',
                      subtitle:
                          'ستظهر هنا تحديثات طلباتك وتذكيرات الأدوية والعروض.',
                    ),
                  ),
                ),
              )
            : ListView(
                padding: const EdgeInsets.fromLTRB(18, 4, 18, 26),
                physics: const AlwaysScrollableScrollPhysics(),
                children: [
                  _NotificationsHero(
                    notifications: notifications,
                    unread: state.unreadNotifications,
                    liveConnected: state.liveConnected,
                  ),
                  const SizedBox(height: 14),
                  _FilterBar(
                    current: _filter,
                    allCount: notifications.length,
                    unreadCount: state.unreadNotifications,
                    orderCount: orderCount,
                    onChanged: (value) => setState(() => _filter = value),
                  ),
                  const SizedBox(height: 12),
                  if (filtered.isEmpty)
                    _FilterEmpty(
                      onShowAll: () =>
                          setState(() => _filter = _NotificationFilter.all),
                    )
                  else
                    for (var i = 0; i < filtered.length; i++) ...[
                      _NotificationCard(
                        notification: filtered[i],
                        onTap: () =>
                            _openDetail(context, state, filtered[i]),
                      ),
                      if (i != filtered.length - 1)
                        const SizedBox(height: 10),
                    ],
                ],
              ),
      ),
    );
  }

  Future<void> _openDetail(
    BuildContext context,
    AppState state,
    AppNotification notification,
  ) async {
    await state.markNotificationRead(notification);
    if (!context.mounted) return;

    final color = _colorFor(notification.title);
    final icon = _iconFor(notification.title);

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(26)),
      ),
      builder: (sheetContext) => SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(22, 12, 22, 26),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(
                  width: 42,
                  height: 4,
                  decoration: BoxDecoration(
                    color: AppColors.line,
                    borderRadius: BorderRadius.circular(99),
                  ),
                ),
              ),
              const SizedBox(height: 18),
              Row(
                children: [
                  Container(
                    width: 48,
                    height: 48,
                    decoration: BoxDecoration(
                      color: color.withOpacity(0.12),
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: Icon(icon, color: color, size: 23),
                  ),
                  const SizedBox(width: 11),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(notification.title,
                            style: const TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.w700,
                                color: AppColors.ink)),
                        const SizedBox(height: 3),
                        Row(
                          children: [
                            const Icon(Icons.schedule_rounded,
                                size: 12, color: AppColors.grayLight),
                            const SizedBox(width: 4),
                            Text(_timeAgo(notification.createdAt),
                                style: const TextStyle(
                                    fontSize: 10.5,
                                    color: AppColors.grayLight)),
                          ],
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: AppColors.bg,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: AppColors.line),
                ),
                child: Text(
                  notification.body,
                  style: const TextStyle(
                      fontSize: 13, height: 1.8, color: AppColors.gray),
                ),
              ),
              const SizedBox(height: 18),
              PrimaryButton(
                label: 'تم',
                onPressed: () => Navigator.of(sheetContext).pop(),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _NotificationsHero extends StatelessWidget {
  final List<AppNotification> notifications;
  final int unread;
  final bool liveConnected;

  const _NotificationsHero({
    required this.notifications,
    required this.unread,
    required this.liveConnected,
  });

  @override
  Widget build(BuildContext context) {
    final latest = notifications.first;
    final color = _colorFor(latest.title);
    final icon = _iconFor(latest.title);

    return Container(
      padding: const EdgeInsets.all(16),
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        gradient: AppGradients.night,
        borderRadius: BorderRadius.circular(22),
        boxShadow: AppShadows.floating,
      ),
      child: Stack(
        children: [
          Positioned(
            top: -54,
            left: -34,
            child: GlowOrb(size: 150, opacity: 0.08),
          ),
          Positioned(
            bottom: -62,
            right: -28,
            child: GlowOrb(
              size: 145,
              color: AppColors.gold,
              opacity: 0.13,
            ),
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    width: 44,
                    height: 44,
                    decoration: BoxDecoration(
                      color: Colors.white.withOpacity(0.12),
                      borderRadius: BorderRadius.circular(13),
                      border: Border.all(
                          color: Colors.white.withOpacity(0.16)),
                    ),
                    child: const Icon(Icons.notifications_active_rounded,
                        color: Colors.white, size: 22),
                  ),
                  const SizedBox(width: 11),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'مركز التحديثات',
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 16,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          unread > 0
                              ? '$unread إشعار غير مقروء'
                              : 'كل إشعاراتك مقروءة',
                          style: TextStyle(
                            color: Colors.white.withOpacity(0.70),
                            fontSize: 11.5,
                          ),
                        ),
                      ],
                    ),
                  ),
                  if (liveConnected)
                    const LiveBadge()
                  else
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 9, vertical: 5),
                      decoration: BoxDecoration(
                        color: Colors.white.withOpacity(0.11),
                        borderRadius: BorderRadius.circular(99),
                        border: Border.all(
                            color: Colors.white.withOpacity(0.14)),
                      ),
                      child: const Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(Icons.cloud_off_rounded,
                              size: 13, color: AppColors.goldLight),
                          SizedBox(width: 4),
                          Text(
                            'غير متصل',
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: 10.5,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ],
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 14),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 11, vertical: 9),
                decoration: BoxDecoration(
                  color: Colors.white.withOpacity(0.09),
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(
                      color: Colors.white.withOpacity(0.12)),
                ),
                child: Row(
                  children: [
                    Icon(icon, size: 16, color: color),
                    const SizedBox(width: 7),
                    Expanded(
                      child: Text(
                        latest.title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Text(
                      _timeAgo(latest.createdAt),
                      style: TextStyle(
                        color: Colors.white.withOpacity(0.55),
                        fontSize: 10,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _FilterBar extends StatelessWidget {
  final _NotificationFilter current;
  final int allCount;
  final int unreadCount;
  final int orderCount;
  final ValueChanged<_NotificationFilter> onChanged;

  const _FilterBar({
    required this.current,
    required this.allCount,
    required this.unreadCount,
    required this.orderCount,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: [
          _FilterChip(
            label: 'الكل',
            count: allCount,
            selected: current == _NotificationFilter.all,
            onTap: () => onChanged(_NotificationFilter.all),
          ),
          const SizedBox(width: 8),
          _FilterChip(
            label: 'غير مقروء',
            count: unreadCount,
            selected: current == _NotificationFilter.unread,
            onTap: () => onChanged(_NotificationFilter.unread),
          ),
          const SizedBox(width: 8),
          _FilterChip(
            label: 'الطلبات',
            count: orderCount,
            selected: current == _NotificationFilter.orders,
            onTap: () => onChanged(_NotificationFilter.orders),
          ),
        ],
      ),
    );
  }
}

class _FilterChip extends StatelessWidget {
  final String label;
  final int count;
  final bool selected;
  final VoidCallback onTap;

  const _FilterChip({
    required this.label,
    required this.count,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: selected ? AppColors.primary : Colors.white,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(99),
        side: BorderSide(
          color: selected ? AppColors.primary : AppColors.line,
        ),
      ),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(99),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                label,
                style: TextStyle(
                  fontSize: 11.5,
                  fontWeight: selected ? FontWeight.w700 : FontWeight.w600,
                  color: selected ? Colors.white : AppColors.gray,
                ),
              ),
              if (count > 0) ...[
                const SizedBox(width: 5),
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 5, vertical: 1),
                  decoration: BoxDecoration(
                    color: selected
                        ? Colors.white.withOpacity(0.18)
                        : AppColors.ice,
                    borderRadius: BorderRadius.circular(99),
                  ),
                  child: Text(
                    '$count',
                    style: TextStyle(
                      fontSize: 9.5,
                      fontWeight: FontWeight.w700,
                      color: selected
                          ? Colors.white
                          : AppColors.primaryDark,
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _FilterEmpty extends StatelessWidget {
  final VoidCallback onShowAll;

  const _FilterEmpty({required this.onShowAll});

  @override
  Widget build(BuildContext context) {
    return AppCard(
      padding: const EdgeInsets.fromLTRB(20, 26, 20, 20),
      child: Column(
        children: [
          Container(
            width: 62,
            height: 62,
            decoration: const BoxDecoration(
              color: AppColors.ice,
              shape: BoxShape.circle,
            ),
            child: const Icon(Icons.filter_alt_off_rounded,
                color: AppColors.primary, size: 28),
          ),
          const SizedBox(height: 12),
          const Text(
            'لا توجد إشعارات في هذا التصنيف',
            textAlign: TextAlign.center,
            style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w700,
                color: AppColors.ink),
          ),
          const SizedBox(height: 4),
          const Text(
            'جرّب تصنيفاً آخر أو اعرض كل الإشعارات.',
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 11.5, color: AppColors.gray),
          ),
          const SizedBox(height: 6),
          TextButton(
            onPressed: onShowAll,
            child: const Text('عرض كل الإشعارات',
                style: TextStyle(fontSize: 11.5)),
          ),
        ],
      ),
    );
  }
}

class _NotificationCard extends StatelessWidget {
  final AppNotification notification;
  final VoidCallback onTap;

  const _NotificationCard({
    required this.notification,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final icon = _iconFor(notification.title);
    final color = _colorFor(notification.title);
    final unread = !notification.isRead;

    return AppCard(
      padding: const EdgeInsets.all(13),
      color: unread ? const Color(0xFFF3F9FF) : Colors.white,
      border: BorderSide(
          color: unread ? AppColors.iceDeep : AppColors.line),
      onTap: onTap,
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
                      child: Text(
                        notification.title,
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight:
                              unread ? FontWeight.w700 : FontWeight.w600,
                          color: AppColors.ink,
                        ),
                      ),
                    ),
                    if (unread)
                      Container(
                        width: 8,
                        height: 8,
                        decoration: const BoxDecoration(
                          color: AppColors.coral,
                          shape: BoxShape.circle,
                        ),
                      )
                    else
                      const Icon(Icons.arrow_back_ios_new_rounded,
                          size: 11, color: AppColors.grayLight),
                  ],
                ),
                const SizedBox(height: 4),
                Text(
                  notification.body,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                      fontSize: 11.5,
                      height: 1.55,
                      color: AppColors.gray),
                ),
                const SizedBox(height: 5),
                Row(
                  children: [
                    const Icon(Icons.schedule_rounded,
                        size: 11, color: AppColors.grayLight),
                    const SizedBox(width: 3),
                    Text(
                      _timeAgo(notification.createdAt),
                      style: const TextStyle(
                          fontSize: 9.5, color: AppColors.grayLight),
                    ),
                    if (unread) ...[
                      const SizedBox(width: 6),
                      const Pill(
                        text: 'جديد',
                        color: AppColors.coralText,
                        background: AppColors.coralSoft,
                      ),
                    ],
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
