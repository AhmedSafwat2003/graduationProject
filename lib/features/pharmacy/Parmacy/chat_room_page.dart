import 'dart:async';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:file_picker/file_picker.dart';
import 'package:image_picker/image_picker.dart';
import 'package:audioplayers/audioplayers.dart';
import 'package:record/record.dart';
import 'package:path_provider/path_provider.dart';
import 'package:graduation_project/features/pharmacy/Parmacy/chat_api_service.dart';
import 'package:graduation_project/features/pharmacy/Parmacy/chat_models.dart';



class ChatRoomPage extends StatefulWidget {
  final String conversationId;
  final String title;
  final String currentUserId;
  final String? otherPartyImage;
  final String? otherPartyType;

  const ChatRoomPage({
    Key? key,
    required this.conversationId,
    required this.title,
    required this.currentUserId,
    this.otherPartyImage,
    this.otherPartyType,
  }) : super(key: key);

  @override
  State<ChatRoomPage> createState() => _ChatRoomPageState();
}

class _ChatRoomPageState extends State<ChatRoomPage> {
  List<ChatMessage> _messages = [];
  bool _isLoading = true;
  bool _isSending = false;
  bool _isRecording = false;
  bool _isSearching = false;

  final TextEditingController _msgController = TextEditingController();
  final TextEditingController _searchController = TextEditingController();
  final ScrollController _scrollController = ScrollController();
  final AudioRecorder _recorder = AudioRecorder();
  final AudioPlayer _audioPlayer = AudioPlayer();

  Timer? _refreshTimer;
  String? _playingMessageId;

  @override
  void initState() {
    super.initState();
    _loadMessages();
    // تحديث تلقائي كل 3 ثواني
    _refreshTimer = Timer.periodic(const Duration(seconds: 3), (_) => _silentRefresh());
    _msgController.addListener(() => setState(() {}));
  }

  @override
  void dispose() {
    _refreshTimer?.cancel();
    _msgController.dispose();
    _searchController.dispose();
    _scrollController.dispose();
    _recorder.dispose();
    _audioPlayer.dispose();
    super.dispose();
  }

  // ── تحميل الرسائل ──────────────────────────────────────────
  Future<void> _loadMessages() async {
    try {
      var msgs = await ChatApiService.getMessages(widget.conversationId, size: 50);
      // ترتيب: الأقدم أولاً (يعني آخر رسالة تحت)
      msgs.sort((a, b) => a.sentAt.compareTo(b.sentAt));
      if (mounted) {
        setState(() { _messages = msgs; _isLoading = false; });
        _scrollToBottom();
      }
    } catch (e) {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _silentRefresh() async {
    try {
      var msgs = await ChatApiService.getMessages(widget.conversationId, size: 50);
      msgs.sort((a, b) => a.sentAt.compareTo(b.sentAt));
      if (mounted && msgs.length != _messages.length) {
        setState(() => _messages = msgs);
        _scrollToBottom();
      }
    } catch (_) {}
  }

  void _scrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scrollController.hasClients) {
        _scrollController.animateTo(
          _scrollController.position.maxScrollExtent,
          duration: const Duration(milliseconds: 200),
          curve: Curves.easeOut,
        );
      }
    });
  }

  // ── إرسال رسالة نصية ────────────────────────────────────────
  Future<void> _sendText() async {
    final text = _msgController.text.trim();
    if (text.isEmpty || _isSending) return;
    _msgController.clear();
    setState(() => _isSending = true);

    final msg = await ChatApiService.sendTextMessage(widget.conversationId, text);
    if (msg != null && mounted) {
      setState(() { _messages.add(msg); _isSending = false; });
      _scrollToBottom();
    } else {
      if (mounted) setState(() => _isSending = false);
    }
  }

  // ── إرسال صورة ──────────────────────────────────────────────
  Future<void> _sendImage() async {
    final picker = ImagePicker();
    final picked = await picker.pickImage(source: ImageSource.gallery);
    if (picked == null) return;

    setState(() => _isSending = true);
    final msg = await ChatApiService.sendImageMessage(
      widget.conversationId, File(picked.path), caption: '',
    );
    if (msg != null && mounted) {
      setState(() { _messages.add(msg); _isSending = false; });
      _scrollToBottom();
    } else {
      if (mounted) setState(() => _isSending = false);
    }
  }

  // ── إرسال ملف ────────────────────────────────────────────────
  Future<void> _sendFile() async {
    final result = await FilePicker.platform.pickFiles();
    if (result == null || result.files.isEmpty) return;

    final filePath = result.files.single.path;
    if (filePath == null) return;

    setState(() => _isSending = true);
    final msg = await ChatApiService.sendFileMessage(
      widget.conversationId, File(filePath), caption: result.files.single.name,
    );
    if (msg != null && mounted) {
      setState(() { _messages.add(msg); _isSending = false; });
      _scrollToBottom();
    } else {
      if (mounted) setState(() => _isSending = false);
    }
  }

  // ── تسجيل صوتي ──────────────────────────────────────────────
  Future<void> _toggleRecording() async {
    if (_isRecording) {
      // إيقاف وإرسال
      final path = await _recorder.stop();
      setState(() => _isRecording = false);
      if (path != null) {
        setState(() => _isSending = true);
        final msg = await ChatApiService.sendVoiceMessage(
          widget.conversationId, File(path), duration: '',
        );
        if (msg != null && mounted) {
          setState(() { _messages.add(msg); _isSending = false; });
          _scrollToBottom();
        } else {
          if (mounted) setState(() => _isSending = false);
        }
      }
    } else {
      // بدء التسجيل
      if (await _recorder.hasPermission()) {
        final dir = await getTemporaryDirectory();
        final path = '${dir.path}/voice_${DateTime.now().millisecondsSinceEpoch}.m4a';
        await _recorder.start(const RecordConfig(), path: path);
        setState(() => _isRecording = true);
      }
    }
  }

  // ── تشغيل صوت ────────────────────────────────────────────────
  Future<void> _playVoice(ChatMessage msg) async {
    if (_playingMessageId == msg.messageId) {
      await _audioPlayer.stop();
      setState(() => _playingMessageId = null);
    } else {
      await _audioPlayer.stop();
      await _audioPlayer.play(UrlSource(msg.mediaUrl!));
      setState(() => _playingMessageId = msg.messageId);
      _audioPlayer.onPlayerComplete.listen((_) {
        if (mounted) setState(() => _playingMessageId = null);
      });
    }
  }

  // ── حذف / تعديل ──────────────────────────────────────────────
  void _showMessageOptions(ChatMessage msg) {
    if (msg.senderId != widget.currentUserId) return;
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (_) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 8),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(width: 40, height: 4, decoration: BoxDecoration(
                color: Colors.grey[300], borderRadius: BorderRadius.circular(2),
              )),
              const SizedBox(height: 12),
              if (msg.mediaType == 'Text')
                ListTile(
                  leading: const CircleAvatar(backgroundColor: Color(0xFFE3F2FD),
                    child: Icon(Icons.edit, color: Color(0xFF075E54))),
                  title: const Text('تعديل'),
                  onTap: () { Navigator.pop(context); _showEditDialog(msg); },
                ),
              ListTile(
                leading: const CircleAvatar(backgroundColor: Color(0xFFFFEBEE),
                  child: Icon(Icons.delete, color: Colors.red)),
                title: const Text('حذف'),
                onTap: () async {
                  Navigator.pop(context);
                  final ok = await ChatApiService.deleteMessage(msg.messageId);
                  if (ok && mounted) {
                    setState(() => _messages.removeWhere((m) => m.messageId == msg.messageId));
                  }
                },
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _showEditDialog(ChatMessage msg) {
    final ctrl = TextEditingController(text: msg.content);
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const Text('تعديل الرسالة'),
        content: TextField(
          controller: ctrl, maxLines: 3, textDirection: TextDirection.rtl,
          decoration: InputDecoration(
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('إلغاء')),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFF075E54)),
            onPressed: () async {
              final ok = await ChatApiService.editMessage(msg.messageId, ctrl.text);
              if (ok && mounted) { Navigator.pop(context); _loadMessages(); }
            },
            child: const Text('حفظ', style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );
  }

  // ── البحث ─────────────────────────────────────────────────────
  Future<void> _searchMessages(String query) async {
    if (query.isEmpty) { _loadMessages(); return; }
    try {
      var results = await ChatApiService.searchMessages(widget.conversationId, query);
      results.sort((a, b) => a.sentAt.compareTo(b.sentAt));
      if (mounted) setState(() => _messages = results);
    } catch (_) {}
  }

  // ── Menu إرفاق ────────────────────────────────────────────────
  void _showAttachMenu() {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (_) => Container(
        margin: const EdgeInsets.all(16),
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(20),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
              children: [
                _attachOption(Icons.image, 'صورة', const Color(0xFF7C4DFF), () {
                  Navigator.pop(context); _sendImage();
                }),
                _attachOption(Icons.insert_drive_file, 'ملف', const Color(0xFF1DE9B6), () {
                  Navigator.pop(context); _sendFile();
                }),
                _attachOption(Icons.camera_alt, 'كاميرا', const Color(0xFFFF1744), () async {
                  Navigator.pop(context);
                  final picker = ImagePicker();
                  final picked = await picker.pickImage(source: ImageSource.camera);
                  if (picked == null) return;
                  setState(() => _isSending = true);
                  final msg = await ChatApiService.sendImageMessage(
                    widget.conversationId, File(picked.path), caption: '',
                  );
                  if (msg != null && mounted) {
                    setState(() { _messages.add(msg); _isSending = false; });
                    _scrollToBottom();
                  } else { if (mounted) setState(() => _isSending = false); }
                }),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _attachOption(IconData icon, String label, Color color, VoidCallback onTap) {
    return GestureDetector(
      onTap: onTap,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          CircleAvatar(radius: 28, backgroundColor: color, child: Icon(icon, color: Colors.white, size: 26)),
          const SizedBox(height: 8),
          Text(label, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w500)),
        ],
      ),
    );
  }

  // ── الوقت ─────────────────────────────────────────────────────
  String _formatTime(String sentAt) {
    try {
      final dt = DateTime.parse(sentAt);
      return '${dt.hour.toString().padLeft(2, '0')}:${dt.minute.toString().padLeft(2, '0')}';
    } catch (_) { return ''; }
  }

  bool _shouldShowDate(int index) {
    if (index == 0) return true;
    try {
      final curr = DateTime.parse(_messages[index].sentAt);
      final prev = DateTime.parse(_messages[index - 1].sentAt);
      return curr.day != prev.day || curr.month != prev.month || curr.year != prev.year;
    } catch (_) { return false; }
  }

  String _formatDate(String sentAt) {
    try {
      final dt = DateTime.parse(sentAt);
      final now = DateTime.now();
      if (dt.day == now.day && dt.month == now.month && dt.year == now.year) return 'اليوم';
      final yesterday = now.subtract(const Duration(days: 1));
      if (dt.day == yesterday.day && dt.month == yesterday.month) return 'أمس';
      return '${dt.year}/${dt.month}/${dt.day}';
    } catch (_) { return ''; }
  }

  // ── بناء فقاعة الرسالة ──────────────────────────────────────
  Widget _buildMessage(ChatMessage msg, int index) {
    final isMe = msg.senderId == widget.currentUserId;
    final showAvatar = !isMe && (index == 0 || _messages[index - 1].senderId != msg.senderId);

    Widget messageContent;

    if (msg.isDeleted) {
      messageContent = Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(Icons.block, size: 14, color: Colors.grey),
          const SizedBox(width: 4),
          Text('تم حذف هذه الرسالة', style: TextStyle(
            color: Colors.grey[600], fontStyle: FontStyle.italic, fontSize: 13,
          )),
        ],
      );
    } else if (msg.mediaType == 'Image' && msg.mediaUrl != null) {
      messageContent = Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(8),
            child: Image.network(msg.mediaUrl!, width: 220, fit: BoxFit.cover,
              loadingBuilder: (_, child, progress) {
                if (progress == null) return child;
                return const SizedBox(width: 220, height: 150,
                  child: Center(child: CircularProgressIndicator(strokeWidth: 2)));
              },
            ),
          ),
          if (msg.content != null && msg.content!.isNotEmpty) ...[
            const SizedBox(height: 6),
            Text(msg.content!, style: TextStyle(color: isMe ? Colors.white : Colors.black87, fontSize: 14)),
          ],
        ],
      );
    } else if (msg.mediaType == 'Voice' && msg.mediaUrl != null) {
      final isPlaying = _playingMessageId == msg.messageId;
      messageContent = Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          GestureDetector(
            onTap: () => _playVoice(msg),
            child: CircleAvatar(
              radius: 18,
              backgroundColor: isMe ? Colors.white24 : const Color(0xFF075E54).withOpacity(0.1),
              child: Icon(isPlaying ? Icons.pause : Icons.play_arrow,
                color: isMe ? Colors.white : const Color(0xFF075E54), size: 22),
            ),
          ),
          const SizedBox(width: 10),
          Flexible(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  height: 28,
                  child: Row(
                    children: List.generate(20, (i) => Container(
                      width: 3, height: (i % 3 + 1) * 6.0, margin: const EdgeInsets.symmetric(horizontal: 1),
                      decoration: BoxDecoration(
                        color: isMe ? Colors.white54 : const Color(0xFF075E54).withOpacity(0.4),
                        borderRadius: BorderRadius.circular(2),
                      ),
                    )),
                  ),
                ),
                Text('رسالة صوتية', style: TextStyle(
                  fontSize: 11, color: isMe ? Colors.white70 : Colors.grey[600],
                )),
              ],
            ),
          ),
        ],
      );
    } else if (msg.mediaType == 'File' && msg.mediaUrl != null) {
      messageContent = Container(
        padding: const EdgeInsets.all(10),
        decoration: BoxDecoration(
          color: isMe ? Colors.white12 : Colors.grey[100],
          borderRadius: BorderRadius.circular(8),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.insert_drive_file, size: 36,
              color: isMe ? Colors.white : const Color(0xFF075E54)),
            const SizedBox(width: 10),
            Flexible(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(msg.content ?? 'ملف',
                    style: TextStyle(color: isMe ? Colors.white : Colors.black87, fontWeight: FontWeight.w500),
                    maxLines: 1, overflow: TextOverflow.ellipsis,
                  ),
                  Text('ملف مرفق', style: TextStyle(fontSize: 11,
                    color: isMe ? Colors.white60 : Colors.grey[500])),
                ],
              ),
            ),
          ],
        ),
      );
    } else {
      messageContent = Text(
        msg.content ?? '',
        style: TextStyle(color: isMe ? Colors.white : Colors.black87, fontSize: 15, height: 1.3),
      );
    }

    return Padding(
      padding: EdgeInsets.only(
        left: isMe ? 64 : 8,
        right: isMe ? 8 : 64,
        top: 2, bottom: 2,
      ),
      child: Row(
        mainAxisAlignment: isMe ? MainAxisAlignment.end : MainAxisAlignment.start,
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          // صورة الطرف الآخر
          if (!isMe && showAvatar)
            Padding(
              padding: const EdgeInsets.only(right: 6, bottom: 4),
              child: CircleAvatar(
                radius: 14,
                backgroundColor: const Color(0xFFDFE5E7),
                backgroundImage: widget.otherPartyImage != null
                    ? NetworkImage(widget.otherPartyImage!)
                    : null,
                child: widget.otherPartyImage == null
                    ? const Icon(Icons.person, size: 16, color: Colors.white)
                    : null,
              ),
            )
          else if (!isMe)
            const SizedBox(width: 34),

          // فقاعة الرسالة
          Flexible(
            child: GestureDetector(
              onLongPress: () => _showMessageOptions(msg),
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                decoration: BoxDecoration(
                  color: isMe ? const Color(0xFFDCF8C6) : Colors.white,
                  borderRadius: BorderRadius.only(
                    topLeft: const Radius.circular(12),
                    topRight: const Radius.circular(12),
                    bottomLeft: isMe ? const Radius.circular(12) : const Radius.circular(0),
                    bottomRight: isMe ? const Radius.circular(0) : const Radius.circular(12),
                  ),
                  boxShadow: [
                    BoxShadow(color: Colors.black.withOpacity(0.04), blurRadius: 3, offset: const Offset(0, 1)),
                  ],
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    // اسم المرسل (للطرف الآخر فقط)
                    if (!isMe && showAvatar)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 4),
                        child: Text(msg.senderName,
                          style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: Color(0xFF075E54)),
                        ),
                      ),
                    messageContent,
                    const SizedBox(height: 3),
                    // وقت + Seen
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        if (msg.isEdited) ...[
                          Text('معدّل', style: TextStyle(fontSize: 10, color: Colors.grey[500])),
                          const SizedBox(width: 4),
                        ],
                        Text(_formatTime(msg.sentAt),
                          style: TextStyle(fontSize: 10, color: Colors.grey[500])),
                        if (isMe) ...[
                          const SizedBox(width: 3),
                          Icon(
                            msg.isRead ? Icons.done_all : Icons.done,
                            size: 15,
                            color: msg.isRead ? const Color(0xFF53BDEB) : Colors.grey[400],
                          ),
                        ],
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ── البناء الرئيسي ──────────────────────────────────────────
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        backgroundColor: const Color(0xFF075E54),
        foregroundColor: Colors.white,
        leadingWidth: 30,
        titleSpacing: 0,
        title: _isSearching
            ? TextField(
                controller: _searchController,
                autofocus: true,
                style: const TextStyle(color: Colors.white),
                decoration: const InputDecoration(
                  hintText: 'بحث في الرسائل...',
                  hintStyle: TextStyle(color: Colors.white54),
                  border: InputBorder.none,
                ),
                onSubmitted: _searchMessages,
              )
            : InkWell(
                onTap: () {}, // يمكن فتح معلومات المحادثة
                child: Row(
                  children: [
                    CircleAvatar(
                      radius: 18,
                      backgroundColor: const Color(0xFFDFE5E7),
                      backgroundImage: widget.otherPartyImage != null
                          ? NetworkImage(widget.otherPartyImage!)
                          : null,
                      child: widget.otherPartyImage == null
                          ? const Icon(Icons.person, size: 20, color: Colors.white)
                          : null,
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(widget.title, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600)),
                          if (widget.otherPartyType != null)
                            Text(widget.otherPartyType == 'Pharmacy' ? 'صيدلية' : 'مريض',
                              style: const TextStyle(fontSize: 12, color: Colors.white70)),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
        actions: [
          IconButton(
            icon: Icon(_isSearching ? Icons.close : Icons.search),
            onPressed: () {
              setState(() {
                _isSearching = !_isSearching;
                if (!_isSearching) { _searchController.clear(); _loadMessages(); }
              });
            },
          ),
        ],
      ),
      // خلفية واتساب
      body: Container(
        decoration: const BoxDecoration(
          image: DecorationImage(
            image: AssetImage('assets/images/chat_bg.png'), // لو مفيش صورة، هتظهر اللون
            fit: BoxFit.cover,
            opacity: 0.06,
          ),
          color: Color(0xFFECE5DD),
        ),
        child: Column(
          children: [
            // الرسائل
            Expanded(
              child: _isLoading
                  ? const Center(child: CircularProgressIndicator(color: Color(0xFF075E54)))
                  : _messages.isEmpty
                      ? Center(
                          child: Container(
                            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
                            decoration: BoxDecoration(
                              color: const Color(0xFFE1F3FB),
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: const Text('ابدأ المحادثة بإرسال رسالة 👋',
                              style: TextStyle(color: Color(0xFF54656F), fontSize: 13)),
                          ),
                        )
                      : ListView.builder(
                          controller: _scrollController,
                          padding: const EdgeInsets.symmetric(vertical: 8),
                          itemCount: _messages.length,
                          itemBuilder: (context, index) {
                            return Column(
                              children: [
                                // فاصل التاريخ
                                if (_shouldShowDate(index))
                                  Container(
                                    margin: const EdgeInsets.symmetric(vertical: 10),
                                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
                                    decoration: BoxDecoration(
                                      color: const Color(0xFFE1F3FB),
                                      borderRadius: BorderRadius.circular(8),
                                    ),
                                    child: Text(_formatDate(_messages[index].sentAt),
                                      style: TextStyle(fontSize: 12, color: Colors.grey[700])),
                                  ),
                                _buildMessage(_messages[index], index),
                              ],
                            );
                          },
                        ),
            ),

            // ── شريط الإدخال (واتساب) ──────────────────────────
            Container(
              color: const Color(0xFFF0F0F0),
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 6),
              child: Row(
                children: [
                  // Emoji (placeholder)
                  const SizedBox(width: 4),

                  // حقل الإدخال
                  Expanded(
                    child: Container(
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(24),
                      ),
                      child: Row(
                        children: [
                          // Emoji
                          IconButton(
                            icon: const Icon(Icons.emoji_emotions_outlined, color: Color(0xFF54656F)),
                            iconSize: 24,
                            onPressed: () {},
                          ),
                          Expanded(
                            child: TextField(
                              controller: _msgController,
                              textDirection: TextDirection.rtl,
                              maxLines: 4,
                              minLines: 1,
                              decoration: const InputDecoration(
                                hintText: 'رسالة',
                                hintTextDirection: TextDirection.rtl,
                                border: InputBorder.none,
                                contentPadding: EdgeInsets.symmetric(vertical: 10),
                              ),
                              onSubmitted: (_) => _sendText(),
                            ),
                          ),
                          // مرفقات
                          IconButton(
                            icon: const Icon(Icons.attach_file, color: Color(0xFF54656F)),
                            iconSize: 22,
                            onPressed: _showAttachMenu,
                          ),
                          // كاميرا
                          if (_msgController.text.isEmpty)
                            IconButton(
                              icon: const Icon(Icons.camera_alt, color: Color(0xFF54656F)),
                              iconSize: 22,
                              onPressed: _sendImage,
                            ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(width: 6),

                  // زر إرسال / تسجيل صوت
                  GestureDetector(
                    onTap: _msgController.text.isNotEmpty ? _sendText : _toggleRecording,
                    child: CircleAvatar(
                      radius: 24,
                      backgroundColor: const Color(0xFF075E54),
                      child: _isSending
                          ? const SizedBox(width: 20, height: 20,
                              child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                          : Icon(
                              _msgController.text.isNotEmpty
                                  ? Icons.send
                                  : (_isRecording ? Icons.stop : Icons.mic),
                              color: Colors.white,
                              size: 22,
                            ),
                    ),
                  ),
                ],
              ),
            ),

            // بار التسجيل
            if (_isRecording)
              Container(
                color: const Color(0xFF075E54),
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                child: const Row(
                  children: [
                    Icon(Icons.fiber_manual_record, color: Colors.red, size: 14),
                    SizedBox(width: 8),
                    Text('جاري التسجيل... اضغط الزر للإيقاف والإرسال',
                      style: TextStyle(color: Colors.white, fontSize: 13)),
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }
}