import 'dart:async';
import 'dart:io';

import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:path_provider/path_provider.dart';
import 'package:provider/provider.dart';
import 'package:record/record.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../core/app_theme.dart';
import '../models/chat_models.dart';
import '../state/app_state.dart';
import '../widgets/app_feedback.dart';
import '../widgets/app_widgets.dart';

/// محادثة صيدلانية مباشرة:
/// نص + صور + رسائل صوتية + إشعارات قراءة + مؤشر كتابة + تحديث فوري.
class PharmacistChatScreen extends StatefulWidget {
  const PharmacistChatScreen({
    super.key,
    this.consultationId,
    this.asPharmacist = false,
    this.otherName = 'فريق صيدليات العلا',
  });

  final int? consultationId;
  final bool asPharmacist;
  final String otherName;

  @override
  State<PharmacistChatScreen> createState() => _PharmacistChatScreenState();
}

class _PharmacistChatScreenState extends State<PharmacistChatScreen> {
  final _input = TextEditingController();
  final _scroll = ScrollController();
  final _recorder = AudioRecorder();
  final _player = AudioPlayer();

  final List<ChatMessage> _messages = [];
  final Map<String, String> _mediaUrls = {};

  bool _loading = true;
  bool _sending = false;
  bool _hasMore = false;
  bool _loadingOlder = false;
  bool _loadedOlder = false;
  String? _pendingTextClientId;

  static const int _messagePageSize = 200;
  bool _uploading = false;
  bool _recording = false;
  bool _playing = false;
  bool _playLoading = false;
  bool _playReady = false;
  bool _otherTyping = false;
  int? _playingMessageId;
  String? _playError;
  String? _error;

  Duration _recordDuration = Duration.zero;
  Duration _playPosition = Duration.zero;
  Duration _playTotal = Duration.zero;
  Timer? _recordTimer;
  Timer? _reloadTimer;
  Timer? _typingClearTimer;
  Timer? _typingThrottle;
  final Map<String, DateTime> _mediaUrlCreatedAt = {};

  RealtimeChannel? _messageChannel;
  RealtimeChannel? _typingChannel;
  StreamSubscription<Duration>? _positionSub;
  StreamSubscription<Duration>? _durationSub;
  StreamSubscription<void>? _completeSub;
  StreamSubscription<PlayerState>? _stateSub;

  String get _mySender => widget.asPharmacist ? 'pharmacist' : 'user';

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
    _positionSub = _player.onPositionChanged.listen((position) {
      if (mounted && _playing) setState(() => _playPosition = position);
    });
    _durationSub = _player.onDurationChanged.listen((duration) {
      if (mounted && duration > Duration.zero) {
        setState(() => _playTotal = duration);
      }
    });
    _completeSub = _player.onPlayerComplete.listen((_) {
      if (!mounted) return;
      setState(() {
        _playing = false;
        _playReady = false;
        _playLoading = false;
        _playPosition = Duration.zero;
      });
    });
    _stateSub = _player.onPlayerStateChanged.listen((state) {
      if (!mounted) return;
      if (state == PlayerState.playing) {
        setState(() {
          _playing = true;
          _playLoading = false;
        });
      } else if (state == PlayerState.paused ||
          state == PlayerState.stopped ||
          state == PlayerState.completed) {
        setState(() => _playing = false);
      }
    });

    WidgetsBinding.instance.addPostFrameCallback((_) async {
      await _loadMessages(scrollToEnd: true);
      _subscribe();
    });
  }

  @override
  void dispose() {
    _recordTimer?.cancel();
    _reloadTimer?.cancel();
    _typingClearTimer?.cancel();
    _typingThrottle?.cancel();
    unawaited(_disposeAudio());
    _positionSub?.cancel();
    _durationSub?.cancel();
    _completeSub?.cancel();
    _stateSub?.cancel();
    _removeChannels();
    _input.dispose();
    _scroll.dispose();
    super.dispose();
  }

  Future<void> _disposeAudio() async {
    try {
      await _stopRecording(cancel: true, silent: true);
    } catch (_) {
      // تجاهل أخطاء الإغلاق.
    }
    try {
      await _recorder.dispose();
    } catch (_) {
      // تجاهل أخطاء الإغلاق.
    }
    try {
      await _player.stop();
    } catch (_) {
      // تجاهل أخطاء الإغلاق.
    }
    try {
      await _player.dispose();
    } catch (_) {
      // تجاهل أخطاء الإغلاق.
    }
  }

  void _removeChannels() {
    final client = _client;
    final message = _messageChannel;
    final typing = _typingChannel;
    _messageChannel = null;
    _typingChannel = null;
    if (client == null) return;
    if (message != null) unawaited(client.removeChannel(message));
    if (typing != null) unawaited(client.removeChannel(typing));
  }

  void _subscribe() {
    final client = _client;
    final id = widget.consultationId;
    if (client == null || id == null) return;

    final message = client.channel('chat-messages-$id');
    message.onPostgresChanges(
      event: PostgresChangeEvent.all,
      schema: 'public',
      table: 'consultation_messages',
      filter: PostgresChangeFilter(
        type: PostgresChangeFilterType.eq,
        column: 'consultation_id',
        value: id,
      ),
      callback: (_) => _scheduleReload(),
    );
    message.subscribe((status, error) {
      if (error != null) debugPrint('Chat realtime error: $error');
    });
    _messageChannel = message;

    final typing = client.channel('chat-room-$id');
    typing.onBroadcast(
      event: 'typing',
      callback: (payload) {
        // عميل الويب يرسل البيانات داخل مفتاح payload، وFlutter يرسلها مسطّحة.
        final nested = payload['payload'];
        final data = nested is Map
            ? Map<String, dynamic>.from(nested)
            : payload;
        final sender = chatText(data['sender']);
        if (sender.isEmpty || sender == _mySender) return;
        _markOtherTyping();
      },
    );
    typing.subscribe((status, error) {
      if (error != null) debugPrint('Chat typing error: $error');
    });
    _typingChannel = typing;
  }

  void _scheduleReload() {
    _reloadTimer?.cancel();
    _reloadTimer = Timer(const Duration(milliseconds: 240), () {
      if (mounted) unawaited(_loadMessages(scrollToEnd: true));
    });
  }

  Future<void> _loadMessages({bool scrollToEnd = false}) async {
    final id = widget.consultationId;
    if (id == null) {
      if (mounted) setState(() => _loading = false);
      return;
    }
    try {
      final rows = await context
          .read<AppState>()
          .getChatMessages(id, limit: _messagePageSize);
      if (!mounted) return;
      final messages = rows.map(ChatMessage.fromMap).toList();
      setState(() {
        if (_loadedOlder) {
          // ندمج أحدث الصفحات مع الرسائل الأقدم التي حمّلها المستخدم
          // حتى لا يقفز للأسفل أو يفقدها عند وصول رسالة جديدة.
          final byId = <int, ChatMessage>{
            for (final message in _messages) message.id: message,
          };
          for (final message in messages) {
            byId[message.id] = message;
          }
          final merged = byId.values.toList()
            ..sort((a, b) {
              final byTime = a.createdAt.compareTo(b.createdAt);
              return byTime != 0 ? byTime : a.id.compareTo(b.id);
            });
          _messages
            ..clear()
            ..addAll(merged);
        } else {
          _messages
            ..clear()
            ..addAll(messages);
          _hasMore = rows.length >= _messagePageSize;
        }
        _loading = false;
        _error = null;
      });
      unawaited(_markRead());
      unawaited(_preloadMedia(messages));
      if (scrollToEnd) _scrollToBottom();
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _error = 'تعذر تحميل الرسائل، تحقق من اتصالك';
      });
    }
  }

  Future<void> _loadOlder() async {
    if (_loadingOlder || !_hasMore || _messages.isEmpty) return;
    final id = widget.consultationId;
    if (id == null) return;

    final oldest = _messages.first.createdAt;
    final hadScroll = _scroll.hasClients;
    final previousMax = hadScroll ? _scroll.position.maxScrollExtent : 0.0;
    final previousOffset = hadScroll ? _scroll.position.pixels : 0.0;

    setState(() => _loadingOlder = true);
    try {
      final rows = await context.read<AppState>().getChatMessages(
            id,
            before: oldest,
            limit: _messagePageSize,
          );
      if (!mounted) return;
      final older = rows.map(ChatMessage.fromMap).toList();
      final known = _messages.map((message) => message.id).toSet();
      final unique = older
          .where((message) => !known.contains(message.id))
          .toList();
      setState(() {
        _messages.insertAll(0, unique);
        _loadedOlder = true;
        _hasMore = rows.length >= _messagePageSize;
        _loadingOlder = false;
      });
      unawaited(_preloadMedia(unique));
      if (hadScroll) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (!mounted || !_scroll.hasClients) return;
          final delta = _scroll.position.maxScrollExtent - previousMax;
          final target = (previousOffset + delta).clamp(
            0.0,
            _scroll.position.maxScrollExtent,
          );
          _scroll.jumpTo(target);
        });
      }
    } catch (error) {
      if (!mounted) return;
      setState(() => _loadingOlder = false);
      AppFeedback.error(context, 'تعذر تحميل الرسائل الأقدم');
    }
  }

  Future<void> _markRead() async {
    final id = widget.consultationId;
    if (id == null) return;
    await context.read<AppState>().markChatRead(
          id,
          asPharmacist: widget.asPharmacist,
        );
  }

  Future<void> _preloadMedia(List<ChatMessage> messages) async {
    final state = context.read<AppState>();
    for (final message in messages) {
      final path = message.mediaPath;
      if (!message.hasMedia || path == null || _mediaUrls.containsKey(path)) {
        continue;
      }
      final url = await state.createChatMediaUrl(path);
      if (!mounted) return;
      if (url != null && url.isNotEmpty) {
        setState(() {
          _mediaUrls[path] = url;
          _mediaUrlCreatedAt[path] = DateTime.now();
        });
      }
    }
  }

  Future<void> _sendText() async {
    final value = _input.text.trim();
    if (value.isEmpty || _sending) return;
    final id = widget.consultationId;
    if (id == null) {
      AppFeedback.warning(context, 'اختر محادثة أولاً');
      return;
    }

    setState(() => _sending = true);
    _input.clear();
    final clientId = _pendingTextClientId ??=
        '${DateTime.now().microsecondsSinceEpoch}';
    final ok = await context.read<AppState>().sendChatMessage(
          consultationId: id,
          body: value,
          asPharmacist: widget.asPharmacist,
          clientId: clientId,
        );
    if (!mounted) return;
    setState(() => _sending = false);
    if (!ok) {
      _input.text = value;
      AppFeedback.error(
        context,
        context.read<AppState>().lastError ??
            'تعذر إرسال الرسالة، حاول مرة أخرى',
      );
      return;
    }
    _pendingTextClientId = null;
    _sendTyping(false);
    await _loadMessages(scrollToEnd: true);
  }

  void _sendTyping(bool typing) {
    if (!typing) {
      _typingThrottle?.cancel();
      _typingThrottle = null;
      return;
    }
    final channel = _typingChannel;
    if (channel == null) return;
    if (_typingThrottle?.isActive ?? false) return;
    _typingThrottle = Timer(const Duration(seconds: 2), () {});
    unawaited(() async {
      try {
        await channel.sendBroadcastMessage(
          event: 'typing',
          payload: {
            'sender': _mySender,
            'name': widget.otherName,
            'at': DateTime.now().toIso8601String(),
          },
        );
      } catch (_) {
        // مؤشر الكتابة تحسيني ولا يجب أن يعطّل الإرسال.
      }
    }());
  }

  void _markOtherTyping() {
    _typingClearTimer?.cancel();
    if (!_otherTyping && mounted) setState(() => _otherTyping = true);
    _typingClearTimer = Timer(const Duration(seconds: 3), () {
      if (mounted) setState(() => _otherTyping = false);
    });
  }

  Future<void> _showImageSources() async {
    final source = await showModalBottomSheet<ImageSource>(
      context: context,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
      ),
      builder: (sheetContext) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 10, 16, 16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 42,
                height: 4,
                margin: const EdgeInsets.only(bottom: 12),
                decoration: BoxDecoration(
                  color: AppColors.line,
                  borderRadius: BorderRadius.circular(99),
                ),
              ),
              ListTile(
                leading: const Icon(Icons.photo_camera_rounded,
                    color: AppColors.primary),
                title: const Text('التقاط صورة'),
                subtitle: const Text('فتح الكاميرا وإرسال الصورة مباشرة'),
                onTap: () => Navigator.of(sheetContext).pop(ImageSource.camera),
              ),
              ListTile(
                leading: const Icon(Icons.photo_library_rounded,
                    color: AppColors.primary),
                title: const Text('اختيار من المعرض'),
                subtitle: const Text('إرسال صورة محفوظة في هاتفك'),
                onTap: () => Navigator.of(sheetContext).pop(ImageSource.gallery),
              ),
            ],
          ),
        ),
      ),
    );
    if (source != null) await _pickImage(source);
  }

  Future<void> _pickImage(ImageSource source) async {
    final id = widget.consultationId;
    if (id == null) return;
    try {
      final picked = await ImagePicker().pickImage(
        source: source,
        maxWidth: 2000,
        imageQuality: 82,
      );
      if (picked == null) return;
      final bytes = await picked.readAsBytes();
      if (!mounted) return;
      if (bytes.length > 15 * 1024 * 1024) {
        AppFeedback.warning(context, 'حجم الصورة كبير، اختر صورة أصغر');
        return;
      }
      final mime = (picked.mimeType ?? _guessImageMime(picked.name))
          .replaceFirst('image/jpg', 'image/jpeg');
      setState(() => _uploading = true);
      final ok = await context.read<AppState>().sendChatMedia(
            consultationId: id,
            bytes: bytes,
            fileName: picked.name.isEmpty
                ? 'chat_${DateTime.now().millisecondsSinceEpoch}.jpg'
                : picked.name,
            mimeType: mime,
            kind: 'image',
            asPharmacist: widget.asPharmacist,
          );
      if (!mounted) return;
      setState(() => _uploading = false);
      if (!ok) {
        AppFeedback.error(
          context,
          context.read<AppState>().lastError ?? 'تعذر إرسال الصورة',
        );
        return;
      }
      await _loadMessages(scrollToEnd: true);
    } catch (error) {
      if (!mounted) return;
      setState(() => _uploading = false);
      AppFeedback.error(context, 'تعذر فتح الكاميرا أو المعرض');
    }
  }

  String _guessImageMime(String name) {
    final lower = name.toLowerCase();
    if (lower.endsWith('.png')) return 'image/png';
    if (lower.endsWith('.webp')) return 'image/webp';
    if (lower.endsWith('.gif')) return 'image/gif';
    if (lower.endsWith('.heic') || lower.endsWith('.heif')) {
      return 'image/heic';
    }
    return 'image/jpeg';
  }

  Future<void> _toggleRecording() async {
    if (_recording) {
      await _stopRecording();
    } else {
      await _startRecording();
    }
  }

  static const int _maxVoiceSeconds = 120;

  Future<void> _startRecording() async {
    final id = widget.consultationId;
    if (id == null) return;
    try {
      if (!await _recorder.hasPermission()) {
        if (!mounted) return;
        AppFeedback.warning(context, 'اسمح للتطبيق باستخدام الميكروفون للتسجيل');
        return;
      }
      final directory = await getTemporaryDirectory();
      // WAV/PCM mono هو أكثر الصيغ توافقاً مع مشغّل أندرويد ومتصفحات الويب
      // (AAC داخل MP4 كان يظهر بلا صوت في بعض المتصفحات/الأجهزة).
      final path =
          '${directory.path}/chat_voice_${DateTime.now().millisecondsSinceEpoch}.wav';
      await _recorder.start(
        const RecordConfig(
          encoder: AudioEncoder.wav,
          bitRate: 128000,
          sampleRate: 44100,
          numChannels: 1,
          androidConfig: AndroidRecordConfig(
            // إصلاح محلي: لا تستخدم VOICE_COMMUNICATION الافتراضي.
            audioSource: AndroidAudioSource.mic,
            manageBluetooth: false,
          ),
        ),
        path: path,
      );
      if (!mounted) return;
      setState(() {
        _recording = true;
        _recordDuration = Duration.zero;
      });
      _recordTimer?.cancel();
      _recordTimer = Timer.periodic(const Duration(seconds: 1), (_) {
        if (!mounted) return;
        setState(() =>
            _recordDuration += const Duration(milliseconds: 1000));
        if (_recordDuration.inSeconds >= _maxVoiceSeconds) {
          unawaited(_stopRecording());
        }
      });
    } catch (error) {
      if (!mounted) return;
      AppFeedback.error(context, 'تعذر بدء التسجيل الصوتي');
    }
  }

  Future<void> _stopRecording({
    bool cancel = false,
    bool silent = false,
  }) async {
    if (!_recording) return;
    _recordTimer?.cancel();
    _recordTimer = null;
    String? path;
    try {
      path = await _recorder.stop();
    } catch (_) {
      path = null;
    }
    final duration = _recordDuration;
    if (mounted) {
      setState(() {
        _recording = false;
        _recordDuration = Duration.zero;
      });
    }
    if (path == null) return;
    final file = File(path);
    if (cancel) {
      if (await file.exists()) unawaited(file.delete());
      return;
    }
    final id = widget.consultationId;
    if (id == null) {
      if (await file.exists()) unawaited(file.delete());
      return;
    }
    try {
      final bytes = await file.readAsBytes();
      if (!mounted) return;
      if (bytes.isEmpty) {
        if (await file.exists()) unawaited(file.delete());
        AppFeedback.error(context, 'التسجيل فارغ، حاول مرة أخرى');
        return;
      }
      // حد Bucket هو 15MB؛ نتوقف قبل تجاوزه برسالة واضحة.
      if (bytes.length > 14 * 1024 * 1024) {
        if (await file.exists()) unawaited(file.delete());
        AppFeedback.error(context, 'التسجيل طويل جداً، اجعله أقل من دقيقتين');
        return;
      }
      setState(() => _uploading = true);
      final ok = await context.read<AppState>().sendChatMedia(
            consultationId: id,
            bytes: bytes,
            fileName: path.split('/').last,
            mimeType: 'audio/wav',
            kind: 'audio',
            asPharmacist: widget.asPharmacist,
            durationMs: duration.inMilliseconds,
          );
      if (!mounted) return;
      setState(() => _uploading = false);
      if (!ok) {
        AppFeedback.error(
          context,
          context.read<AppState>().lastError ?? 'تعذر إرسال الرسالة الصوتية',
        );
        return;
      }
      await _loadMessages(scrollToEnd: true);
    } catch (error) {
      if (!mounted) return;
      setState(() => _uploading = false);
      AppFeedback.error(context, 'تعذر إرسال الرسالة الصوتية');
    } finally {
      if (await file.exists()) unawaited(file.delete());
    }
  }

  bool _isMediaUrlFresh(String path) {
    final created = _mediaUrlCreatedAt[path];
    if (created == null) return false;
    return DateTime.now().difference(created).inMinutes < 50;
  }

  Future<String?> _mediaUrlFor(String path, {bool force = false}) async {
    if (!force && _isMediaUrlFresh(path)) return _mediaUrls[path];
    final url = await context.read<AppState>().createChatMediaUrl(path);
    if (url == null || url.isEmpty) return null;
    _mediaUrls[path] = url;
    _mediaUrlCreatedAt[path] = DateTime.now();
    return url;
  }

  Future<void> _toggleAudio(ChatMessage message) async {
    final path = message.mediaPath;
    if (path == null) return;
    if (_playLoading) return;

    final same = _playingMessageId == message.id;

    // إيقاف مؤقت / استكمال نفس التسجيل.
    if (same && _playing) {
      await _player.pause();
      if (!mounted) return;
      setState(() => _playing = false);
      return;
    }
    if (same &&
        _playReady &&
        !_playing &&
        _playPosition > Duration.zero &&
        _playPosition < _playTotal) {
      await _player.resume();
      if (!mounted) return;
      setState(() => _playing = true);
      return;
    }

    await _player.stop();
    if (!mounted) return;
    setState(() {
      _playLoading = true;
      _playReady = false;
      _playError = null;
      _playing = false;
      _playingMessageId = message.id;
      _playPosition = Duration.zero;
      _playTotal = Duration(milliseconds: message.durationMs ?? 0);
    });

    try {
      var url = await _mediaUrlFor(path);
      if (url == null) {
        // رابط موقّع منتهٍ أو غير موجود: أعد إنشاءه مرة واحدة.
        url = await _mediaUrlFor(path, force: true);
      }
      if (url == null) throw StateError('media-url');
      await _player.setSource(UrlSource(url));
      await _player.resume();
      if (!mounted) return;
      setState(() {
        _playLoading = false;
        _playReady = true;
        _playing = true;
      });
    } catch (_) {
      // جرّب رابطاً جديداً مرة واحدة قبل إظهار الخطأ (Signed URL منتهي).
      try {
        final retryUrl = await _mediaUrlFor(path, force: true);
        if (retryUrl == null) throw StateError('media-url');
        await _player.setSource(UrlSource(retryUrl));
        await _player.resume();
        if (!mounted) return;
        setState(() {
          _playLoading = false;
          _playReady = true;
          _playing = true;
          _playError = null;
        });
        return;
      } catch (_) {
        if (!mounted) return;
        setState(() {
          _playLoading = false;
          _playReady = false;
          _playing = false;
          _playError = 'تعذر تشغيل التسجيل الصوتي';
        });
        AppFeedback.error(context, 'تعذر تشغيل التسجيل الصوتي');
      }
    }
  }

  Future<void> _seekAudio(ChatMessage message, Duration position) async {
    if (_playingMessageId != message.id) return;
    final total = _playTotal;
    final target = position < Duration.zero
        ? Duration.zero
        : (total > Duration.zero && position > total ? total : position);
    try {
      await _player.seek(target);
      if (mounted) setState(() => _playPosition = target);
    } catch (_) {
      // السحب أثناء التحميل قد يفشل؛ لا نعطّل المشغل.
    }
  }

  void _scrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!_scroll.hasClients) return;
      _scroll.animateTo(
        _scroll.position.maxScrollExtent + 120,
        duration: const Duration(milliseconds: 260),
        curve: Curves.easeOut,
      );
    });
  }

  void _openImage(String url) {
    showDialog<void>(
      context: context,
      barrierColor: Colors.black87,
      builder: (dialogContext) => Dialog(
        backgroundColor: Colors.transparent,
        insetPadding: const EdgeInsets.all(12),
        child: SafeArea(
          child: Stack(
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(18),
                child: InteractiveViewer(
                  minScale: 1,
                  maxScale: 4,
                  child: Image.network(url, fit: BoxFit.contain),
                ),
              ),
              Positioned(
                top: 6,
                left: 6,
                child: IconButton(
                  onPressed: () => Navigator.of(dialogContext).pop(),
                  style: IconButton.styleFrom(
                    backgroundColor: Colors.black54,
                    foregroundColor: Colors.white,
                  ),
                  icon: const Icon(Icons.close_rounded),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final id = widget.consultationId;
    final name = widget.otherName.trim().isEmpty
        ? (widget.asPharmacist ? 'مريض' : 'فريق صيدليات العلا')
        : widget.otherName.trim();

    return Scaffold(
      appBar: AppBar(
        titleSpacing: 0,
        title: Row(
          children: [
            AppAvatar(name: name, size: 38),
            const SizedBox(width: 9),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                        fontSize: 14, fontWeight: FontWeight.w700),
                  ),
                  const SizedBox(height: 1),
                  Row(
                    children: [
                      Container(
                        width: 7,
                        height: 7,
                        decoration: BoxDecoration(
                          color: _otherTyping
                              ? AppColors.warning
                              : AppColors.success,
                          shape: BoxShape.circle,
                        ),
                      ),
                      const SizedBox(width: 5),
                      Text(
                        _otherTyping
                            ? 'يكتب الآن...'
                            : (widget.asPharmacist
                                ? 'محادثة المريض'
                                : 'محادثة مباشرة مع الصيدلاني'),
                        style: const TextStyle(
                            fontSize: 9.5, color: AppColors.grayLight),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
        actions: [
          if (id != null)
            IconButton(
              tooltip: 'تحديث الرسائل',
              onPressed: () => _loadMessages(scrollToEnd: true),
              icon: const Icon(Icons.refresh_rounded),
            ),
          const SizedBox(width: 4),
        ],
      ),
      body: id == null
          ? const EmptyState(
              icon: Icons.forum_outlined,
              title: 'اختر محادثة',
              subtitle: 'افتح محادثة من صندوق المحادثات لبدء المراسلة.',
            )
          : Column(
              children: [
                if (_uploading) const LinearProgressIndicator(minHeight: 2),
                Expanded(
                  child: _loading
                      ? const Center(child: CircularProgressIndicator())
                      : _messages.isEmpty
                          ? const EmptyState(
                              icon: Icons.chat_bubble_outline_rounded,
                              title: 'لا توجد رسائل بعد',
                              subtitle:
                                  'اكتب رسالتك الأولى، أو أرسل صورة أو تسجيلاً صوتياً.',
                            )
                          : ListView.builder(
                              controller: _scroll,
                              padding:
                                  const EdgeInsets.fromLTRB(14, 14, 14, 10),
                              itemCount:
                                  _messages.length + (_hasMore ? 1 : 0),
                              itemBuilder: (context, index) {
                                if (_hasMore && index == 0) {
                                  return Padding(
                                    padding:
                                        const EdgeInsets.only(bottom: 8),
                                    child: Center(
                                      child: TextButton.icon(
                                        onPressed: _loadingOlder
                                            ? null
                                            : _loadOlder,
                                        icon: _loadingOlder
                                            ? const SizedBox(
                                                width: 14,
                                                height: 14,
                                                child:
                                                    CircularProgressIndicator(
                                                  strokeWidth: 2,
                                                ),
                                              )
                                            : const Icon(
                                                Icons.history_rounded,
                                                size: 16,
                                              ),
                                        label: Text(
                                          _loadingOlder
                                              ? 'جارٍ تحميل الرسائل...'
                                              : 'تحميل رسائل أقدم',
                                          style: const TextStyle(
                                            fontSize: 11.5,
                                            fontWeight: FontWeight.w700,
                                          ),
                                        ),
                                      ),
                                    ),
                                  );
                                }
                                final message = _messages[
                                    _hasMore ? index - 1 : index];
                                return _MessageBubble(
                                  message: message,
                                  asPharmacist: widget.asPharmacist,
                                  mediaUrl: message.mediaPath == null
                                      ? null
                                      : _mediaUrls[message.mediaPath],
                                  playing: _playing &&
                                      _playingMessageId == message.id,
                                  loading: _playLoading &&
                                      _playingMessageId == message.id,
                                  error: _playingMessageId == message.id
                                      ? _playError
                                      : null,
                                  playPosition:
                                      _playingMessageId == message.id
                                          ? _playPosition
                                          : Duration.zero,
                                  playTotal: _playingMessageId == message.id &&
                                          _playTotal > Duration.zero
                                      ? _playTotal
                                      : Duration(
                                          milliseconds:
                                              message.durationMs ?? 0),
                                  onPlayAudio: () => _toggleAudio(message),
                                  onSeek: (position) =>
                                      _seekAudio(message, position),
                                  onOpenImage: _openImage,
                                );
                              },
                            ),
                ),
                if (_error != null)
                  Container(
                    width: double.infinity,
                    color: AppColors.dangerSoft,
                    padding: const EdgeInsets.symmetric(
                        horizontal: 14, vertical: 7),
                    child: Text(
                      _error!,
                      style: const TextStyle(
                          fontSize: 10.5, color: AppColors.danger),
                    ),
                  ),
                _Composer(
                  controller: _input,
                  sending: _sending,
                  recording: _recording,
                  recordDuration: _recordDuration,
                  onChanged: (value) {
                    // أي تعديل بعد فشل الإرسال = رسالة جديدة بمعرّف جديد.
                    _pendingTextClientId = null;
                    _sendTyping(value.trim().isNotEmpty);
                  },
                  onSend: _sendText,
                  onAttach: _showImageSources,
                  onToggleRecord: _toggleRecording,
                  onCancelRecord: () =>
                      _stopRecording(cancel: true),
                ),
              ],
            ),
    );
  }
}

class _Composer extends StatelessWidget {
  const _Composer({
    required this.controller,
    required this.sending,
    required this.recording,
    required this.recordDuration,
    required this.onChanged,
    required this.onSend,
    required this.onAttach,
    required this.onToggleRecord,
    required this.onCancelRecord,
  });

  final TextEditingController controller;
  final bool sending;
  final bool recording;
  final Duration recordDuration;
  final ValueChanged<String> onChanged;
  final VoidCallback onSend;
  final VoidCallback onAttach;
  final VoidCallback onToggleRecord;
  final VoidCallback onCancelRecord;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(10, 8, 10, 8),
      decoration: const BoxDecoration(
        color: Colors.white,
        border: Border(top: BorderSide(color: AppColors.line)),
      ),
      child: SafeArea(
        top: false,
        child: recording
            ? Row(
                children: [
                  IconButton(
                    onPressed: onCancelRecord,
                    tooltip: 'إلغاء التسجيل',
                    icon: const Icon(Icons.delete_outline_rounded,
                        color: AppColors.danger),
                  ),
                  Expanded(
                    child: Row(
                      children: [
                        Container(
                          width: 9,
                          height: 9,
                          decoration: const BoxDecoration(
                            color: AppColors.danger,
                            shape: BoxShape.circle,
                          ),
                        ),
                        const SizedBox(width: 7),
                        Text(
                          'جارٍ التسجيل ${chatDurationLabel(recordDuration.inMilliseconds)}',
                          style: const TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            color: AppColors.ink,
                          ),
                        ),
                      ],
                    ),
                  ),
                  FilledButton.icon(
                    onPressed: onToggleRecord,
                    icon: const Icon(Icons.stop_rounded, size: 18),
                    label: const Text('إرسال'),
                    style: FilledButton.styleFrom(
                      backgroundColor: AppColors.danger,
                      minimumSize: const Size(0, 42),
                      textStyle: const TextStyle(
                          fontSize: 11.5, fontWeight: FontWeight.w700),
                    ),
                  ),
                ],
              )
            : Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  IconButton(
                    onPressed: sending ? null : onAttach,
                    tooltip: 'إرفاق صورة',
                    icon: const Icon(Icons.add_photo_alternate_outlined,
                        color: AppColors.primary, size: 23),
                  ),
                  Expanded(
                    child: TextField(
                      controller: controller,
                      minLines: 1,
                      maxLines: 4,
                      textInputAction: TextInputAction.send,
                      onChanged: onChanged,
                      onSubmitted: (_) => onSend(),
                      decoration: InputDecoration(
                        hintText: 'اكتب رسالتك...',
                        isDense: true,
                        contentPadding: const EdgeInsets.symmetric(
                            horizontal: 14, vertical: 11),
                        fillColor: AppColors.bg,
                      ),
                    ),
                  ),
                  const SizedBox(width: 5),
                  IconButton(
                    onPressed: sending ? null : onToggleRecord,
                    tooltip: 'تسجيل رسالة صوتية',
                    icon: const Icon(Icons.mic_none_rounded,
                        color: AppColors.primary, size: 23),
                  ),
                  const SizedBox(width: 2),
                  InkWell(
                    onTap: sending ? null : onSend,
                    borderRadius: BorderRadius.circular(13),
                    child: Container(
                      width: 44,
                      height: 44,
                      decoration: BoxDecoration(
                        color:
                            sending ? AppColors.grayLight : AppColors.primary,
                        borderRadius: BorderRadius.circular(13),
                      ),
                      child: sending
                          ? const Padding(
                              padding: EdgeInsets.all(12),
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: Colors.white,
                              ),
                            )
                          : const Icon(Icons.send_rounded,
                              color: Colors.white, size: 20),
                    ),
                  ),
                ],
              ),
      ),
    );
  }
}

class _MessageBubble extends StatelessWidget {
  const _MessageBubble({
    required this.message,
    required this.asPharmacist,
    required this.mediaUrl,
    required this.playing,
    required this.loading,
    required this.error,
    required this.playPosition,
    required this.playTotal,
    required this.onPlayAudio,
    required this.onSeek,
    required this.onOpenImage,
  });

  final ChatMessage message;
  final bool asPharmacist;
  final String? mediaUrl;
  final bool playing;
  final bool loading;
  final String? error;
  final Duration playPosition;
  final Duration playTotal;
  final VoidCallback onPlayAudio;
  final ValueChanged<Duration> onSeek;
  final void Function(String url) onOpenImage;

  @override
  Widget build(BuildContext context) {
    final mine = message.isMine(asPharmacist: asPharmacist);
    final textColor = mine ? Colors.white : AppColors.ink;
    final metaColor = mine ? Colors.white60 : AppColors.grayLight;

    return Align(
      alignment: mine ? Alignment.centerLeft : Alignment.centerRight,
      child: Container(
        constraints: BoxConstraints(
            maxWidth: MediaQuery.of(context).size.width * 0.8),
        margin: const EdgeInsets.only(bottom: 9),
        padding: const EdgeInsets.fromLTRB(11, 9, 11, 7),
        decoration: BoxDecoration(
          color: mine ? AppColors.primary : Colors.white,
          borderRadius: BorderRadius.only(
            topRight: const Radius.circular(16),
            topLeft: const Radius.circular(16),
            bottomRight: Radius.circular(mine ? 16 : 3),
            bottomLeft: Radius.circular(mine ? 3 : 16),
          ),
          border: mine ? null : Border.all(color: AppColors.line),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (message.kind == 'image')
              _imageContent(context)
            else if (message.kind == 'audio')
              _audioContent(context, textColor, metaColor, mine)
            else
              Text(
                message.body,
                style: TextStyle(
                  fontSize: 12.5,
                  height: 1.65,
                  color: textColor,
                ),
              ),
            const SizedBox(height: 4),
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  chatClockTime(message.createdAt),
                  style: TextStyle(fontSize: 8.5, color: metaColor),
                ),
                if (mine) ...[
                  const SizedBox(width: 4),
                  Icon(
                    message.isReadByOther(asPharmacist: asPharmacist)
                        ? Icons.done_all_rounded
                        : Icons.done_rounded,
                    size: 13,
                    color: message.isReadByOther(asPharmacist: asPharmacist)
                        ? AppColors.mintSoft
                        : Colors.white60,
                  ),
                  const SizedBox(width: 2),
                  Text(
                    message.isReadByOther(asPharmacist: asPharmacist)
                        ? 'تمت القراءة'
                        : 'تم الإرسال',
                    style: TextStyle(fontSize: 8, color: metaColor),
                  ),
                ],
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _imageContent(BuildContext context) {
    final url = mediaUrl;
    if (url == null) {
      return const SizedBox(
        width: 210,
        height: 140,
        child: Center(
          child: SizedBox(
            width: 20,
            height: 20,
            child: CircularProgressIndicator(strokeWidth: 2),
          ),
        ),
      );
    }
    return GestureDetector(
      onTap: () => onOpenImage(url),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(11),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 220, maxHeight: 240),
          child: Image.network(
            url,
            fit: BoxFit.cover,
            loadingBuilder: (context, child, progress) {
              if (progress == null) return child;
              return const SizedBox(
                width: 210,
                height: 140,
                child: Center(
                  child: SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  ),
                ),
              );
            },
            errorBuilder: (_, __, ___) => const SizedBox(
              width: 210,
              height: 120,
              child: Center(
                child: Text(
                  'تعذر عرض الصورة',
                  style: TextStyle(fontSize: 10.5, color: Colors.white),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _audioContent(
      BuildContext context, Color textColor, Color metaColor, bool mine) {
    final total = playTotal.inMilliseconds > 0
        ? playTotal.inMilliseconds
        : (message.durationMs ?? 0);
    final position = playPosition.inMilliseconds.clamp(0, total).toDouble();
    final duration = total > 0
        ? Duration(milliseconds: total)
        : Duration(milliseconds: message.durationMs ?? 0);
    final accent = mine ? Colors.white : AppColors.primary;
    final track = mine
        ? Colors.white.withOpacity(0.25)
        : AppColors.iceDeep.withOpacity(0.7);
    final statusText = error != null
        ? error!
        : total > 0
            ? '${chatDurationLabel(position.round())} / ${chatDurationLabel(duration.inMilliseconds)}'
            : chatDurationLabel(duration.inMilliseconds);
    return SizedBox(
      width: 220,
      child: Row(
        children: [
          InkWell(
            onTap: loading ? null : onPlayAudio,
            borderRadius: BorderRadius.circular(99),
            child: Container(
              width: 36,
              height: 36,
              decoration: BoxDecoration(
                color:
                    mine ? Colors.white.withOpacity(0.2) : AppColors.ice,
                shape: BoxShape.circle,
              ),
              child: loading
                  ? Padding(
                      padding: const EdgeInsets.all(10),
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: accent,
                      ),
                    )
                  : Icon(
                      playing
                          ? Icons.pause_rounded
                          : Icons.play_arrow_rounded,
                      color: accent,
                      size: 21,
                    ),
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SizedBox(
                  height: 24,
                  child: total > 0
                      ? SliderTheme(
                          data: SliderTheme.of(context).copyWith(
                            trackHeight: 3,
                            thumbShape: const RoundSliderThumbShape(
                                enabledThumbRadius: 5.5),
                            overlayShape: const RoundSliderOverlayShape(
                                overlayRadius: 11),
                            activeTrackColor: accent,
                            inactiveTrackColor: track,
                            thumbColor: accent,
                            overlayColor: accent.withOpacity(0.12),
                            trackShape: const RoundedRectSliderTrackShape(),
                          ),
                          child: Slider(
                            min: 0,
                            max: total.toDouble(),
                            value: position,
                            onChanged: (value) => onSeek(
                              Duration(milliseconds: value.round()),
                            ),
                          ),
                        )
                      : ClipRRect(
                          borderRadius: BorderRadius.circular(99),
                          child: LinearProgressIndicator(
                            value: 0,
                            minHeight: 3,
                            backgroundColor: track,
                            valueColor:
                                AlwaysStoppedAnimation<Color>(accent),
                          ),
                        ),
                ),
                Text(
                  statusText,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 9,
                    color: error != null
                        ? (mine ? Colors.white : AppColors.danger)
                        : metaColor,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
