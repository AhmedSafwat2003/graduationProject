// lib/features/patient/pharmacy_finder/patient_chat_list_page.dart

import 'dart:async';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:image_picker/image_picker.dart';
import 'package:file_picker/file_picker.dart';
import 'package:intl/intl.dart';
import 'package:record/record.dart';
import 'package:path_provider/path_provider.dart';
import 'package:audioplayers/audioplayers.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'patient_pharmacy_api_service.dart';

// ══════════════════════════════════════════════════════════════
// CHAT LIST PAGE
// ══════════════════════════════════════════════════════════════
class PatientChatListPage extends StatefulWidget {
  final String? autoOpenPharmacyId;
  final String? autoOpenPharmacyName;
  final String? autoOpenPharmacyImage;

  const PatientChatListPage({
    super.key,
    this.autoOpenPharmacyId,
    this.autoOpenPharmacyName,
    this.autoOpenPharmacyImage,
  });

  @override
  State<PatientChatListPage> createState() => PatientChatListPageState();

  // ✅ static helper — أفاتار مع صورة حقيقية أو حروف أولية ثنائية
  static Widget buildAvatar(String? imgUrl, String name,
      {double radius = 24}) {
    const primary = Color(0xFF0165FB);
    final hasImg  = imgUrl != null && imgUrl.isNotEmpty;
    return CircleAvatar(
      radius:          radius,
      backgroundColor: const Color(0xFFE8F0FE),
      child: ClipOval(
        child: hasImg
            ? Image.network(
                imgUrl,
                width:        radius * 2,
                height:       radius * 2,
                fit:          BoxFit.cover,
                errorBuilder: (_, __, ___) =>
                    _initials(name, radius, primary),
              )
            : _initials(name, radius, primary),
      ),
    );
  }

  // ✅ حروف أولية ثنائية (أول حرفين من الاسم)
  static Widget _initials(String name, double radius, Color color) {
    final parts   = name.trim().split(' ');
    final letters = parts.length >= 2 &&
            parts[0].isNotEmpty &&
            parts[1].isNotEmpty
        ? '${parts[0][0]}${parts[1][0]}'.toUpperCase()
        : (name.isNotEmpty ? name[0].toUpperCase() : '؟');
    return SizedBox(
      width:  radius * 2,
      height: radius * 2,
      child: Center(
        child: Text(
          letters,
          style: TextStyle(
            color:      color,
            fontWeight: FontWeight.bold,
            fontSize:   radius * 0.7,
          ),
        ),
      ),
    );
  }
}

class PatientChatListPageState extends State<PatientChatListPage> {
  static const Color _primary = Color(0xFF0165FB);

  List<Map<String, dynamic>> _conversations = [];
  bool _loadingList = true;

  // ✅ كاش محلي: conversationId → pharmacyImage URL
  //    يُحفظ في SharedPreferences عشان يستمر بين الجلسات
  final Map<String, String> _imgCache = {};

  @override
  void initState() {
    super.initState();
    _loadImgCache().then((_) => _loadConversations());
  }

  // ✅ تحميل الكاش من SharedPreferences
  Future<void> _loadImgCache() async {
    final prefs = await SharedPreferences.getInstance();
    final keys  = prefs.getKeys()
        .where((k) => k.startsWith('chat_img_'));
    for (final k in keys) {
      final convId = k.replaceFirst('chat_img_', '');
      final img    = prefs.getString(k) ?? '';
      if (img.isNotEmpty) _imgCache[convId] = img;
    }
  }

  // ✅ حفظ صورة محادثة في الكاش
  Future<void> _saveImgToCache(String convId, String imgUrl) async {
    if (imgUrl.isEmpty) return;
    _imgCache[convId] = imgUrl;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('chat_img_$convId', imgUrl);
  }

  Future<void> _loadConversations() async {
    if (!mounted) return;
    setState(() => _loadingList = true);
    final data = await PatientPharmacyApiService.getConversations();
    if (mounted) {
      setState(() {
        _conversations = data;
        _loadingList   = false;
      });
    }
  }

  /// يُستدعى من NearestPharmaciesPage بعد ضغط زر الشات
  Future<void> openOrCreateChat(
    String pharmacyId,
    String pharmacyName, {
    String? pharmacyImage,
  }) async {
    if (!mounted) return;

    // جلب أو إنشاء المحادثة
    final convId =
        await PatientPharmacyApiService.getOrCreateConversation(pharmacyId);
    if (!mounted) return;

    final resolvedConvId = convId ?? 'mock-$pharmacyId';

    // ✅ جلب الصورة: من الـ API → من الكاش المحلي → من pharmacyImage المُمرَّر
    String? imgUrl = _conversations
        .firstWhere(
          (c) => c['conversationId'] == resolvedConvId,
          orElse: () => {},
        )['otherPartyImage'] as String?;

    imgUrl = (imgUrl != null && imgUrl.isNotEmpty)
        ? imgUrl
        : (_imgCache[resolvedConvId]?.isNotEmpty == true
            ? _imgCache[resolvedConvId]
            : pharmacyImage);

    // ✅ حفظ الصورة في الكاش المحلي للاستخدام لاحقاً
    if (imgUrl != null && imgUrl.isNotEmpty) {
      await _saveImgToCache(resolvedConvId, imgUrl);
    }

    _navigateToChatWindow(
      convId:       resolvedConvId,
      pharmacyName: pharmacyName,
      pharmacyImg:  imgUrl,
    );
  }

  void _navigateToChatWindow({
    required String convId,
    required String pharmacyName,
    String?         pharmacyImg,
  }) {
    Navigator.of(context)
        .push(MaterialPageRoute(
          builder: (_) => _ChatWindow(
            conversationId: convId,
            pharmacyName:   pharmacyName,
            pharmacyImg:    pharmacyImg,
          ),
        ))
        .then((_) => _loadConversations());
  }

  @override
  Widget build(BuildContext context) {
    if (_loadingList) {
      return const Center(
          child: CircularProgressIndicator(color: _primary));
    }
    if (_conversations.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(Icons.chat_bubble_outline,
                size: 52, color: Colors.grey),
            const SizedBox(height: 10),
            Text('لا توجد محادثات بعد',
                style: GoogleFonts.cairo(
                    fontSize: 15, color: Colors.grey)),
            const SizedBox(height: 4),
            Text('ابدأ محادثة من صفحة الصيدليات',
                style: GoogleFonts.cairo(
                    fontSize: 13, color: Colors.grey.shade400)),
          ],
        ),
      );
    }

    return RefreshIndicator(
      onRefresh: _loadConversations,
      color: _primary,
      child: ListView.separated(
        itemCount:       _conversations.length,
        separatorBuilder: (_, __) =>
            Divider(height: 0, color: Colors.grey.shade100),
        itemBuilder: (_, i) => _tile(_conversations[i]),
      ),
    );
  }

  Widget _tile(Map<String, dynamic> c) {
    final name    = c['otherPartyName']  ?? 'صيدلية';
    final preview = c['lastMessage']     ?? 'لا توجد رسائل بعد';
    final convId  = c['conversationId']  ?? '';
    final unread  = (c['unreadCount']    as int? ?? 0);
    final rawTime = c['lastMessageTime'] as String?;
    final timeStr = rawTime != null
        ? DateFormat('hh:mm a').format(DateTime.parse(rawTime))
        : '';

    // ✅ الصورة: من الـ API أولاً، ثم من الكاش المحلي
    final apiImg   = c['otherPartyImage'] as String?;
    final imgUrl   = (apiImg != null && apiImg.isNotEmpty)
        ? apiImg
        : _imgCache[convId];

    return InkWell(
      onTap: () => _navigateToChatWindow(
        convId:       convId,
        pharmacyName: name,
        pharmacyImg:  imgUrl,
      ),
      child: Padding(
        padding:
            const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
        child: Row(
          children: [
            // ✅ صورة الصيدلية الحقيقية في القائمة
            PatientChatListPage.buildAvatar(imgUrl, name, radius: 24),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // ✅ الاسم الثنائي كامل
                  Text(name,
                      style: GoogleFonts.cairo(
                          fontSize:   15,
                          fontWeight: FontWeight.w600)),
                  const SizedBox(height: 2),
                  Text(preview,
                      style: GoogleFonts.cairo(
                          fontSize: 13,
                          color:    Colors.grey.shade600),
                      maxLines:  1,
                      overflow:  TextOverflow.ellipsis),
                ],
              ),
            ),
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                if (timeStr.isNotEmpty)
                  Text(timeStr,
                      style: GoogleFonts.cairo(
                          fontSize: 11,
                          color:    Colors.grey.shade500)),
                if (unread > 0) ...[
                  const SizedBox(height: 4),
                  CircleAvatar(
                    radius:          9,
                    backgroundColor: _primary,
                    child: Text('$unread',
                        style: const TextStyle(
                            color: Colors.white, fontSize: 10)),
                  ),
                ],
              ],
            ),
          ],
        ),
      ),
    );
  }
}

// ══════════════════════════════════════════════════════════════
// CHAT WINDOW
// ══════════════════════════════════════════════════════════════
class _ChatWindow extends StatefulWidget {
  final String  conversationId;
  final String  pharmacyName;
  final String? pharmacyImg; // ✅ صورة الصيدلية

  const _ChatWindow({
    required this.conversationId,
    required this.pharmacyName,
    this.pharmacyImg,
  });

  @override
  State<_ChatWindow> createState() => _ChatWindowState();
}

class _ChatWindowState extends State<_ChatWindow> {
  static const Color  _primary = Color(0xFF0165FB);
  static const String _myId    = '65eafbe1-0402-456d-b24a-7b190601fc3b';

  List<Map<String, dynamic>> _messages = [];
  bool _loading   = true;
  bool _sending   = false;
  bool _searching = false;

  // ── Voice ──
  final AudioRecorder _recorder    = AudioRecorder();
  final AudioPlayer   _audioPlayer = AudioPlayer();
  bool    _isRecording         = false;
  String? _currentPlayingMsgId;
  int     _recordSeconds       = 0;
  Timer?  _recordTimer;

  final _inputCtrl  = TextEditingController();
  final _searchCtrl = TextEditingController();
  final _scrollCtrl = ScrollController();
  Timer? _pollTimer;

  bool get _isMock => widget.conversationId.startsWith('mock-');

  @override
  void initState() {
    super.initState();
    _loadMessages();
    if (!_isMock) _startPolling();
    _audioPlayer.onPlayerComplete.listen((_) {
      if (mounted) setState(() => _currentPlayingMsgId = null);
    });
  }

  @override
  void dispose() {
    _pollTimer?.cancel();
    _recordTimer?.cancel();
    _recorder.dispose();
    _audioPlayer.dispose();
    _inputCtrl.dispose();
    _searchCtrl.dispose();
    _scrollCtrl.dispose();
    super.dispose();
  }

  Future<void> _loadMessages() async {
    if (_isMock) { setState(() => _loading = false); return; }
    setState(() => _loading = true);
    final msgs = await PatientPharmacyApiService.getMessages(
        conversationId: widget.conversationId);
    if (mounted) {
      setState(() { _messages = msgs; _loading = false; });
      _scrollToBottom();
    }
  }

  void _startPolling() {
    _pollTimer = Timer.periodic(const Duration(seconds: 5), (_) async {
      if (!mounted) return;
      final msgs = await PatientPharmacyApiService.getMessages(
          conversationId: widget.conversationId);
      if (mounted) {
        final prevLen = _messages.length;
        setState(() => _messages = msgs);
        if (msgs.length != prevLen) _scrollToBottom();
      }
    });
  }

  void _scrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scrollCtrl.hasClients) {
        _scrollCtrl.animateTo(
          _scrollCtrl.position.maxScrollExtent,
          duration: const Duration(milliseconds: 300),
          curve:    Curves.easeOut,
        );
      }
    });
  }

  Future<void> _sendText() async {
    final text = _inputCtrl.text.trim();
    if (text.isEmpty || _sending) return;
    _inputCtrl.clear();
    setState(() => _sending = true);

    final tmp = _tmpMsg(content: text, mediaType: 'Text');
    setState(() => _messages.add(tmp));
    _scrollToBottom();

    if (!_isMock) {
      final res = await PatientPharmacyApiService.sendMessage(
          conversationId: widget.conversationId, text: text);
      if (res != null && mounted) {
        setState(() {
          final i = _messages
              .indexWhere((m) => m['messageId'] == tmp['messageId']);
          if (i != -1) _messages[i] = res;
        });
      }
    }
    if (mounted) setState(() => _sending = false);
  }

  Future<void> _sendImage() async {
    final picked = await ImagePicker()
        .pickImage(source: ImageSource.gallery, imageQuality: 80);
    if (picked == null || !mounted) return;

    final file = File(picked.path);
    final tmp  = _tmpMsg(mediaType: 'Image', mediaUrl: picked.path);
    setState(() { _messages.add(tmp); _sending = true; });
    _scrollToBottom();

    if (!_isMock) {
      final res = await PatientPharmacyApiService.sendImageMessage(
          conversationId: widget.conversationId, image: file);
      if (res != null && mounted) {
        setState(() {
          final i = _messages
              .indexWhere((m) => m['messageId'] == tmp['messageId']);
          if (i != -1) _messages[i] = res;
        });
      }
    }
    if (mounted) setState(() => _sending = false);
  }

  Future<void> _sendFile() async {
    final result =
        await FilePicker.platform.pickFiles(type: FileType.any);
    if (result == null || result.files.isEmpty || !mounted) return;

    final filePath = result.files.single.path!;
    final fileName = result.files.single.name;
    final tmp      = _tmpMsg(mediaType: 'File', content: fileName);
    setState(() { _messages.add(tmp); _sending = true; });
    _scrollToBottom();

    if (!_isMock) {
      final res = await PatientPharmacyApiService.sendFileMessage(
          conversationId: widget.conversationId,
          file:           File(filePath));
      if (res != null && mounted) {
        setState(() {
          final i = _messages
              .indexWhere((m) => m['messageId'] == tmp['messageId']);
          if (i != -1) _messages[i] = res;
        });
      }
    }
    if (mounted) setState(() => _sending = false);
  }

  Future<void> _startRecording() async {
    final hasPerm = await _recorder.hasPermission();
    if (!hasPerm) return;
    final dir  = await getTemporaryDirectory();
    final path =
        '${dir.path}/voice_${DateTime.now().millisecondsSinceEpoch}.m4a';
    await _recorder.start(const RecordConfig(), path: path);
    setState(() { _isRecording = true; _recordSeconds = 0; });
    _recordTimer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted) setState(() => _recordSeconds++);
    });
  }

  Future<void> _stopRecordingAndSend() async {
    _recordTimer?.cancel();
    if (!_isRecording) return;
    final path = await _recorder.stop();
    final secs = _recordSeconds;
    setState(() { _isRecording = false; _recordSeconds = 0; });
    if (path == null || !mounted) return;

    final tmp = _tmpMsg(mediaType: 'Voice');
    setState(() { _messages.add(tmp); _sending = true; });
    _scrollToBottom();

    if (!_isMock) {
      final res = await PatientPharmacyApiService.sendVoiceMessage(
        conversationId: widget.conversationId,
        voiceFile:      File(path),
        duration:       secs.toString(),
      );
      if (res != null && mounted) {
        setState(() {
          final i = _messages
              .indexWhere((m) => m['messageId'] == tmp['messageId']);
          if (i != -1) _messages[i] = res;
        });
      }
    }
    if (mounted) setState(() => _sending = false);
  }

  Future<void> _cancelRecording() async {
    _recordTimer?.cancel();
    await _recorder.stop();
    setState(() { _isRecording = false; _recordSeconds = 0; });
  }

  Future<void> _toggleVoice(String msgId, String url) async {
    if (_currentPlayingMsgId == msgId) {
      await _audioPlayer.stop();
      setState(() => _currentPlayingMsgId = null);
    } else {
      setState(() => _currentPlayingMsgId = msgId);
      await _audioPlayer.play(UrlSource(url));
    }
  }

  Future<void> _deleteMessage(String msgId) async {
    final ok = await PatientPharmacyApiService.deleteMessage(msgId);
    if (ok && mounted) {
      setState(() =>
          _messages.removeWhere((m) => m['messageId'] == msgId));
    }
  }

  void _showEditDialog(String msgId, String current) {
    final ctrl = TextEditingController(text: current);
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        title:   Text('تعديل الرسالة', style: GoogleFonts.cairo()),
        content: TextField(
          controller: ctrl,
          style: GoogleFonts.cairo(),
          decoration: InputDecoration(
              border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(8))),
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(context),
              child: Text('إلغاء',
                  style: GoogleFonts.cairo(color: Colors.grey))),
          ElevatedButton(
            style:
                ElevatedButton.styleFrom(backgroundColor: _primary),
            onPressed: () async {
              Navigator.pop(context);
              final newText = ctrl.text.trim();
              if (newText.isEmpty || newText == current) return;
              final ok = await PatientPharmacyApiService.editMessage(
                  msgId, newText);
              if (ok && mounted) {
                setState(() {
                  final i = _messages
                      .indexWhere((m) => m['messageId'] == msgId);
                  if (i != -1) {
                    _messages[i] = Map.from(_messages[i])
                      ..['content']  = newText
                      ..['isEdited'] = true;
                  }
                });
              }
            },
            child: Text('حفظ',
                style: GoogleFonts.cairo(color: Colors.white)),
          ),
        ],
      ),
    );
  }

  void _showMsgOptions(String msgId, String content) {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
          borderRadius:
              BorderRadius.vertical(top: Radius.circular(16))),
      builder: (_) => Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width:  40,
            height: 4,
            margin: const EdgeInsets.only(top: 10),
            decoration: BoxDecoration(
                color:        Colors.grey.shade300,
                borderRadius: BorderRadius.circular(2)),
          ),
          ListTile(
            leading:
                const Icon(Icons.edit_outlined, color: Colors.blue),
            title: Text('تعديل الرسالة', style: GoogleFonts.cairo()),
            onTap: () {
              Navigator.pop(context);
              _showEditDialog(msgId, content);
            },
          ),
          ListTile(
            leading: const Icon(Icons.delete_outline, color: Colors.red),
            title: Text('حذف الرسالة',
                style: GoogleFonts.cairo(color: Colors.red)),
            onTap: () {
              Navigator.pop(context);
              _deleteMessage(msgId);
            },
          ),
          const SizedBox(height: 8),
        ],
      ),
    );
  }

  void _openImage(String url) {
    Navigator.push(
        context,
        MaterialPageRoute(
            builder: (_) => _FullImagePage(imageUrl: url)));
  }

  Map<String, dynamic> _tmpMsg({
    String? content,
    String  mediaType = 'Text',
    String? mediaUrl,
  }) =>
      {
        'messageId':  'tmp-${DateTime.now().millisecondsSinceEpoch}',
        'senderId':   _myId,
        'senderName': 'أنت',
        'content':    content,
        'mediaType':  mediaType,
        'mediaUrl':   mediaUrl,
        'sentAt':     DateTime.now().toIso8601String(),
        'isEdited':   false,
        'isDeleted':  false,
        'isRead':     false,
      };

  // ════════════════════════════
  // BUILD
  // ════════════════════════════
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF5F5F5),
      body: Column(
        children: [
          _buildTopBar(),
          if (_searching) _buildSearchBar(),
          Expanded(child: _buildMessages()),
          if (_isRecording)  _buildRecordingBar(),
          if (!_isRecording) _buildInputBar(),
        ],
      ),
    );
  }

  // ✅ Top bar مع صورة الصيدلية الحقيقية والاسم الثنائي
  Widget _buildTopBar() {
    return Container(
      color: _primary,
      padding: EdgeInsets.only(
        top:    MediaQuery.of(context).padding.top + 6,
        bottom: 10,
        left:   8,
        right:  8,
      ),
      child: Row(
        children: [
          IconButton(
            icon:      const Icon(Icons.arrow_back, color: Colors.white),
            onPressed: () => Navigator.pop(context),
          ),
          const SizedBox(width: 2),
          // ✅ صورة الصيدلية الحقيقية في الـ top bar
          PatientChatListPage.buildAvatar(
            widget.pharmacyImg,
            widget.pharmacyName,
            radius: 20,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // ✅ الاسم الثنائي كامل
                Text(
                  widget.pharmacyName,
                  style: GoogleFonts.cairo(
                      color:      Colors.white,
                      fontSize:   15,
                      fontWeight: FontWeight.w600),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                Text('متصل الآن',
                    style: GoogleFonts.cairo(
                        color: Colors.white70, fontSize: 11)),
              ],
            ),
          ),
          IconButton(
            icon: Icon(
                _searching ? Icons.close : Icons.search,
                color: Colors.white),
            onPressed: () => setState(() {
              _searching = !_searching;
              if (!_searching) _searchCtrl.clear();
            }),
          ),
        ],
      ),
    );
  }

  Widget _buildSearchBar() {
    return Container(
      color:   Colors.white,
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      child: TextField(
        controller: _searchCtrl,
        autofocus:  true,
        style:      GoogleFonts.cairo(fontSize: 13),
        decoration: InputDecoration(
          hintText:   'ابحث في الرسائل...',
          hintStyle:  GoogleFonts.cairo(
              color: Colors.grey, fontSize: 13),
          prefixIcon: const Icon(Icons.search,
              size: 18, color: Colors.grey),
          filled:    true,
          fillColor: Colors.grey.shade100,
          border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(20),
              borderSide:   BorderSide.none),
          contentPadding:
              const EdgeInsets.symmetric(vertical: 8),
        ),
        onChanged: (_) => setState(() {}),
      ),
    );
  }

  Widget _buildMessages() {
    if (_loading) {
      return const Center(
          child: CircularProgressIndicator(color: _primary));
    }
    final query    = _searchCtrl.text.trim().toLowerCase();
    final filtered = query.isEmpty
        ? _messages
        : _messages
            .where((m) => (m['content'] ?? '')
                .toString()
                .toLowerCase()
                .contains(query))
            .toList();

    if (filtered.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(Icons.chat_bubble_outline,
                size: 50, color: Colors.grey),
            const SizedBox(height: 10),
            Text(
              query.isEmpty
                  ? 'ابدأ المحادثة مع ${widget.pharmacyName}'
                  : 'لا توجد رسائل تطابق البحث',
              style:
                  GoogleFonts.cairo(fontSize: 14, color: Colors.grey),
            ),
          ],
        ),
      );
    }

    return ListView.builder(
      controller:  _scrollCtrl,
      padding:     const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      itemCount:   filtered.length,
      itemBuilder: (_, i) => _bubble(filtered[i]),
    );
  }

  Widget _buildRecordingBar() {
    return Container(
      padding: const EdgeInsets.fromLTRB(12, 10, 12, 10),
      decoration: BoxDecoration(
        color:  Colors.red.shade50,
        border: Border(top: BorderSide(color: Colors.red.shade200)),
      ),
      child: Row(
        children: [
          IconButton(
            onPressed: _cancelRecording,
            icon:      const Icon(Icons.delete_outline, color: Colors.red),
            tooltip:   'إلغاء',
          ),
          Expanded(
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Icon(Icons.fiber_manual_record,
                    color: Colors.red, size: 14),
                const SizedBox(width: 6),
                Text(
                  'جاري التسجيل... ${_recordSeconds}s',
                  style: GoogleFonts.cairo(
                      color:      Colors.red,
                      fontWeight: FontWeight.w600,
                      fontSize:   14),
                ),
              ],
            ),
          ),
          GestureDetector(
            onTap: _stopRecordingAndSend,
            child: Container(
              width:  44,
              height: 44,
              decoration: const BoxDecoration(
                  color: Colors.red, shape: BoxShape.circle),
              child: const Icon(Icons.send,
                  color: Colors.white, size: 20),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildInputBar() {
    return Container(
      padding: const EdgeInsets.fromLTRB(6, 6, 6, 10),
      decoration: BoxDecoration(
        color:  Colors.white,
        border: Border(top: BorderSide(color: Colors.grey.shade200)),
      ),
      child: Row(
        children: [
          _iconBtn(Icons.image_outlined,       _sendImage),
          _iconBtn(Icons.attach_file_outlined, _sendFile),
          Expanded(
            child: Container(
              decoration: BoxDecoration(
                color:        Colors.grey.shade100,
                borderRadius: BorderRadius.circular(22),
                border:       Border.all(color: Colors.grey.shade300),
              ),
              child: TextField(
                controller:  _inputCtrl,
                maxLines:    4,
                minLines:    1,
                style:       GoogleFonts.cairo(fontSize: 14),
                decoration:  InputDecoration(
                  hintText:       'اكتب رسالة...',
                  hintStyle:      GoogleFonts.cairo(
                      color: Colors.grey, fontSize: 13),
                  border:         InputBorder.none,
                  contentPadding: const EdgeInsets.symmetric(
                      horizontal: 14, vertical: 9),
                ),
                onSubmitted: (_) => _sendText(),
              ),
            ),
          ),
          const SizedBox(width: 6),
          // زر إرسال
          GestureDetector(
            onTap: _sendText,
            child: Container(
              width:  40,
              height: 40,
              decoration: const BoxDecoration(
                  color: _primary, shape: BoxShape.circle),
              child: _sending
                  ? const Padding(
                      padding: EdgeInsets.all(10),
                      child: CircularProgressIndicator(
                          color: Colors.white, strokeWidth: 2))
                  : const Icon(Icons.send,
                      color: Colors.white, size: 18),
            ),
          ),
          const SizedBox(width: 4),
          // ✅ زر التسجيل الصوتي — اضغط مطوّل للتسجيل
          GestureDetector(
            onLongPressStart: (_) => _startRecording(),
            onLongPressEnd:   (_) => _stopRecordingAndSend(),
            child: Container(
              width:  40,
              height: 40,
              decoration: BoxDecoration(
                  color: Colors.grey.shade200, shape: BoxShape.circle),
              child: Icon(Icons.mic,
                  color: Colors.grey.shade700, size: 20),
            ),
          ),
        ],
      ),
    );
  }

  Widget _iconBtn(IconData icon, VoidCallback onTap) => IconButton(
        icon:        Icon(icon, color: Colors.grey.shade600, size: 22),
        onPressed:   onTap,
        padding:     EdgeInsets.zero,
        constraints: const BoxConstraints(minWidth: 36, minHeight: 36),
      );

  // ════════════════════════════
  // MESSAGE BUBBLE
  // ════════════════════════════
  Widget _bubble(Map<String, dynamic> m) {
    final isSent     = m['senderId']   == _myId;
    final isTmp      = (m['messageId'] as String).startsWith('tmp');
    final mediaType  = m['mediaType']  ?? 'Text';
    final mediaUrl   = m['mediaUrl']   as String?;
    final content    = m['content']    as String?;
    final isEdited   = m['isEdited']   == true;
    final msgId      = m['messageId']  as String;
    final senderName = m['senderName'] as String? ?? '';
    final rawTime    = m['sentAt']     as String?;
    final timeStr    = rawTime != null
        ? DateFormat('hh:mm a').format(DateTime.parse(rawTime))
        : '';

    Widget body;

    if (mediaType == 'Image' && mediaUrl != null) {
      body = GestureDetector(
        onTap: () => _openImage(mediaUrl),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(10),
          child: mediaUrl.startsWith('/')
              ? Image.file(File(mediaUrl),
                  width: 200, height: 160, fit: BoxFit.cover)
              : Image.network(
                  mediaUrl,
                  width:  200,
                  height: 160,
                  fit:    BoxFit.cover,
                  loadingBuilder: (_, child, prog) => prog == null
                      ? child
                      : const SizedBox(
                          width: 200, height: 160,
                          child: Center(
                              child: CircularProgressIndicator(
                                  color: _primary,
                                  strokeWidth: 2))),
                  errorBuilder: (_, __, ___) => const Icon(
                      Icons.broken_image,
                      size: 40, color: Colors.grey),
                ),
        ),
      );
    } else if (mediaType == 'File') {
      body = Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(Icons.insert_drive_file_outlined,
              color: Colors.white70, size: 20),
          const SizedBox(width: 6),
          Flexible(
            child: Text(content ?? 'ملف مرفق',
                style: GoogleFonts.cairo(
                    fontSize: 13, color: Colors.white),
                maxLines: 2,
                overflow: TextOverflow.ellipsis),
          ),
        ],
      );
    } else if (mediaType == 'Voice' && mediaUrl != null) {
      // ✅ مشغّل صوتي مع موجة بصرية
      final isPlaying = _currentPlayingMsgId == msgId;
      body = GestureDetector(
        onTap: () => _toggleVoice(msgId, mediaUrl),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width:  36,
              height: 36,
              decoration: BoxDecoration(
                color: isSent
                    ? Colors.white.withOpacity(0.25)
                    : _primary.withOpacity(0.12),
                shape: BoxShape.circle,
              ),
              child: Icon(
                isPlaying ? Icons.pause : Icons.play_arrow,
                color: isSent ? Colors.white : _primary,
                size:  20,
              ),
            ),
            const SizedBox(width: 8),
            Flexible(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: List.generate(12, (i) => Container(
                      width:  3,
                      height: (i % 3 == 0)
                          ? 16.0
                          : (i % 3 == 1 ? 10.0 : 6.0),
                      margin: const EdgeInsets.symmetric(
                          horizontal: 1),
                      decoration: BoxDecoration(
                        color: isSent
                            ? Colors.white.withOpacity(
                                isPlaying ? 1.0 : 0.6)
                            : _primary.withOpacity(
                                isPlaying ? 1.0 : 0.4),
                        borderRadius: BorderRadius.circular(2),
                      ),
                    )),
                  ),
                  const SizedBox(height: 4),
                  Text('رسالة صوتية',
                      style: GoogleFonts.cairo(
                          fontSize: 11,
                          color:    isSent
                              ? Colors.white70
                              : Colors.grey)),
                ],
              ),
            ),
          ],
        ),
      );
    } else if (mediaType == 'Voice') {
      body = Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(Icons.mic, color: Colors.white70, size: 20),
          const SizedBox(width: 6),
          Text('رسالة صوتية',
              style: GoogleFonts.cairo(
                  fontSize: 13, color: Colors.white)),
        ],
      );
    } else {
      body = Text(
        content ?? '',
        style: GoogleFonts.cairo(
          fontSize: 14,
          color:    isSent ? Colors.white : Colors.black87,
          height:   1.45,
        ),
      );
    }

    return GestureDetector(
      onLongPress: (isSent && !isTmp && mediaType == 'Text')
          ? () => _showMsgOptions(msgId, content ?? '')
          : null,
      child: Align(
        alignment:
            isSent ? Alignment.centerRight : Alignment.centerLeft,
        child: Column(
          crossAxisAlignment: isSent
              ? CrossAxisAlignment.end
              : CrossAxisAlignment.start,
          children: [
            // ✅ اسم المرسل فوق الفقاعة (للرسائل الواردة فقط)
            if (!isSent && senderName.isNotEmpty)
              Padding(
                padding: const EdgeInsets.only(
                    right: 10, left: 10, bottom: 2),
                child: Text(
                  senderName,
                  style: GoogleFonts.cairo(
                      fontSize:   11,
                      color:      Colors.grey.shade500,
                      fontWeight: FontWeight.w500),
                ),
              ),
            Container(
              margin:      const EdgeInsets.symmetric(vertical: 3),
              constraints: BoxConstraints(
                  maxWidth:
                      MediaQuery.of(context).size.width * 0.74),
              padding: const EdgeInsets.symmetric(
                  horizontal: 12, vertical: 9),
              decoration: BoxDecoration(
                color: isSent ? _primary : Colors.white,
                borderRadius: BorderRadius.only(
                  topLeft:     const Radius.circular(14),
                  topRight:    const Radius.circular(14),
                  bottomLeft:  Radius.circular(isSent ? 14 : 3),
                  bottomRight: Radius.circular(isSent ? 3 : 14),
                ),
                border: isSent
                    ? null
                    : Border.all(color: Colors.grey.shade200),
                boxShadow: [
                  BoxShadow(
                      color:      Colors.black.withOpacity(0.05),
                      blurRadius: 4,
                      offset:     const Offset(0, 1)),
                ],
              ),
              child: Column(
                crossAxisAlignment: isSent
                    ? CrossAxisAlignment.end
                    : CrossAxisAlignment.start,
                children: [
                  body,
                  const SizedBox(height: 4),
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      if (isEdited)
                        Text('(معدّل) ',
                            style: GoogleFonts.cairo(
                                fontSize: 10,
                                color:    isSent
                                    ? Colors.white60
                                    : Colors.grey)),
                      Text(timeStr,
                          style: GoogleFonts.cairo(
                              fontSize: 10,
                              color:    isSent
                                  ? Colors.white70
                                  : Colors.grey)),
                      if (isTmp) ...[
                        const SizedBox(width: 4),
                        Icon(Icons.access_time,
                            size:  10,
                            color: isSent
                                ? Colors.white60
                                : Colors.grey),
                      ],
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ══════════════════════════════════════════════════════════════
// FULL IMAGE PAGE
// ══════════════════════════════════════════════════════════════
class _FullImagePage extends StatelessWidget {
  final String imageUrl;
  const _FullImagePage({required this.imageUrl});

  @override
  Widget build(BuildContext context) {
    final isLocal = imageUrl.startsWith('/');
    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
          backgroundColor: Colors.black,
          iconTheme: const IconThemeData(color: Colors.white)),
      body: Center(
        child: InteractiveViewer(
          child: isLocal
              ? Image.file(File(imageUrl), fit: BoxFit.contain)
              : Image.network(
                  imageUrl,
                  fit: BoxFit.contain,
                  loadingBuilder: (_, child, prog) => prog == null
                      ? child
                      : const CircularProgressIndicator(
                          color: Colors.white),
                  errorBuilder: (_, __, ___) => const Icon(
                      Icons.broken_image,
                      color: Colors.white, size: 48),
                ),
        ),
      ),
    );
  }
}