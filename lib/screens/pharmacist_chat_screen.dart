import 'package:flutter/material.dart';

import '../core/app_theme.dart';
import '../widgets/app_widgets.dart';
import 'pharmacist_call_screen.dart';

class PharmacistChatScreen extends StatefulWidget {
  const PharmacistChatScreen({
    super.key,
    this.doctorName = 'د. سارة الحميري',
  });

  final String doctorName;

  @override
  State<PharmacistChatScreen> createState() => _PharmacistChatScreenState();
}

class _PharmacistChatScreenState extends State<PharmacistChatScreen> {
  final _controller = TextEditingController();
  final _scrollController = ScrollController();
  late final List<_Message> _messages;
  bool _typing = false;

  static const _quickReplies = [
    'ما هي جرعة الدواء؟',
    'هل يتعارض مع أدوية أخرى؟',
    'هل هذا الدواء آمن للحامل؟',
    'أعاني من صداع متكرر',
  ];

  @override
  void initState() {
    super.initState();
    _messages = [
      _Message(
        text:
            'أهلاً بك في العلا فارما 👋\nأنا ${widget.doctorName}، كيف يمكنني مساعدتك اليوم؟',
        isMe: false,
        time: DateTime.now(),
      ),
    ];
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
                    Icon(Icons.circle,
                        size: 7, color: AppColors.success),
                    SizedBox(width: 4),
                    Text('متصل الآن',
                        style: TextStyle(
                            fontSize: 10, color: AppColors.success)),
                  ],
                ),
              ],
            ),
          ],
        ),
        actions: [
          IconButton(
            onPressed: () => Navigator.of(context).push(
              MaterialPageRoute(
                  builder: (_) => const PharmacistCallScreen()),
            ),
            icon: const Icon(Icons.call_outlined),
          ),
          const SizedBox(width: 6),
        ],
      ),
      body: Column(
        children: [
          Expanded(
            child: ListView.builder(
              controller: _scrollController,
              padding: const EdgeInsets.fromLTRB(16, 14, 16, 10),
              itemCount: _messages.length + (_typing ? 1 : 0),
              itemBuilder: (context, index) {
                if (_typing && index == _messages.length) {
                  return const _TypingBubble();
                }
                return _MessageBubble(message: _messages[index]);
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

  void _send(String text) {
    final value = text.trim();
    if (value.isEmpty) return;
    _controller.clear();
    setState(() {
      _messages.add(_Message(text: value, isMe: true, time: DateTime.now()));
      _typing = true;
    });
    _scrollToBottom();
    Future.delayed(const Duration(milliseconds: 900), () {
      if (!mounted) return;
      setState(() {
        _typing = false;
        _messages.add(_Message(
          text: _replyFor(value),
          isMe: false,
          time: DateTime.now(),
        ));
      });
      _scrollToBottom();
    });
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

  String _replyFor(String text) {
    if (text.contains('جرعة') || text.contains('كم')) {
      return 'الجرعة المعتادة لهذا الدواء هي قرص واحد كل 8 ساعات بعد الأكل، ولا تتجاوز 3 أقراص في اليوم. هل لديك أي حالة صحية أخرى؟';
    }
    if (text.contains('حامل') || text.contains('حمل')) {
      return 'بعض الأدوية قد لا تكون مناسبة أثناء الحمل. يرجى تزويدي باسم الدواء وعدد الأسابيع، وسأتحقق من سلامته لك.';
    }
    if (text.contains('تفاعل') || text.contains('يتعارض')) {
      return 'أخبرني بأسماء الأدوية التي تتناولها حالياً، وسأراجع التفاعلات المحتملة بينها قبل أن تؤكد الطلب.';
    }
    if (text.contains('صداع')) {
      return 'للصداع البسيط يمكن استخدام بانادول 500 مجم مع الراحة وشرب الماء. إذا استمر الصداع أكثر من 3 أيام أو كان شديداً، يفضل مراجعة الطبيب.';
    }
    if (text.contains('سعر') || text.contains('توصيل')) {
      return 'التوصيل مجاني للطلبات التي تتجاوز 10,000 ر.ي، وداخل المدينة يصل خلال 30 إلى 45 دقيقة.';
    }
    return 'شكراً لتواصلك. سأراجع استفسارك وأعود إليك بالتفاصيل المناسبة. هل تود إضافة أي معلومة أخرى؟';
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

class _TypingBubble extends StatelessWidget {
  const _TypingBubble();

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: Alignment.centerRight,
      child: Container(
        margin: const EdgeInsets.only(bottom: 9),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(15),
          border: Border.all(color: AppColors.line),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: const [
            SizedBox(
              width: 12,
              height: 12,
              child: CircularProgressIndicator(strokeWidth: 1.6),
            ),
            SizedBox(width: 8),
            Text('يكتب الآن...',
                style:
                    TextStyle(fontSize: 10.5, color: AppColors.gray)),
          ],
        ),
      ),
    );
  }
}
