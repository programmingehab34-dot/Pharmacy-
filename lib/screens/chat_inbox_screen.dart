import 'dart:async';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../core/app_theme.dart';
import '../models/chat_models.dart';
import '../state/app_state.dart';
import '../widgets/app_feedback.dart';
import '../widgets/app_widgets.dart';
import 'pharmacist_chat_screen.dart';

/// صندوق محادثات موحّد:
/// - للعميل: محادثات الصيدلاني.
/// - للصيدلاني/المدير: صندوق محادثات المرضى.
class ChatInboxScreen extends StatefulWidget {
  const ChatInboxScreen({super.key, required this.asPharmacist});

  final bool asPharmacist;

  @override
  State<ChatInboxScreen> createState() => _ChatInboxScreenState();
}

class _ChatInboxScreenState extends State<ChatInboxScreen> {
  final _searchController = TextEditingController();
  final List<ChatConversation> _conversations = [];
  bool _loading = true;
  bool _creating = false;
  bool _pharmacistOnline = false;
  String? _error;
  String _filter = 'all';
  Timer? _reloadTimer;
  RealtimeChannel? _channel;
  RealtimeChannel? _presenceChannel;

  SupabaseClient? get _client {
    try {
      return Supabase.instance.client;
    } catch (_) {
      return null;
    }
  }

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      await _load();
      _subscribe();
    });
  }

  @override
  void dispose() {
    _reloadTimer?.cancel();
    _searchController.dispose();
    _removeChannels();
    super.dispose();
  }

  void _removeChannels() {
    final client = _client;
    final channel = _channel;
    final presence = _presenceChannel;
    _channel = null;
    _presenceChannel = null;
    if (client == null) return;
    if (channel != null) unawaited(client.removeChannel(channel));
    if (presence != null) unawaited(client.removeChannel(presence));
  }

  Future<void> _load() async {
    final state = context.read<AppState>();
    final rows = await state.getChatConversations();
    final list = rows.map(ChatConversation.fromMap).toList()
      ..sort((a, b) => b.lastActivity.compareTo(a.lastActivity));
    if (!mounted) return;
    setState(() {
      _conversations
        ..clear()
        ..addAll(list);
      _loading = false;
      _error = list.isEmpty ? state.lastError : null;
    });
  }

  void _subscribe() {
    final state = context.read<AppState>();
    final user = state.user;
    final client = _client;
    if (client == null || user?.id == null) return;
    final unique = DateTime.now().microsecondsSinceEpoch;
    final channel = client.channel(
      'chat-inbox-${widget.asPharmacist ? 'admin' : 'customer'}-'
      '${user!.id}-$unique',
    );

    channel.onPostgresChanges(
      event: PostgresChangeEvent.all,
      schema: 'public',
      table: 'consultations',
      filter: widget.asPharmacist
          ? null
          : PostgresChangeFilter(
              type: PostgresChangeFilterType.eq,
              column: 'user_id',
              value: user.id!,
            ),
      callback: (_) => _scheduleReload(),
    );
    channel.subscribe((status, error) {
      if (error != null) {
        debugPrint('Chat inbox realtime error: $error');
      }
    });
    _channel = channel;

    final presence = client.channel('pharmacy-presence');
    presence.onPresenceSync((_) => _refreshPresence(presence));
    presence.subscribe((status, error) async {
      if (error != null) {
        debugPrint('Chat presence error: $error');
      }
      if (status == RealtimeSubscribeStatus.subscribed) {
        await presence.track({
          'role': widget.asPharmacist ? 'pharmacist' : 'customer',
          'profile_id': user.id,
          'at': DateTime.now().toIso8601String(),
        });
        _refreshPresence(presence);
      }
    });
    _presenceChannel = presence;
  }

  void _refreshPresence(RealtimeChannel channel) {
    var online = false;
    for (final entry in channel.presenceState()) {
      for (final presence in entry.presences) {
        if (chatText(presence.payload['role']) == 'pharmacist') {
          online = true;
          break;
        }
      }
      if (online) break;
    }
    if (mounted && online != _pharmacistOnline) {
      setState(() => _pharmacistOnline = online);
    }
  }

  void _scheduleReload() {
    _reloadTimer?.cancel();
    _reloadTimer = Timer(const Duration(milliseconds: 260), () {
      if (mounted) unawaited(_load());
    });
  }

  Future<void> _newChat() async {
    if (_creating) return;
    final state = context.read<AppState>();
    setState(() => _creating = true);
    final id = await state.createChatConversation();
    if (!mounted) return;
    setState(() => _creating = false);
    if (id == null) {
      AppFeedback.error(
        context,
        state.lastError ?? 'تعذر بدء المحادثة، حاول مرة أخرى',
      );
      return;
    }
    await _load();
    if (!mounted) return;
    ChatConversation? created;
    for (final item in _conversations) {
      if (item.id == id) {
        created = item;
        break;
      }
    }
    if (created != null) {
      await _open(created);
    }
  }

  Future<void> _open(ChatConversation conversation) async {
    await Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => PharmacistChatScreen(
          consultationId: conversation.id,
          asPharmacist: widget.asPharmacist,
          otherName: conversation.displayName(
            asPharmacist: widget.asPharmacist,
          ),
        ),
      ),
    );
    if (mounted) await _load();
  }

  List<ChatConversation> get _filtered {
    final query = _searchController.text.trim().toLowerCase();
    return _conversations.where((conversation) {
      final unread =
          conversation.unreadFor(asPharmacist: widget.asPharmacist);
      final matchesFilter = switch (_filter) {
        'unread' => unread > 0,
        'waiting' => conversation.waitingForPharmacist,
        'closed' => conversation.isClosed,
        _ => true,
      };
      if (!matchesFilter) return false;
      if (query.isEmpty) return true;
      final name = conversation
          .displayName(asPharmacist: widget.asPharmacist)
          .toLowerCase();
      return name.contains(query) ||
          conversation.preview.toLowerCase().contains(query) ||
          conversation.userEmail.toLowerCase().contains(query) ||
          conversation.userPhone.contains(query);
    }).toList();
  }

  int get _unreadTotal => _conversations.fold(
        0,
        (sum, item) =>
            sum + item.unreadFor(asPharmacist: widget.asPharmacist),
      );

  int get _waitingTotal =>
      _conversations.where((item) => item.waitingForPharmacist).length;

  @override
  Widget build(BuildContext context) {
    final state = context.watch<AppState>();
    if (widget.asPharmacist && !state.isAdmin) {
      return Scaffold(
        appBar: AppBar(title: const Text('محادثات الصيدلاني')),
        body: const EmptyState(
          icon: Icons.lock_outline_rounded,
          title: 'صلاحية غير كافية',
          subtitle: 'هذه الصفحة مخصصة لحساب الصيدلاني في لوحة التحكم.',
        ),
      );
    }

    final filtered = _filtered;
    return Scaffold(
      appBar: AppBar(
        title: Text(
          widget.asPharmacist
              ? 'محادثات الصيدلاني'
              : 'محادثات الصيدلاني',
        ),
        actions: [
          IconButton(
            tooltip: 'تحديث المحادثات',
            onPressed: _load,
            icon: const Icon(Icons.refresh_rounded),
          ),
          const SizedBox(width: 4),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: _load,
        color: AppColors.primary,
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.fromLTRB(18, 4, 18, 26),
          children: [
            _InboxHero(
              asPharmacist: widget.asPharmacist,
              online: _pharmacistOnline,
              unread: _unreadTotal,
              waiting: _waitingTotal,
              creating: _creating,
              onNewChat: _newChat,
            ),
            const SizedBox(height: 14),
            AppSearchField(
              controller: _searchController,
              hint: widget.asPharmacist
                  ? 'ابحث باسم المريض أو آخر رسالة...'
                  : 'ابحث في محادثاتك...',
              onChanged: (_) => setState(() {}),
            ),
            const SizedBox(height: 11),
            SizedBox(
              height: 38,
              child: ListView(
                scrollDirection: Axis.horizontal,
                children: [
                  _filterChip('all', 'الكل'),
                  _filterChip('unread', 'غير مقروء'),
                  _filterChip('waiting', 'بانتظار الرد'),
                  _filterChip('closed', 'مغلقة'),
                ],
              ),
            ),
            const SizedBox(height: 14),
            if (_error != null)
              Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: AppCard(
                  color: AppColors.dangerSoft,
                  border: const BorderSide(color: AppColors.dangerSoft),
                  child: Row(
                    children: [
                      const Icon(Icons.error_outline_rounded,
                          size: 19, color: AppColors.danger),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          _error!,
                          style: const TextStyle(
                              fontSize: 11.5, color: AppColors.danger),
                        ),
                      ),
                      TextButton(
                        onPressed: _load,
                        child: const Text('تحديث'),
                      ),
                    ],
                  ),
                ),
              ),
            if (_loading)
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 40),
                child: Center(child: CircularProgressIndicator()),
              )
            else if (filtered.isEmpty)
              EmptyState(
                icon: Icons.forum_outlined,
                title: widget.asPharmacist
                    ? 'لا توجد محادثات بعد'
                    : 'محادثاتك مع الصيدلاني',
                subtitle: widget.asPharmacist
                    ? 'ستظهر هنا محادثات المرضى فور إرسالها من التطبيق.'
                    : 'ابدأ محادثة جديدة واسأل الصيدلاني عن دوائك أو جرعته.',
                actionText: widget.asPharmacist ? null : 'بدء محادثة',
                onAction: widget.asPharmacist ? null : _newChat,
              )
            else
              ...filtered.map(
                (conversation) => Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: _ConversationCard(
                    conversation: conversation,
                    asPharmacist: widget.asPharmacist,
                    onTap: () => _open(conversation),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _filterChip(String value, String label) {
    final selected = _filter == value;
    return Padding(
      padding: const EdgeInsets.only(left: 7),
      child: ChoiceChip(
        label: Text(label),
        selected: selected,
        onSelected: (_) => setState(() => _filter = value),
        showCheckmark: false,
        labelStyle: TextStyle(
          fontSize: 11.5,
          fontWeight: FontWeight.w600,
          color: selected ? Colors.white : AppColors.ink,
        ),
        selectedColor: AppColors.primary,
      ),
    );
  }
}

class _InboxHero extends StatelessWidget {
  const _InboxHero({
    required this.asPharmacist,
    required this.online,
    required this.unread,
    required this.waiting,
    required this.creating,
    required this.onNewChat,
  });

  final bool asPharmacist;
  final bool online;
  final int unread;
  final int waiting;
  final bool creating;
  final VoidCallback onNewChat;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(22),
        gradient: const LinearGradient(
          begin: Alignment.topRight,
          end: Alignment.bottomLeft,
          colors: [AppColors.primaryLight, AppColors.primaryDark],
        ),
        boxShadow: AppShadows.primary,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 48,
                height: 48,
                decoration: BoxDecoration(
                  color: Colors.white.withOpacity(0.14),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: const Icon(Icons.forum_rounded,
                    color: Colors.white, size: 25),
              ),
              const SizedBox(width: 11),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      asPharmacist
                          ? 'صندوق محادثات المرضى'
                          : 'محادثة مباشرة مع الصيدلاني',
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Row(
                      children: [
                        Container(
                          width: 7,
                          height: 7,
                          decoration: BoxDecoration(
                            color: asPharmacist || online
                                ? AppColors.mintSoft
                                : Colors.white54,
                            shape: BoxShape.circle,
                          ),
                        ),
                        const SizedBox(width: 5),
                        Text(
                          asPharmacist
                              ? '$unread غير مقروء • $waiting بانتظار الرد'
                              : (online
                                  ? 'الصيدلاني متصل الآن'
                                  : 'سيظهر الرد هنا عند توفر الصيدلاني'),
                          style: const TextStyle(
                            color: Colors.white70,
                            fontSize: 10.5,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              Expanded(
                child: Text(
                  asPharmacist
                      ? 'كل استفسارات المرضى وردودهم في مكان واحد، مع تحديث فوري.'
                      : 'أرسل نصاً أو صورة أو تسجيلاً صوتياً، وسيصلك الرد داخل نفس المحادثة.',
                  style: const TextStyle(
                    color: Colors.white70,
                    fontSize: 11,
                    height: 1.55,
                  ),
                ),
              ),
              if (!asPharmacist) ...[
                const SizedBox(width: 10),
                FilledButton.icon(
                  onPressed: creating ? null : onNewChat,
                  icon: creating
                      ? const SizedBox(
                          width: 15,
                          height: 15,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: AppColors.primaryDark,
                          ),
                        )
                      : const Icon(Icons.add_comment_rounded, size: 16),
                  label: const Text('محادثة جديدة'),
                  style: FilledButton.styleFrom(
                    backgroundColor: Colors.white,
                    foregroundColor: AppColors.primaryDark,
                    minimumSize: const Size(0, 40),
                    padding: const EdgeInsets.symmetric(horizontal: 12),
                    textStyle: const TextStyle(
                        fontSize: 11, fontWeight: FontWeight.w700),
                  ),
                ),
              ],
            ],
          ),
        ],
      ),
    );
  }
}

class _ConversationCard extends StatelessWidget {
  const _ConversationCard({
    required this.conversation,
    required this.asPharmacist,
    required this.onTap,
  });

  final ChatConversation conversation;
  final bool asPharmacist;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final unread = conversation.unreadFor(asPharmacist: asPharmacist);
    final name = conversation.displayName(asPharmacist: asPharmacist);
    final statusText = conversation.isClosed
        ? 'مغلقة'
        : conversation.waitingForPharmacist
            ? (asPharmacist ? 'بانتظار ردك' : 'بانتظار رد الصيدلاني')
            : null;

    return AppCard(
      onTap: onTap,
      padding: const EdgeInsets.all(13),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          AppAvatar(name: name, size: 48),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 13.5,
                          fontWeight: FontWeight.w700,
                          color: AppColors.ink,
                        ),
                      ),
                    ),
                    const SizedBox(width: 6),
                    Text(
                      chatRelativeTime(conversation.lastActivity),
                      style: const TextStyle(
                        fontSize: 9.5,
                        color: AppColors.grayLight,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        conversation.preview,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 11.5,
                          color: unread > 0
                              ? AppColors.ink
                              : AppColors.gray,
                          fontWeight: unread > 0
                              ? FontWeight.w600
                              : FontWeight.w400,
                        ),
                      ),
                    ),
                    if (unread > 0) ...[
                      const SizedBox(width: 8),
                      Container(
                        constraints: const BoxConstraints(minWidth: 20),
                        padding: const EdgeInsets.symmetric(
                            horizontal: 6, vertical: 2),
                        decoration: BoxDecoration(
                          color: AppColors.primary,
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Text(
                          unread > 99 ? '99+' : '$unread',
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 9.5,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
                if (statusText != null) ...[
                  const SizedBox(height: 7),
                  Row(
                    children: [
                      Pill(
                        text: statusText,
                        color: conversation.isClosed
                            ? AppColors.gray
                            : AppColors.warningText,
                        background: conversation.isClosed
                            ? AppColors.bg
                            : AppColors.warningSoft,
                      ),
                      if (conversation.isClosed) ...[
                        const SizedBox(width: 6),
                        const Text(
                          'يمكنك بدء محادثة جديدة',
                          style: TextStyle(
                              fontSize: 9, color: AppColors.grayLight),
                        ),
                      ],
                    ],
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

