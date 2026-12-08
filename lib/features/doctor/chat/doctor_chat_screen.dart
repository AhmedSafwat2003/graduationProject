// lib/features/doctor/chat/doctor_chat_screen.dart
import 'dart:async';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:image_picker/image_picker.dart';
import 'package:file_picker/file_picker.dart';
import 'package:path_provider/path_provider.dart';
import 'package:record/record.dart';
import 'chat_service.dart';

// ══════════════════════════════════════════════════════════════════
// CONVERSATIONS LIST SCREEN
// ══════════════════════════════════════════════════════════════════

class DoctorChatScreen extends StatefulWidget {
  const DoctorChatScreen({super.key});

  @override
  State<DoctorChatScreen> createState() => _DoctorChatScreenState();
}

class _DoctorChatScreenState extends State<DoctorChatScreen> {
  static const Color _bg    = Color(0xFF0D1B2A);
  static const Color _card  = Color(0xFF1E2A3A);
  static const Color _blue  = Color(0xFF0165FB);
  static const Color _green = Color(0xFF4CAF82);

  List<ChatConversation> _conversations = [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    try {
      final list = await ChatService.getConversations();
      if (mounted) setState(() => _conversations = list);
    } catch (_) {}
    finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  String _typeLabel(String type) {
    switch (type.toLowerCase()) {
      case 'patient':  return 'مريض';
      case 'doctor':   return 'طبيب';
      case 'pharmacy': return 'صيدلية';
      case 'lab':      return 'مختبر';
      default:         return type;
    }
  }

  Color _typeColor(String type) {
    switch (type.toLowerCase()) {
      case 'patient':  return _green;
      case 'doctor':   return _blue;
      case 'pharmacy': return Colors.purple.shade300;
      case 'lab':      return Colors.orange;
      default:         return Colors.white54;
    }
  }

  String _formatTime(String? t) {
    if (t == null || t.isEmpty) return '';
    try {
      final dt   = DateTime.parse(t).toLocal();
      final now  = DateTime.now();
      final diff = now.difference(dt);
      if (diff.inMinutes < 1)  return 'الآن';
      if (diff.inMinutes < 60) return '${diff.inMinutes} د';
      if (diff.inHours   < 24) return '${diff.inHours} س';
      return '${diff.inDays} ي';
    } catch (_) {
      return '';
    }
  }

  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        backgroundColor: _bg,
        appBar: AppBar(
          backgroundColor: _bg,
          elevation: 0,
          centerTitle: false,
          title: Text('المحادثات',
              style: GoogleFonts.cairo(
                  color: Colors.white,
                  fontSize: 20,
                  fontWeight: FontWeight.bold)),
          iconTheme: const IconThemeData(color: Colors.white),
          actions: [
            IconButton(
              icon: const Icon(Icons.refresh_rounded, color: Colors.white54),
              onPressed: _load,
            ),
          ],
        ),
        body: _loading
            ? const Center(child: CircularProgressIndicator(color: _green))
            : _conversations.isEmpty
                ? _emptyState()
                : RefreshIndicator(
                    color: _green,
                    backgroundColor: _card,
                    onRefresh: _load,
                    child: ListView.builder(
                      padding: const EdgeInsets.all(16),
                      itemCount: _conversations.length,
                      itemBuilder: (_, i) => _convCard(_conversations[i]),
                    ),
                  ),
      ),
    );
  }

  Widget _convCard(ChatConversation c) {
    final typeColor = _typeColor(c.otherPartyType);
    final initials  = c.otherPartyName.isNotEmpty
        ? c.otherPartyName.trim().split(' ').take(2).map((w) => w[0]).join()
        : '?';

    return GestureDetector(
      onTap: () => Navigator.push(
        context,
        MaterialPageRoute(builder: (_) => ChatMessagesScreen(conversation: c)),
      ).then((_) => _load()),
      child: Container(
        margin: const EdgeInsets.only(bottom: 10),
        decoration: BoxDecoration(
          color: _card,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: c.unreadCount > 0 ? _blue.withOpacity(0.4) : Colors.white10,
            width: c.unreadCount > 0 ? 1.5 : 1,
          ),
          boxShadow: c.unreadCount > 0
              ? [BoxShadow(color: _blue.withOpacity(0.1), blurRadius: 12, offset: const Offset(0, 4))]
              : [],
        ),
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Row(
            children: [
              // avatar
              Stack(children: [
                CircleAvatar(
                  radius: 26,
                  backgroundColor: typeColor.withOpacity(0.15),
                  backgroundImage: c.otherPartyImage != null
                      ? NetworkImage(c.otherPartyImage!)
                      : null,
                  child: c.otherPartyImage == null
                      ? Text(initials,
                          style: GoogleFonts.cairo(
                              color: typeColor,
                              fontWeight: FontWeight.bold,
                              fontSize: 15))
                      : null,
                ),
                if (c.unreadCount > 0)
                  Positioned(
                    left: 0,
                    top: 0,
                    child: Container(
                      width: 18,
                      height: 18,
                      decoration: const BoxDecoration(
                          color: Color(0xFFEF4444), shape: BoxShape.circle),
                      child: Center(
                        child: Text(
                          c.unreadCount > 9 ? '9+' : '${c.unreadCount}',
                          style: const TextStyle(
                              color: Colors.white,
                              fontSize: 9,
                              fontWeight: FontWeight.bold),
                        ),
                      ),
                    ),
                  ),
              ]),
              const SizedBox(width: 12),
              // content
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Expanded(
                          child: Text(c.otherPartyName,
                              style: GoogleFonts.cairo(
                                  color: Colors.white,
                                  fontSize: 15,
                                  fontWeight: c.unreadCount > 0
                                      ? FontWeight.bold
                                      : FontWeight.w500),
                              overflow: TextOverflow.ellipsis),
                        ),
                        Text(_formatTime(c.lastMessageTime),
                            style: GoogleFonts.cairo(
                                color: Colors.white38, fontSize: 11)),
                      ],
                    ),
                    const SizedBox(height: 3),
                    Row(children: [
                      Expanded(
                        child: Text(
                          c.lastMessage ?? 'ابدأ محادثة...',
                          style: GoogleFonts.cairo(
                              color: c.unreadCount > 0
                                  ? Colors.white70
                                  : Colors.white38,
                              fontSize: 13,
                              fontWeight: c.unreadCount > 0
                                  ? FontWeight.w500
                                  : FontWeight.normal),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      const SizedBox(width: 8),
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 7, vertical: 2),
                        decoration: BoxDecoration(
                          color: typeColor.withOpacity(0.12),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Text(_typeLabel(c.otherPartyType),
                            style: GoogleFonts.cairo(
                                color: typeColor,
                                fontSize: 10,
                                fontWeight: FontWeight.w600)),
                      ),
                    ]),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _emptyState() => Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              padding: const EdgeInsets.all(24),
              decoration: BoxDecoration(color: _card, shape: BoxShape.circle),
              child: const Icon(Icons.chat_bubble_outline_rounded,
                  color: Colors.white24, size: 48),
            ),
            const SizedBox(height: 16),
            Text('لا توجد محادثات',
                style: GoogleFonts.cairo(color: Colors.white54, fontSize: 16)),
            const SizedBox(height: 8),
            Text('ستظهر هنا محادثاتك مع المرضى',
                style: GoogleFonts.cairo(color: Colors.white24, fontSize: 13)),
          ],
        ),
      );
}

// ══════════════════════════════════════════════════════════════════
// MESSAGES SCREEN
// ══════════════════════════════════════════════════════════════════

class ChatMessagesScreen extends StatefulWidget {
  final ChatConversation conversation;
  const ChatMessagesScreen({super.key, required this.conversation});

  @override
  State<ChatMessagesScreen> createState() => _ChatMessagesScreenState();
}

class _ChatMessagesScreenState extends State<ChatMessagesScreen> {
  static const Color _bg          = Color(0xFF0D1B2A);
  static const Color _card        = Color(0xFF1E2A3A);
  static const Color _blue        = Color(0xFF0165FB);
  static const Color _green       = Color(0xFF4CAF82);
  static const Color _myBubble    = Color(0xFF0165FB);
  static const Color _otherBubble = Color(0xFF1E2A3A);

  List<ChatMessage> _messages = [];
  bool   _loading  = true;
  bool   _sending  = false;
  String? _myUserId;

  final _textCtrl   = TextEditingController();
  final _scrollCtrl = ScrollController();

  // edit state
  String? _editingId;
  final _editCtrl = TextEditingController();

  // ── voice recording ─────────────────────────────────────────
  final AudioRecorder _recorder = AudioRecorder();
  bool   _isRecording      = false;
  bool   _sendingVoice     = false;
  String? _recordingPath;
  int    _recordSeconds    = 0;
  Timer? _recordTimer;

  @override
  void initState() {
    super.initState();
    _init();
  }

  @override
  void dispose() {
    _textCtrl.dispose();
    _scrollCtrl.dispose();
    _editCtrl.dispose();
    _recordTimer?.cancel();
    _recorder.dispose();
    super.dispose();
  }

  Future<void> _init() async {
    _myUserId = await ChatService.getMyUserId();
    await _loadMessages();
  }

  Future<void> _loadMessages() async {
    setState(() => _loading = true);
    try {
      final msgs = await ChatService.getMessages(
          widget.conversation.conversationId);
      if (mounted) {
        setState(() => _messages = msgs.reversed.toList());
        WidgetsBinding.instance
            .addPostFrameCallback((_) => _scrollToBottom());
      }
    } catch (_) {}
    finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  void _scrollToBottom() {
    if (_scrollCtrl.hasClients) {
      _scrollCtrl.animateTo(
        _scrollCtrl.position.maxScrollExtent,
        duration: const Duration(milliseconds: 300),
        curve: Curves.easeOut,
      );
    }
  }

  bool _isMe(ChatMessage m) => m.senderId == _myUserId;

  // ── send text ────────────────────────────────────────────────
  Future<void> _sendText() async {
    final text = _textCtrl.text.trim();
    if (text.isEmpty || _sending) return;
    _textCtrl.clear();
    setState(() => _sending = true);
    try {
      final msg = await ChatService.sendText(
          widget.conversation.conversationId, text);
      if (msg != null && mounted) {
        setState(() => _messages.add(msg));
        WidgetsBinding.instance
            .addPostFrameCallback((_) => _scrollToBottom());
      }
    } catch (_) {}
    finally {
      if (mounted) setState(() => _sending = false);
    }
  }

  // ── send image ───────────────────────────────────────────────
  Future<void> _pickAndSendImage() async {
    final picker = ImagePicker();
    final picked = await picker.pickImage(source: ImageSource.gallery);
    if (picked == null) return;
    setState(() => _sending = true);
    try {
      final msg = await ChatService.sendImage(
          widget.conversation.conversationId, File(picked.path));
      if (msg != null && mounted) {
        setState(() => _messages.add(msg));
        WidgetsBinding.instance
            .addPostFrameCallback((_) => _scrollToBottom());
      }
    } catch (_) {}
    finally {
      if (mounted) setState(() => _sending = false);
    }
  }

  // ── send file ────────────────────────────────────────────────
  Future<void> _pickAndSendFile() async {
    final result = await FilePicker.platform.pickFiles();
    if (result == null || result.files.single.path == null) return;
    setState(() => _sending = true);
    try {
      final msg = await ChatService.sendFile(
          widget.conversation.conversationId,
          File(result.files.single.path!));
      if (msg != null && mounted) {
        setState(() => _messages.add(msg));
        WidgetsBinding.instance
            .addPostFrameCallback((_) => _scrollToBottom());
      }
    } catch (_) {}
    finally {
      if (mounted) setState(() => _sending = false);
    }
  }

  // ── voice recording ──────────────────────────────────────────
  Future<void> _startRecording() async {
    final hasPermission = await _recorder.hasPermission();
    if (!hasPermission) {
      _showSnack('لم يتم منح إذن الميكروفون');
      return;
    }
    try {
      final dir  = await getTemporaryDirectory();
      final path = '${dir.path}/voice_${DateTime.now().millisecondsSinceEpoch}.m4a';
      await _recorder.start(
        const RecordConfig(encoder: AudioEncoder.aacLc, bitRate: 64000, sampleRate: 44100),
        path: path,
      );
      _recordingPath = path;
      _recordSeconds = 0;
      _recordTimer   = Timer.periodic(const Duration(seconds: 1), (_) {
        if (mounted) setState(() => _recordSeconds++);
      });
      setState(() => _isRecording = true);
    } catch (e) {
      _showSnack('تعذر بدء التسجيل');
    }
  }

  Future<void> _stopAndSendRecording() async {
    _recordTimer?.cancel();
    setState(() { _isRecording = false; _sendingVoice = true; });
    try {
      final path = await _recorder.stop();
      if (path == null) { setState(() => _sendingVoice = false); return; }
      final file     = File(path);
      final duration = '${_recordSeconds}s';
      final msg = await ChatService.sendVoice(
          widget.conversation.conversationId, file, duration: duration);
      if (msg != null && mounted) {
        setState(() => _messages.add(msg));
        WidgetsBinding.instance
            .addPostFrameCallback((_) => _scrollToBottom());
      }
    } catch (_) {
      _showSnack('تعذر إرسال الرسالة الصوتية');
    } finally {
      if (mounted) setState(() => _sendingVoice = false);
    }
  }

  Future<void> _cancelRecording() async {
    _recordTimer?.cancel();
    await _recorder.cancel();
    setState(() { _isRecording = false; _recordSeconds = 0; });
  }

  String get _recordDuration {
    final m = (_recordSeconds ~/ 60).toString().padLeft(2, '0');
    final s = (_recordSeconds  % 60).toString().padLeft(2, '0');
    return '$m:$s';
  }

  void _showSnack(String msg) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      content: Text(msg, style: GoogleFonts.cairo(color: Colors.white)),
      backgroundColor: Colors.red.shade700,
      behavior: SnackBarBehavior.floating,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      margin: const EdgeInsets.all(16),
    ));
  }

  // ── delete / edit ────────────────────────────────────────────
  Future<void> _deleteMessage(ChatMessage m) async {
    final ok = await ChatService.deleteMessage(m.messageId);
    if (ok && mounted) {
      setState(() {
        final idx = _messages.indexWhere((x) => x.messageId == m.messageId);
        if (idx != -1) {
          _messages[idx] = ChatMessage(
            messageId:  m.messageId,
            senderId:   m.senderId,
            senderName: m.senderName,
            content:    null,
            mediaUrl:   m.mediaUrl,
            mediaType:  m.mediaType,
            isRead:     m.isRead,
            sentAt:     m.sentAt,
            isEdited:   m.isEdited,
            isDeleted:  true,
          );
        }
      });
    }
  }

  void _startEdit(ChatMessage m) {
    setState(() {
      _editingId   = m.messageId;
      _editCtrl.text = m.content ?? '';
    });
  }

  Future<void> _submitEdit() async {
    final text = _editCtrl.text.trim();
    if (text.isEmpty || _editingId == null) return;
    final ok = await ChatService.editMessage(_editingId!, text);
    if (ok && mounted) {
      setState(() {
        final idx = _messages.indexWhere((x) => x.messageId == _editingId);
        if (idx != -1) {
          final old = _messages[idx];
          _messages[idx] = ChatMessage(
            messageId:  old.messageId,
            senderId:   old.senderId,
            senderName: old.senderName,
            content:    text,
            mediaUrl:   old.mediaUrl,
            mediaType:  old.mediaType,
            isRead:     old.isRead,
            sentAt:     old.sentAt,
            isEdited:   true,
            isDeleted:  old.isDeleted,
          );
        }
        _editingId = null;
        _editCtrl.clear();
      });
    }
  }

  void _showMsgOptions(ChatMessage m) {
    if (!_isMe(m) || m.isDeleted) return;
    showModalBottomSheet(
      context: context,
      backgroundColor: _card,
      shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (_) => Directionality(
        textDirection: TextDirection.rtl,
        child: SafeArea(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 40,
                height: 4,
                margin: const EdgeInsets.symmetric(vertical: 10),
                decoration: BoxDecoration(
                    color: Colors.white24,
                    borderRadius: BorderRadius.circular(2)),
              ),
              if (m.mediaType == 'Text')
                ListTile(
                  leading: const Icon(Icons.edit_rounded, color: Colors.white70),
                  title: Text('تعديل الرسالة',
                      style: GoogleFonts.cairo(color: Colors.white)),
                  onTap: () {
                    Navigator.pop(context);
                    _startEdit(m);
                  },
                ),
              ListTile(
                leading: const Icon(Icons.delete_rounded, color: Colors.redAccent),
                title: Text('حذف الرسالة',
                    style: GoogleFonts.cairo(color: Colors.redAccent)),
                onTap: () {
                  Navigator.pop(context);
                  _deleteMessage(m);
                },
              ),
              const SizedBox(height: 8),
            ],
          ),
        ),
      ),
    );
  }

  String _formatTime(String sentAt) {
    try {
      final dt = DateTime.parse(sentAt).toLocal();
      return '${dt.hour.toString().padLeft(2, '0')}:${dt.minute.toString().padLeft(2, '0')}';
    } catch (_) {
      return '';
    }
  }

  // ══════════════════════════════════════════════════════════════
  // BUILD
  // ══════════════════════════════════════════════════════════════

  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        backgroundColor: _bg,
        appBar: _appBar(),
        body: Column(children: [
          Expanded(
            child: _loading
                ? const Center(child: CircularProgressIndicator(color: _green))
                : _messages.isEmpty
                    ? _emptyMessages()
                    : ListView.builder(
                        controller: _scrollCtrl,
                        padding: const EdgeInsets.symmetric(
                            horizontal: 16, vertical: 12),
                        itemCount: _messages.length,
                        itemBuilder: (_, i) => _messageBubble(_messages[i]),
                      ),
          ),
          // edit bar
          if (_editingId != null) _editBar(),
          // recording bar
          if (_isRecording) _recordingBar(),
          // input
          if (!_isRecording) _inputBar(),
        ]),
      ),
    );
  }

  // ── AppBar ────────────────────────────────────────────────────
  AppBar _appBar() {
    final c       = widget.conversation;
    final initials = c.otherPartyName.isNotEmpty
        ? c.otherPartyName.trim().split(' ').take(2).map((w) => w[0]).join()
        : '?';
    return AppBar(
      backgroundColor: _card,
      elevation: 0,
      iconTheme: const IconThemeData(color: Colors.white),
      title: Row(children: [
        CircleAvatar(
          radius: 18,
          backgroundColor: _blue.withOpacity(0.2),
          backgroundImage: c.otherPartyImage != null
              ? NetworkImage(c.otherPartyImage!)
              : null,
          child: c.otherPartyImage == null
              ? Text(initials,
                  style: GoogleFonts.cairo(
                      color: _blue, fontWeight: FontWeight.bold, fontSize: 12))
              : null,
        ),
        const SizedBox(width: 10),
        Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(c.otherPartyName,
              style: GoogleFonts.cairo(
                  color: Colors.white, fontSize: 15, fontWeight: FontWeight.bold)),
          Text(c.otherPartyType,
              style: GoogleFonts.cairo(color: Colors.white38, fontSize: 11)),
        ]),
      ]),
      actions: [
        IconButton(
          icon: const Icon(Icons.refresh_rounded, color: Colors.white54),
          onPressed: _loadMessages,
        ),
      ],
    );
  }

  // ── Message Bubble ────────────────────────────────────────────
  Widget _messageBubble(ChatMessage m) {
    final me = _isMe(m);
    return GestureDetector(
      onLongPress: () => _showMsgOptions(m),
      child: Align(
        alignment: me ? Alignment.centerRight : Alignment.centerLeft,
        child: Container(
          margin: const EdgeInsets.only(bottom: 8),
          constraints: BoxConstraints(
              maxWidth: MediaQuery.of(context).size.width * 0.75),
          decoration: BoxDecoration(
            color: m.isDeleted
                ? Colors.white10
                : me
                    ? _myBubble
                    : _otherBubble,
            borderRadius: BorderRadius.only(
              topLeft:     const Radius.circular(16),
              topRight:    const Radius.circular(16),
              bottomLeft:  Radius.circular(me ? 16 : 4),
              bottomRight: Radius.circular(me ? 4 : 16),
            ),
            border: m.isDeleted
                ? Border.all(color: Colors.white12)
                : me
                    ? null
                    : Border.all(color: Colors.white12),
          ),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                if (!me)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 4),
                    child: Text(m.senderName,
                        style: GoogleFonts.cairo(
                            color: _green, fontSize: 11, fontWeight: FontWeight.bold)),
                  ),
                _messageContent(m),
                const SizedBox(height: 4),
                Row(mainAxisSize: MainAxisSize.min, children: [
                  if (m.isEdited && !m.isDeleted)
                    Padding(
                      padding: const EdgeInsets.only(left: 4),
                      child: Text('(معدّل)',
                          style: GoogleFonts.cairo(
                              color: Colors.white38, fontSize: 9)),
                    ),
                  Text(_formatTime(m.sentAt),
                      style: GoogleFonts.cairo(
                          color: Colors.white38, fontSize: 10)),
                  if (me) ...[
                    const SizedBox(width: 4),
                    Icon(
                      m.isRead ? Icons.done_all_rounded : Icons.done_rounded,
                      size: 13,
                      color: m.isRead ? Colors.lightBlueAccent : Colors.white38,
                    ),
                  ],
                ]),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _messageContent(ChatMessage m) {
    if (m.isDeleted) {
      return Text('🚫 تم حذف هذه الرسالة',
          style: GoogleFonts.cairo(
              color: Colors.white38, fontSize: 13, fontStyle: FontStyle.italic));
    }
    switch (m.mediaType) {
      case 'Image':
        return Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
          if (m.mediaUrl != null)
            ClipRRect(
              borderRadius: BorderRadius.circular(10),
              child: Image.network(m.mediaUrl!,
                  width: 200,
                  height: 160,
                  fit: BoxFit.cover,
                  errorBuilder: (_, __, ___) => const Icon(
                      Icons.broken_image_rounded,
                      color: Colors.white38,
                      size: 40)),
            ),
          if (m.content != null && m.content!.isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(top: 6),
              child: Text(m.content!,
                  style: GoogleFonts.cairo(color: Colors.white, fontSize: 13)),
            ),
        ]);
      case 'File':
        return Row(mainAxisSize: MainAxisSize.min, children: [
          const Icon(Icons.attach_file_rounded, color: Colors.white70, size: 18),
          const SizedBox(width: 6),
          Flexible(
            child: Text(
              m.content?.isNotEmpty == true ? m.content! : 'ملف مرفق',
              style: GoogleFonts.cairo(
                  color: Colors.white,
                  fontSize: 13,
                  decoration: TextDecoration.underline,
                  decorationColor: Colors.white54),
            ),
          ),
        ]);
      case 'Voice':
        return Row(mainAxisSize: MainAxisSize.min, children: [
          Container(
            padding: const EdgeInsets.all(7),
            decoration: BoxDecoration(
              color: Colors.white.withOpacity(0.15),
              shape: BoxShape.circle,
            ),
            child: const Icon(Icons.mic_rounded, color: Colors.white, size: 16),
          ),
          const SizedBox(width: 8),
          Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text('رسالة صوتية',
                style: GoogleFonts.cairo(color: Colors.white, fontSize: 13)),
            if (m.content != null && m.content!.isNotEmpty)
              Text(m.content!,
                  style: GoogleFonts.cairo(
                      color: Colors.white54, fontSize: 10)),
          ]),
        ]);
      default:
        return Text(m.content ?? '',
            style: GoogleFonts.cairo(color: Colors.white, fontSize: 14));
    }
  }

  Widget _emptyMessages() => Center(
        child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
          const Icon(Icons.chat_rounded, color: Colors.white12, size: 56),
          const SizedBox(height: 12),
          Text('لا توجد رسائل بعد',
              style: GoogleFonts.cairo(color: Colors.white38, fontSize: 15)),
          const SizedBox(height: 6),
          Text('ابدأ المحادثة الآن',
              style: GoogleFonts.cairo(color: Colors.white24, fontSize: 13)),
        ]),
      );

  // ── Edit Bar ──────────────────────────────────────────────────
  Widget _editBar() => Container(
        color: const Color(0xFF162233),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        child: Row(children: [
          const Icon(Icons.edit_rounded, color: Colors.amber, size: 16),
          const SizedBox(width: 8),
          Expanded(
            child: Text('تعديل: ${_editCtrl.text}',
                style: GoogleFonts.cairo(color: Colors.white70, fontSize: 12),
                maxLines: 1,
                overflow: TextOverflow.ellipsis),
          ),
          IconButton(
            icon: const Icon(Icons.close_rounded, color: Colors.white38, size: 18),
            onPressed: () => setState(() { _editingId = null; _editCtrl.clear(); }),
            padding: EdgeInsets.zero,
            constraints: const BoxConstraints(),
          ),
        ]),
      );

  // ── Recording Bar ─────────────────────────────────────────────
  Widget _recordingBar() => Container(
        color: const Color(0xFF1A0A0A),
        padding: EdgeInsets.only(
          left: 16,
          right: 16,
          top: 12,
          bottom: MediaQuery.of(context).padding.bottom + 12,
        ),
        child: Row(children: [
          // cancel
          GestureDetector(
            onTap: _cancelRecording,
            child: Container(
              width: 44,
              height: 44,
              decoration: BoxDecoration(
                  color: Colors.white12, shape: BoxShape.circle),
              child: const Icon(Icons.delete_rounded,
                  color: Colors.white54, size: 22),
            ),
          ),
          const SizedBox(width: 12),
          // waveform + timer
          Expanded(
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
              decoration: BoxDecoration(
                color: Colors.red.withOpacity(0.1),
                borderRadius: BorderRadius.circular(24),
                border: Border.all(color: Colors.red.withOpacity(0.3), width: 1.5),
              ),
              child: Row(children: [
                // animated dot
                TweenAnimationBuilder<double>(
                  tween: Tween(begin: 0.4, end: 1.0),
                  duration: const Duration(milliseconds: 700),
                  builder: (_, v, __) => Opacity(
                    opacity: v,
                    child: Container(
                      width: 10, height: 10,
                      decoration: const BoxDecoration(
                          color: Colors.red, shape: BoxShape.circle),
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Text(_recordDuration,
                    style: GoogleFonts.cairo(
                        color: Colors.red,
                        fontSize: 16,
                        fontWeight: FontWeight.bold)),
                const Spacer(),
                Text('جارٍ التسجيل...',
                    style: GoogleFonts.cairo(
                        color: Colors.white38, fontSize: 12)),
              ]),
            ),
          ),
          const SizedBox(width: 12),
          // send
          GestureDetector(
            onTap: _sendingVoice ? null : _stopAndSendRecording,
            child: Container(
              width: 52,
              height: 52,
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [Color(0xFF0047C3), Color(0xFF0165FB)],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                shape: BoxShape.circle,
                boxShadow: [
                  BoxShadow(
                      color: const Color(0xFF0165FB).withOpacity(0.4),
                      blurRadius: 12,
                      offset: const Offset(0, 4)),
                ],
              ),
              child: _sendingVoice
                  ? const Center(
                      child: SizedBox(
                          width: 22,
                          height: 22,
                          child: CircularProgressIndicator(
                              color: Colors.white, strokeWidth: 2)))
                  : const Icon(Icons.send_rounded,
                      color: Colors.white, size: 22),
            ),
          ),
        ]),
      );

  // ── Input Bar ─────────────────────────────────────────────────
  Widget _inputBar() => Container(
        decoration: BoxDecoration(
          color: _card,
          boxShadow: [
            BoxShadow(
                color: Colors.black.withOpacity(0.3),
                blurRadius: 10,
                offset: const Offset(0, -2)),
          ],
        ),
        padding: EdgeInsets.only(
          left: 12,
          right: 12,
          top: 10,
          bottom: MediaQuery.of(context).padding.bottom + 10,
        ),
        child: Row(children: [
          // attachment
          _attachBtn(),
          const SizedBox(width: 8),
          // text field
          Expanded(
            child: Container(
              decoration: BoxDecoration(
                color: const Color(0xFF0D1B2A),
                borderRadius: BorderRadius.circular(24),
                border: Border.all(color: Colors.white12),
              ),
              child: TextField(
                controller: _editingId != null ? _editCtrl : _textCtrl,
                style: GoogleFonts.cairo(color: Colors.white, fontSize: 14),
                textDirection: TextDirection.rtl,
                maxLines: 4,
                minLines: 1,
                decoration: InputDecoration(
                  hintText: _editingId != null ? 'عدّل الرسالة...' : 'اكتب رسالة...',
                  hintStyle:
                      GoogleFonts.cairo(color: Colors.white24, fontSize: 13),
                  border: InputBorder.none,
                  contentPadding: const EdgeInsets.symmetric(
                      horizontal: 16, vertical: 10),
                ),
                onSubmitted: (_) =>
                    _editingId != null ? _submitEdit() : _sendText(),
              ),
            ),
          ),
          const SizedBox(width: 8),
          // mic / send button
          _buildSendOrMicButton(),
        ]),
      );

  /// إذا فيه نص → زر إرسال، وإلا → زر ميكروفون (اضغط مطوّل للتسجيل)
  Widget _buildSendOrMicButton() {
    return ValueListenableBuilder<TextEditingValue>(
      valueListenable: _editingId != null ? _editCtrl : _textCtrl,
      builder: (_, value, __) {
        final hasText = value.text.trim().isNotEmpty;
        if (hasText || _editingId != null) {
          // ── send text / edit ──
          return GestureDetector(
            onTap: _sending
                ? null
                : _editingId != null
                    ? _submitEdit
                    : _sendText,
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 200),
              width: 44,
              height: 44,
              decoration: BoxDecoration(
                color: _sending ? Colors.white12 : _blue,
                shape: BoxShape.circle,
              ),
              child: _sending
                  ? const Center(
                      child: SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(
                              color: Colors.white, strokeWidth: 2)))
                  : Icon(
                      _editingId != null
                          ? Icons.check_rounded
                          : Icons.send_rounded,
                      color: Colors.white,
                      size: 20,
                    ),
            ),
          );
        }
        // ── mic (long-press to record) ──
        return GestureDetector(
          onLongPressStart: (_) => _startRecording(),
          onLongPressEnd:   (_) => _stopAndSendRecording(),
          onTap: () => _showMicHint(),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 200),
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              color: Colors.white12,
              shape: BoxShape.circle,
            ),
            child: const Icon(Icons.mic_rounded, color: Colors.white70, size: 22),
          ),
        );
      },
    );
  }

  void _showMicHint() {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      content: Text('اضغط مطوّلاً على الميكروفون للتسجيل',
          style: GoogleFonts.cairo(color: Colors.white)),
      backgroundColor: Colors.blueGrey.shade700,
      behavior: SnackBarBehavior.floating,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      margin: const EdgeInsets.all(16),
      duration: const Duration(seconds: 2),
    ));
  }

  Widget _attachBtn() => PopupMenuButton<String>(
        icon: const Icon(Icons.attach_file_rounded,
            color: Colors.white54, size: 22),
        color: const Color(0xFF1E2A3A),
        shape:
            RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        onSelected: (v) {
          if (v == 'image') _pickAndSendImage();
          if (v == 'file')  _pickAndSendFile();
        },
        itemBuilder: (_) => [
          PopupMenuItem(
            value: 'image',
            child: Row(children: [
              const Icon(Icons.image_rounded, color: Colors.greenAccent, size: 18),
              const SizedBox(width: 10),
              Text('صورة',
                  style: GoogleFonts.cairo(color: Colors.white, fontSize: 13)),
            ]),
          ),
          PopupMenuItem(
            value: 'file',
            child: Row(children: [
              const Icon(Icons.description_rounded,
                  color: Colors.orangeAccent, size: 18),
              const SizedBox(width: 10),
              Text('ملف',
                  style: GoogleFonts.cairo(color: Colors.white, fontSize: 13)),
            ]),
          ),
        ],
      );
}