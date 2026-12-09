import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../core/app_theme.dart';
import '../state/app_state.dart';
import '../widgets/app_widgets.dart';
import 'consult_setup_screen.dart';

class PharmacistChatScreen extends StatefulWidget {
  const PharmacistChatScreen({
    super.key,
    this.doctorName = 'فريق صيدليات العلا',
    this.consultationId,
    this.asPharmacist = false,
  });

  final String doctorName;
  final int? consultationId;
  final bool asPharmacist;

  @override
  State<PharmacistChatScreen> createState() => _PharmacistChatScreenState();
}

class _PharmacistChatScreenState extends State<PharmacistChatScreen> {
  final _controller = TextEditingController();
  final _scrollController = ScrollController();
  final List<_Message> _messages = [];
  bool _loading = true;

  static const _quickReplies = [
    'ما هي جرعة الدواء؟',
    'هل يتعارض مع أدوية أخرى؟',
    'هل هذا الدواء آمن للحامل؟',
    'أعاني من صداع متكرر',
  ];

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _loadMessages());
  }

  Future<void> _loadMessages() async {
    final id = widget.consultationId;
    if (id == null) {
      if (mounted) setState(() => _loading = false);
      return;
    }
    final rows = await context.read<AppState>().getConsultationMessages(id);
    if (!mounted) return;
    final mine = widget.asPharmacist ? 'pharmacist' : 'user';
    setState(() {
      _messages
        ..clear()
        ..addAll(rows.map((row) {
          final sender = (row['sender'] ?? 'user').toString();
          return _Message(
            text: (row['body'] ?? '').toString(),
            isMe: sender == mine,
            time: DateTime.tryParse((row['created_at'] ?? '').toString()) ??
                DateTime.now(),
          );
        }));
      _loading = false;
    });
    _scrollToBottom();
  }

  @override
  void dispose() {
    _controller.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        titleSpacing: 0,
        title: Row(
          children: [
            AppAvatar(name: widget.doctorName, size: 38),
            const SizedBox(width: 9),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(widget.doctorName,
                    style: const TextStyle(
                        fontSize: 14, fontWeight: FontWeight.w700)),
                const Row(
                  children: [
                    Icon(Icons.verified_outlined,
                        size: 11, color: AppColors.grayLight),
                    SizedBox(width: 4),
                    Text('مراسلة عبر التطبيق',
                        style: TextStyle(
                            fontSize: 10, color: AppColors.grayLight)),
                  ],
                ),
              ],
            ),
          ],
        ),
        actions: [
          if (widget.consultationId != null)
            IconButton(
              tooltip: 'تحديث الرسائل',
              onPressed: _loadMessages,
              icon: const Icon(Icons.refresh_rounded),
            ),
        ],
      ),
      body: Column(
        children: [
          Expanded(
            child: widget.consultationId == null
                ? EmptyState(
                    icon: Icons.forum_outlined,
                    title: 'ابدأ استشارة جديدة',
                    subtitle:
                        'اختر نوع الاستشارة واكتب حالتك، وسيتابع معك صيدلاني مختص.',
                    actionText: 'حجز استشارة',
                    onAction: () => Navigator.of(context).push(
                      MaterialPageRoute(
                          builder: (_) => const ConsultSetupScreen()),
                    ),
                  )
                : _loading
                    ? const Center(child: CircularProgressIndicator())
                    : _messages.isEmpty
                        ? const EmptyState(
                            icon: Icons.chat_bubble_outline_rounded,
                            title: 'لا توجد رسائل بعد',
                            subtitle:
                                'اكتب رسالتك الأولى وسيصل تنبيه للصيدلاني.',
                          )
                        : ListView.builder(
                            controller: _scrollController,
                            padding:
                                const EdgeInsets.fromLTRB(16, 14, 16, 10),
                            itemCount: _messages.length,
                            itemBuilder: (context, index) {
                              return _MessageBubble(
                                  message: _messages[index]);
                            },
                          ),
          ),
          Container(
            padding: const EdgeInsets.fromLTRB(14, 8, 14, 8),
            decoration: const BoxDecoration(
              color: Colors.white,
              border: Border(top: BorderSide(color: AppColors.line)),
            ),
            child: Column(
              children: [
                SizedBox(
                  height: 34,
                  child: ListView.separated(
                    scrollDirection: Axis.horizontal,
                    itemCount: _quickReplies.length,
                    separatorBuilder: (_, __) => const SizedBox(width: 6),
                    itemBuilder: (context, index) => ActionChip(
                      label: Text(_quickReplies[index],
                          style: const TextStyle(fontSize: 10.5)),
                      onPressed: () => _send(_quickReplies[index]),
                      padding: const EdgeInsets.symmetric(horizontal: 8),
                      visualDensity: VisualDensity.compact,
                    ),
                  ),
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: _controller,
                        minLines: 1,
                        maxLines: 4,
                        textInputAction: TextInputAction.send,
                        onSubmitted: _send,
                        decoration: InputDecoration(
                          hintText: 'اكتب رسالتك...',
                          isDense: true,
                          contentPadding: const EdgeInsets.symmetric(
                              horizontal: 14, vertical: 12),
                          prefixIcon: const Icon(Icons.attach_file_rounded,
                              size: 19),
                          fillColor: AppColors.bg,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    InkWell(
                      onTap: () => _send(_controller.text),
                      borderRadius: BorderRadius.circular(13),
                      child: Container(
                        width: 46,
                        height: 46,
                        decoration: BoxDecoration(
                          color: AppColors.primary,
                          borderRadius: BorderRadius.circular(13),
                        ),
                        child: const Icon(Icons.send_rounded,
                            color: Colors.white, size: 21),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _send(String text) async {
    final value = text.trim();
    if (value.isEmpty) return;
    final id = widget.consultationId;
    if (id == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('ابدأ استشارة أولاً لتتمكن من المراسلة')),
      );
      return;
    }
    _controller.clear();
    final ok = await context.read<AppState>().sendConsultationMessage(
          consultationId: id,
          body: value,
        );
    if (!mounted) return;
    if (!ok) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('تعذر إرسال الرسالة، حاول مرة أخرى')),
      );
      return;
    }
    setState(() {
      _messages.add(_Message(text: value, isMe: true, time: DateTime.now()));
    });
    _scrollToBottom();
  }

  void _scrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!_scrollController.hasClients) return;
      _scrollController.animateTo(
        _scrollController.position.maxScrollExtent + 90,
        duration: const Duration(milliseconds: 300),
        curve: Curves.easeOut,
      );
    });
  }
}

class _Message {
  final String text;
  final bool isMe;
  final DateTime time;

  _Message({required this.text, required this.isMe, required this.time});
}

class _MessageBubble extends StatelessWidget {
  final _Message message;

  const _MessageBubble({required this.message});

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment:
          message.isMe ? Alignment.centerLeft : Alignment.centerRight,
      child: Container(
        constraints: BoxConstraints(
            maxWidth: MediaQuery.of(context).size.width * 0.78),
        margin: const EdgeInsets.only(bottom: 9),
        padding: const EdgeInsets.fromLTRB(13, 10, 13, 8),
        decoration: BoxDecoration(
          color: message.isMe ? AppColors.primary : Colors.white,
          borderRadius: BorderRadius.only(
            topRight: const Radius.circular(15),
            topLeft: const Radius.circular(15),
            bottomRight: Radius.circular(message.isMe ? 15 : 3),
            bottomLeft: Radius.circular(message.isMe ? 3 : 15),
          ),
          border: message.isMe
              ? null
              : Border.all(color: AppColors.line),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              message.text,
              style: TextStyle(
                fontSize: 12.5,
                height: 1.65,
                color: message.isMe ? Colors.white : AppColors.ink,
              ),
            ),
            const SizedBox(height: 4),
            Align(
              alignment: Alignment.centerLeft,
              child: Text(
                formatTime(message.time),
                style: TextStyle(
                  fontSize: 8.5,
                  color: message.isMe
                      ? Colors.white60
                      : AppColors.grayLight,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
