import 'dart:async';
import 'dart:io';
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:image_picker/image_picker.dart';
import 'package:file_picker/file_picker.dart';
import 'package:record/record.dart';
import 'package:path_provider/path_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:audioplayers/audioplayers.dart';
import 'dart:convert';

// ─────────────────────────────────────────────
//  MODELS
// ─────────────────────────────────────────────

class ConversationModel {
  final String conversationId;
  final String otherPartyName;
  final String? otherPartyImage;
  final String otherPartyType;
  final String? lastMessage;
  final String? lastMessageTime;
  final int unreadCount;

  ConversationModel({
    required this.conversationId,
    required this.otherPartyName,
    this.otherPartyImage,
    required this.otherPartyType,
    this.lastMessage,
    this.lastMessageTime,
    required this.unreadCount,
  });

  factory ConversationModel.fromJson(Map<String, dynamic> j) =>
      ConversationModel(
        conversationId: j['conversationId'] ?? '',
        otherPartyName: j['otherPartyName'] ?? '',
        otherPartyImage: j['otherPartyImage'],
        otherPartyType: j['otherPartyType'] ?? '',
        lastMessage: j['lastMessage'],
        lastMessageTime: j['lastMessageTime'],
        unreadCount: j['unreadCount'] ?? 0,
      );
}

class MessageModel {
  final String messageId;
  final String senderId;
  final String senderName;
  String content;
  final String? mediaUrl;
  final String mediaType; // Text | Image | File | Voice
  bool isRead;
  final String sentAt;
  bool isEdited;
  bool isDeleted;

  MessageModel({
    required this.messageId,
    required this.senderId,
    required this.senderName,
    required this.content,
    this.mediaUrl,
    required this.mediaType,
    required this.isRead,
    required this.sentAt,
    required this.isEdited,
    required this.isDeleted,
  });

  factory MessageModel.fromJson(Map<String, dynamic> j) => MessageModel(
        messageId: j['messageId'] ?? '',
        senderId: j['senderId'] ?? '',
        senderName: j['senderName'] ?? '',
        content: j['content'] ?? '',
        mediaUrl: j['mediaUrl'],
        mediaType: j['mediaType'] ?? 'Text',
        isRead: j['isRead'] ?? false,
        sentAt: j['sentAt'] ?? '',
        isEdited: j['isEdited'] ?? false,
        isDeleted: j['isDeleted'] ?? false,
      );
}

// ─────────────────────────────────────────────
//  CHAT API SERVICE
// ─────────────────────────────────────────────

class ChatApiService {
  static const String _baseUrl = 'https://medix.runasp.net';
  static const String _tokenKey = 'auth_token';

  static final Dio _dio = Dio(BaseOptions(
    baseUrl: _baseUrl,
    connectTimeout: const Duration(seconds: 15),
    receiveTimeout: const Duration(seconds: 15),
  ));

  static Future<String?> _token() async =>
      (await SharedPreferences.getInstance()).getString(_tokenKey);

  static Future<Options> _opts({bool multipart = false}) async {
    final tok = await _token();
    return Options(
      headers: {
        if (tok != null) 'Authorization': 'Bearer $tok',
        if (!multipart) 'Content-Type': 'application/json',
      },
      validateStatus: (s) => s != null && s < 600,
    );
  }

  /// POST /api/Chat/conversation/{userId2}
  static Future<String?> createOrGetConversation(String userId2) async {
    try {
      final r = await _dio.post(
        '/api/Chat/conversation/$userId2',
        options: await _opts(),
      );
      if (r.statusCode == 200) return r.data['conversationId'];
    } catch (_) {}
    return null;
  }

  /// GET /api/Chat/conversations
  static Future<List<ConversationModel>> getConversations() async {
    try {
      final r = await _dio.get('/api/Chat/conversations', options: await _opts());
      if (r.statusCode == 200 && r.data is List) {
        return (r.data as List).map((e) => ConversationModel.fromJson(e)).toList();
      }
    } catch (_) {}
    return [];
  }

  /// GET /api/Chat/conversation/{conversationId}/messages
  static Future<List<MessageModel>> getMessages(
      String conversationId, int page, int size) async {
    try {
      final r = await _dio.get(
        '/api/Chat/conversation/$conversationId/messages',
        queryParameters: {'pageNumber': page, 'pageSize': size},
        options: await _opts(),
      );
      if (r.statusCode == 200 && r.data['messages'] is List) {
        return (r.data['messages'] as List)
            .map((e) => MessageModel.fromJson(e))
            .toList();
      }
    } catch (_) {}
    return [];
  }

  /// POST /api/Chat/conversation/{conversationId}/message
  static Future<MessageModel?> sendText(
      String conversationId, String text) async {
    try {
      final r = await _dio.post(
        '/api/Chat/conversation/$conversationId/message',
        data: {'text': text},
        options: await _opts(),
      );
      if (r.statusCode == 200) return MessageModel.fromJson(r.data);
    } catch (_) {}
    return null;
  }

  /// POST /api/Chat/conversation/{conversationId}/image
  static Future<MessageModel?> sendImage(
      String conversationId, File image, String caption) async {
    try {
      final fd = FormData.fromMap({
        'image': await MultipartFile.fromFile(image.path,
            filename: image.path.split('/').last),
        'caption': caption,
      });
      final r = await _dio.post(
        '/api/Chat/conversation/$conversationId/image',
        data: fd,
        options: await _opts(multipart: true),
      );
      if (r.statusCode == 200) return MessageModel.fromJson(r.data);
    } catch (_) {}
    return null;
  }

  /// POST /api/Chat/conversation/{conversationId}/file
  static Future<MessageModel?> sendFile(
      String conversationId, File file, String caption) async {
    try {
      final fd = FormData.fromMap({
        'file': await MultipartFile.fromFile(file.path,
            filename: file.path.split('/').last),
        'caption': caption,
      });
      final r = await _dio.post(
        '/api/Chat/conversation/$conversationId/file',
        data: fd,
        options: await _opts(multipart: true),
      );
      if (r.statusCode == 200) return MessageModel.fromJson(r.data);
    } catch (_) {}
    return null;
  }

  /// POST /api/Chat/conversation/{conversationId}/voice
  static Future<MessageModel?> sendVoice(
      String conversationId, File voice, String duration) async {
    try {
      final fd = FormData.fromMap({
        'voice': await MultipartFile.fromFile(voice.path,
            filename: voice.path.split('/').last),
        'duration': duration,
      });
      final r = await _dio.post(
        '/api/Chat/conversation/$conversationId/voice',
        data: fd,
        options: await _opts(multipart: true),
      );
      if (r.statusCode == 200) return MessageModel.fromJson(r.data);
    } catch (_) {}
    return null;
  }

  /// DELETE /api/Chat/message/{messageId}
  static Future<bool> deleteMessage(String messageId) async {
    try {
      final r = await _dio.delete(
        '/api/Chat/message/$messageId',
        options: await _opts(),
      );
      return r.statusCode == 200;
    } catch (_) {
      return false;
    }
  }

  /// PUT /api/Chat/message/{messageId}
  static Future<bool> editMessage(String messageId, String newContent) async {
    try {
      final r = await _dio.put(
        '/api/Chat/message/$messageId',
        queryParameters: {'newContent': newContent},
        options: await _opts(),
      );
      return r.statusCode == 200;
    } catch (_) {
      return false;
    }
  }

  /// GET /api/Chat/conversation/{conversationId}/search
  static Future<List<MessageModel>> searchMessages(
      String conversationId, String query) async {
    try {
      final r = await _dio.get(
        '/api/Chat/conversation/$conversationId/search',
        queryParameters: {'query': query, 'pageNumber': 1, 'pageSize': 50},
        options: await _opts(),
      );
      if (r.statusCode == 200 && r.data['messages'] is List) {
        return (r.data['messages'] as List)
            .map((e) => MessageModel.fromJson(e))
            .toList();
      }
    } catch (_) {}
    return [];
  }

  static String? _myId;
  static Future<String> getMyId() async {
    if (_myId != null) return _myId!;
    final tok = await _token();
    if (tok == null) return '';
    try {
      final parts = tok.split('.');
      if (parts.length != 3) return '';
      final payload = base64Url.normalize(parts[1]);
      final data = json.decode(utf8.decode(base64Url.decode(payload)));
      _myId = data[
              'http://schemas.xmlsoap.org/ws/2005/05/identity/claims/nameidentifier'] ??
          data['sub'] ??
          '';
      return _myId!;
    } catch (_) {
      return '';
    }
  }
}

// ─────────────────────────────────────────────
//  CONVERSATIONS LIST PAGE
// ─────────────────────────────────────────────

class ChatsPage extends StatefulWidget {
  const ChatsPage({super.key});

  @override
  State<ChatsPage> createState() => _ChatsPageState();
}

class _ChatsPageState extends State<ChatsPage>
    with SingleTickerProviderStateMixin {
  List<ConversationModel> _all = [];
  List<ConversationModel> _filtered = [];
  bool _loading = true;
  final _search = TextEditingController();
  late TabController _tab;
  final _tabs = ['الكل', 'دكاترة', 'ممرضين', 'صيدليات'];

  @override
  void initState() {
    super.initState();
    _tab = TabController(length: _tabs.length, vsync: this);
    _tab.addListener(_filter);
    _load();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    final list = await ChatApiService.getConversations();
    setState(() {
      _all = list;
      _loading = false;
    });
    _filter();
  }

  void _filter() {
    final q = _search.text.toLowerCase();
    final tab = _tabs[_tab.index];
    setState(() {
      _filtered = _all.where((c) {
        final matchName = c.otherPartyName.toLowerCase().contains(q);
        if (!matchName) return false;
        if (tab == 'الكل') return true;
        if (tab == 'دكاترة') return c.otherPartyType == 'Doctor';
        if (tab == 'ممرضين') return c.otherPartyType == 'Nurse';
        if (tab == 'دكانين') return c.otherPartyType == 'Pharmacist';
        if (tab == 'صيدليات') return c.otherPartyType == 'Pharmacy';
        return true;
      }).toList();
    });
  }

  String _timeLabel(String? raw) {
    if (raw == null) return '';
    try {
      final dt = DateTime.parse(raw).toLocal();
      final now = DateTime.now();
      if (dt.day == now.day) {
        return '${dt.hour.toString().padLeft(2, '0')}:${dt.minute.toString().padLeft(2, '0')}';
      }
      final diff = now.difference(dt).inDays;
      if (diff == 1) return 'أمس';
      return '${dt.day}/${dt.month}';
    } catch (_) {
      return '';
    }
  }

  IconData _typeIcon(String type) {
    switch (type) {
      case 'Doctor':
        return Icons.medical_services_outlined;
      case 'Nurse':
        return Icons.healing_outlined;
      case 'Pharmacy':
      case 'Pharmacist':
        return Icons.local_pharmacy_outlined;
      default:
        return Icons.person_outline;
    }
  }

  Color _typeColor(String type) {
    switch (type) {
      case 'Doctor':
        return const Color(0xFF0165FB);
      case 'Nurse':
        return Colors.teal;
      case 'Pharmacy':
      case 'Pharmacist':
        return Colors.purple;
      default:
        return Colors.grey;
    }
  }

  @override
  Widget build(BuildContext context) {
return PopScope(
  canPop: false,
  onPopInvokedWithResult: (didPop, result) {
    if (didPop) return;

    Navigator.pop(context);
  },
  child: Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        title: Text('المحادثات',
            style: GoogleFonts.cairo(
                fontSize: 20,
                fontWeight: FontWeight.w700,
                color: Colors.black87)),
        centerTitle: true,
        actions: [
          CircleAvatar(
            radius: 18,
            backgroundImage:
                const AssetImage('images/Red Simple Medical Health Logo.png'),
          ),
          const SizedBox(width: 12),
        ],
        leading: Stack(
          children: [
            IconButton(
                icon: const Icon(Icons.notifications_none, color: Colors.black87),
                onPressed: () {}),
            Positioned(
              top: 8,
              right: 8,
              child: Container(
                padding: const EdgeInsets.all(3),
                decoration: const BoxDecoration(
                    color: Colors.red, shape: BoxShape.circle),
                child: Text('',
                    style: GoogleFonts.cairo(
                        fontSize: 8,
                        color: Colors.white,
                        fontWeight: FontWeight.bold)),
              ),
            ),
          ],
        ),
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(110),
          child: Column(
            children: [
              Padding(
                padding:
                    const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                child: TextField(
                  controller: _search,
                  onChanged: (_) => _filter(),
                  textAlign: TextAlign.right,
                  decoration: InputDecoration(
                    hintText: 'ابحث عن محادثة أو اسم...',
                    hintStyle: GoogleFonts.cairo(color: Colors.grey, fontSize: 14),
                    prefixIcon: const Icon(Icons.search, color: Colors.grey),
                    filled: true,
                    fillColor: Colors.grey.shade100,
                    contentPadding: const EdgeInsets.symmetric(vertical: 0),
                    border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide: BorderSide.none),
                  ),
                ),
              ),
              TabBar(
                controller: _tab,
                isScrollable: true,
                labelColor: Colors.white,
                unselectedLabelColor: Colors.grey.shade600,
                labelStyle: GoogleFonts.cairo(fontWeight: FontWeight.w600),
                unselectedLabelStyle: GoogleFonts.cairo(),
                indicator: BoxDecoration(
                  color: const Color(0xFF0165FB),
                  borderRadius: BorderRadius.circular(20),
                ),
                tabs: _tabs.map((t) => Tab(text: t)).toList(),
              ),
            ],
          ),
        ),
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator(color: Color.fromARGB(255, 49, 94, 163)))
          : RefreshIndicator(
              onRefresh: _load,
              color: const Color.fromARGB(255, 16, 79, 173),
              child: _filtered.isEmpty
                  ? Center(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(Icons.chat_bubble_outline,
                              size: 60, color: Colors.grey.shade300),
                          const SizedBox(height: 12),
                          Text('لا توجد محادثات بعد',
                              style: GoogleFonts.cairo(
                                  color: Colors.grey, fontSize: 16)),
                        ],
                      ),
                    )
                  : ListView.separated(
                      itemCount: _filtered.length,
                      separatorBuilder: (_, __) => Divider(
                          height: 1,
                          indent: 80,
                          color: Colors.grey.shade100),
                      itemBuilder: (_, i) {
                        final c = _filtered[i];
                        return ListTile(
                          contentPadding: const EdgeInsets.symmetric(
                              horizontal: 16, vertical: 6),
                          leading: Stack(
                            children: [
                              CircleAvatar(
                                radius: 26,
                                backgroundColor:
                                    _typeColor(c.otherPartyType).withOpacity(0.1),
                                backgroundImage: c.otherPartyImage != null
                                    ? NetworkImage(c.otherPartyImage!)
                                    : null,
                                child: c.otherPartyImage == null
                                    ? Icon(_typeIcon(c.otherPartyType),
                                        color: _typeColor(c.otherPartyType),
                                        size: 26)
                                    : null,
                              ),
                              Positioned(
                                bottom: 0,
                                right: 0,
                                child: Container(
                                  width: 12,
                                  height: 12,
                                  decoration: BoxDecoration(
                                    color: Colors.green,
                                    shape: BoxShape.circle,
                                    border: Border.all(
                                        color: Colors.white, width: 1.5),
                                  ),
                                ),
                              ),
                            ],
                          ),
                          title: Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Expanded(
                                child: Text(c.otherPartyName,
                                    style: GoogleFonts.cairo(
                                        fontWeight: FontWeight.w700,
                                        fontSize: 15)),
                              ),
                              Text(_timeLabel(c.lastMessageTime),
                                  style: GoogleFonts.cairo(
                                      fontSize: 12, color: Colors.grey)),
                            ],
                          ),
                          subtitle: Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Expanded(
                                child: Text(
                                  c.lastMessage ?? _subtitleType(c.otherPartyType),
                                  style: GoogleFonts.cairo(
                                      fontSize: 13,
                                      color: Colors.grey.shade600),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                              if (c.unreadCount > 0)
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                      horizontal: 6, vertical: 2),
                                  decoration: BoxDecoration(
                                    color: const Color(0xFF0165FB),
                                    borderRadius: BorderRadius.circular(10),
                                  ),
                                  child: Text('${c.unreadCount}',
                                      style: GoogleFonts.cairo(
                                          color: Colors.white,
                                          fontSize: 11,
                                          fontWeight: FontWeight.bold)),
                                ),
                            ],
                          ),
                          onTap: () => Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (_) => ChatRoomPage(conversation: c),
                            ),
                          ).then((_) => _load()),
                        );
                      },
                    ),
            ),
  ),
    );
  }

  String _subtitleType(String type) {
    switch (type) {
      case 'Doctor':
        return 'دكتور';
      case 'Nurse':
        return 'ممرض';
      case 'Pharmacy':
        return 'صيدلية';
      default:
        return '';
    }
  }
}

// ─────────────────────────────────────────────
//  CHAT ROOM PAGE
// ─────────────────────────────────────────────

class ChatRoomPage extends StatefulWidget {
  final ConversationModel conversation;
  const ChatRoomPage({super.key, required this.conversation});

  @override
  State<ChatRoomPage> createState() => _ChatRoomPageState();
}

class _ChatRoomPageState extends State<ChatRoomPage> {
  final List<MessageModel> _messages = [];
  final _msgCtrl = TextEditingController();
  final _scrollCtrl = ScrollController();
  final _searchCtrl = TextEditingController();

  bool _loading = true;
  bool _sending = false;
  bool _recording = false;
  bool _searchMode = false;
  String _myId = '';
  int _page = 1;
  bool _hasMore = true;

  final _recorder = AudioRecorder();
  String? _recordPath;
  DateTime? _recordStart;
  Timer? _recordTimer;
  int _recordSeconds = 0;

  MessageModel? _editingMsg;
  List<MessageModel> _searchResults = [];

  @override
  void initState() {
    super.initState();
    _init();
  }

  Future<void> _init() async {
    _myId = await ChatApiService.getMyId();
    await _loadMessages();
  }

  Future<void> _loadMessages({bool refresh = false}) async {
    if (refresh) {
      _page = 1;
      _hasMore = true;
    }
    setState(() => _loading = true);
    final msgs = await ChatApiService.getMessages(
        widget.conversation.conversationId, _page, 30);
    setState(() {
      if (refresh) _messages.clear();
      _messages.insertAll(0, msgs.reversed.toList());
      _loading = false;
      if (msgs.length < 30) _hasMore = false;
    });
    if (refresh || _page == 1) _scrollToBottom();
  }

  void _scrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scrollCtrl.hasClients) {
        _scrollCtrl.animateTo(_scrollCtrl.position.maxScrollExtent,
            duration: const Duration(milliseconds: 300), curve: Curves.easeOut);
      }
    });
  }

  Future<void> _sendText() async {
    final text = _msgCtrl.text.trim();
    if (text.isEmpty) return;
    _msgCtrl.clear();

    if (_editingMsg != null) {
      final ok = await ChatApiService.editMessage(_editingMsg!.messageId, text);
      if (ok) {
        setState(() {
          _editingMsg!.content = text;
          _editingMsg!.isEdited = true;
          _editingMsg = null;
        });
      }
      return;
    }

    setState(() => _sending = true);
    final msg = await ChatApiService.sendText(
        widget.conversation.conversationId, text);
    setState(() {
      if (msg != null) _messages.add(msg);
      _sending = false;
    });
    _scrollToBottom();
  }

  Future<void> _pickImage() async {
    final picker = ImagePicker();
    final xf = await picker.pickImage(source: ImageSource.gallery);
    if (xf == null) return;
    setState(() => _sending = true);
    final msg = await ChatApiService.sendImage(
        widget.conversation.conversationId, File(xf.path), '');
    setState(() {
      if (msg != null) _messages.add(msg);
      _sending = false;
    });
    _scrollToBottom();
  }

  Future<void> _pickFile() async {
    final result = await FilePicker.platform.pickFiles();
    if (result == null || result.files.single.path == null) return;
    setState(() => _sending = true);
    final msg = await ChatApiService.sendFile(
        widget.conversation.conversationId,
        File(result.files.single.path!),
        result.files.single.name);
    setState(() {
      if (msg != null) _messages.add(msg);
      _sending = false;
    });
    _scrollToBottom();
  }

  Future<void> _startRecording() async {
    final perm = await _recorder.hasPermission();
    if (!perm) return;
    final dir = await getTemporaryDirectory();
    _recordPath = '${dir.path}/voice_${DateTime.now().millisecondsSinceEpoch}.m4a';
    await _recorder.start(const RecordConfig(), path: _recordPath!);
    _recordStart = DateTime.now();
    _recordSeconds = 0;
    _recordTimer = Timer.periodic(const Duration(seconds: 1), (_) {
      setState(() => _recordSeconds++);
    });
    setState(() => _recording = true);
  }

  Future<void> _stopRecording() async {
    _recordTimer?.cancel();
    await _recorder.stop();
    setState(() => _recording = false);
    if (_recordPath == null) return;
    final dur = _recordSeconds;
    setState(() => _sending = true);
    final msg = await ChatApiService.sendVoice(
        widget.conversation.conversationId,
        File(_recordPath!),
        '$dur ث');
    setState(() {
      if (msg != null) _messages.add(msg);
      _sending = false;
    });
    _scrollToBottom();
  }

  Future<void> _deleteMessage(MessageModel msg) async {
    final ok = await ChatApiService.deleteMessage(msg.messageId);
    if (ok) {
      setState(() {
        msg.isDeleted = true;
        msg.content = 'تم حذف هذه الرسالة';
      });
    }
  }

  void _startEdit(MessageModel msg) {
    setState(() {
      _editingMsg = msg;
      _msgCtrl.text = msg.content;
    });
  }

  Future<void> _doSearch(String q) async {
    if (q.isEmpty) {
      setState(() => _searchResults.clear());
      return;
    }
    final results = await ChatApiService.searchMessages(
        widget.conversation.conversationId, q);
    setState(() => _searchResults = results);
  }

  String _formatTime(String raw) {
    try {
      final dt = DateTime.parse(raw).toLocal();
      return '${dt.hour.toString().padLeft(2, '0')}:${dt.minute.toString().padLeft(2, '0')}';
    } catch (_) {
      return '';
    }
  }

  String _formatRecord(int s) =>
      '${(s ~/ 60).toString().padLeft(2, '0')}:${(s % 60).toString().padLeft(2, '0')}';

  @override
  void dispose() {
    _msgCtrl.dispose();
    _scrollCtrl.dispose();
    _searchCtrl.dispose();
    _recorder.dispose();
    _recordTimer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF5F7FA),
      appBar: _buildAppBar(),
      body: Column(
        children: [
          if (_searchMode) _buildSearchBar(),
          if (_searchMode && _searchResults.isNotEmpty)
            _buildSearchResults()
          else
            Expanded(child: _buildMessageList()),
          if (!_searchMode) _buildInput(),
        ],
      ),
    );
  }

  AppBar _buildAppBar() {
    return AppBar(
      backgroundColor: Colors.white,
      elevation: 1,
      shadowColor: Colors.grey.shade200,
 leading: IconButton(
  icon: const Icon(Icons.arrow_back_ios_new_rounded),
  onPressed: () {
    Navigator.maybePop(context);
  },
),
      title: Row(
        children: [
          CircleAvatar(
            radius: 18,
            backgroundColor: const Color(0xFF0165FB).withOpacity(0.1),
            backgroundImage: widget.conversation.otherPartyImage != null
                ? NetworkImage(widget.conversation.otherPartyImage!)
                : null,
            child: widget.conversation.otherPartyImage == null
                ? Icon(Icons.person, color: const Color(0xFF0165FB), size: 20)
                : null,
          ),
          const SizedBox(width: 10),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(widget.conversation.otherPartyName,
                  style: GoogleFonts.cairo(
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
                      color: Colors.black87)),
              Text('متصل الآن',
                  style: GoogleFonts.cairo(
                      fontSize: 11, color: Colors.green)),
            ],
          ),
        ],
      ),
      actions: [
        IconButton(
          icon: Icon(
              _searchMode ? Icons.close : Icons.search,
              color: Colors.black87),
          onPressed: () {
            setState(() {
              _searchMode = !_searchMode;
              if (!_searchMode) {
                _searchCtrl.clear();
                _searchResults.clear();
              }
            });
          },
        ),
        IconButton(
          icon: const Icon(Icons.more_vert, color: Colors.black87),
          onPressed: () {},
        ),
      ],
    );
  }

  Widget _buildSearchBar() {
    return Container(
      color: Colors.white,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      child: TextField(
        controller: _searchCtrl,
        autofocus: true,
        onChanged: _doSearch,
        textAlign: TextAlign.right,
        decoration: InputDecoration(
          hintText: 'ابحث في المحادثة...',
          hintStyle: GoogleFonts.cairo(color: Colors.grey, fontSize: 14),
          prefixIcon: const Icon(Icons.search, color: Color(0xFF0165FB)),
          filled: true,
          fillColor: Colors.grey.shade100,
          contentPadding: const EdgeInsets.symmetric(vertical: 0),
          border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: BorderSide.none),
        ),
      ),
    );
  }

  Widget _buildSearchResults() {
    return Expanded(
      child: ListView.builder(
        itemCount: _searchResults.length,
        itemBuilder: (_, i) {
          final m = _searchResults[i];
          return ListTile(
            title: Text(m.content,
                style: GoogleFonts.cairo(fontSize: 14)),
            subtitle: Text(_formatTime(m.sentAt),
                style: GoogleFonts.cairo(fontSize: 11, color: Colors.grey)),
            leading: const Icon(Icons.message_outlined, color: Color(0xFF0165FB)),
          );
        },
      ),
    );
  }

  Widget _buildMessageList() {
    if (_loading) {
      return const Center(
          child: CircularProgressIndicator(color: Color(0xFF0165FB)));
    }
    if (_messages.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.chat_bubble_outline,
                size: 56, color: Colors.grey.shade300),
            const SizedBox(height: 8),
            Text('ابدأ المحادثة',
                style: GoogleFonts.cairo(color: Colors.grey, fontSize: 15)),
          ],
        ),
      );
    }
    return ListView.builder(
      controller: _scrollCtrl,
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      itemCount: _messages.length,
      itemBuilder: (_, i) => _buildMessageBubble(_messages[i]),
    );
  }

  Widget _buildMessageBubble(MessageModel msg) {
    final isMe = msg.senderId == _myId;
    return GestureDetector(
      onLongPress: () => _showMessageMenu(msg, isMe),
      child: Align(
        alignment: isMe ? Alignment.centerRight : Alignment.centerLeft,
        child: Container(
          margin: const EdgeInsets.symmetric(vertical: 4),
          constraints: BoxConstraints(
              maxWidth: MediaQuery.of(context).size.width * 0.75),
          child: Column(
            crossAxisAlignment:
                isMe ? CrossAxisAlignment.end : CrossAxisAlignment.start,
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                decoration: BoxDecoration(
                  color: isMe
                      ? const Color(0xFF0165FB)
                      : Colors.white,
                  borderRadius: BorderRadius.only(
                    topLeft: const Radius.circular(16),
                    topRight: const Radius.circular(16),
                    bottomLeft: Radius.circular(isMe ? 16 : 4),
                    bottomRight: Radius.circular(isMe ? 4 : 16),
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withOpacity(0.05),
                      blurRadius: 4,
                      offset: const Offset(0, 2),
                    )
                  ],
                ),
                child: _buildMsgContent(msg, isMe),
              ),
              const SizedBox(height: 3),
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (msg.isEdited)
                    Text('معدّل  ',
                        style: GoogleFonts.cairo(
                            fontSize: 10, color: Colors.grey)),
                  Text(_formatTime(msg.sentAt),
                      style: GoogleFonts.cairo(
                          fontSize: 10, color: Colors.grey.shade500)),
                  if (isMe) ...[
                    const SizedBox(width: 3),
                    Icon(
                      msg.isRead ? Icons.done_all : Icons.done,
                      size: 14,
                      color: msg.isRead ? Colors.blue : Colors.grey,
                    ),
                  ],
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildMsgContent(MessageModel msg, bool isMe) {
    final tc = isMe ? Colors.white : Colors.black87;
    if (msg.isDeleted) {
      return Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.do_not_disturb_alt, size: 14, color: Colors.grey.shade400),
          const SizedBox(width: 6),
          Text('تم حذف هذه الرسالة',
              style: GoogleFonts.cairo(
                  fontSize: 13,
                  color: Colors.grey.shade400,
                  fontStyle: FontStyle.italic)),
        ],
      );
    }
    switch (msg.mediaType) {
      case 'Image':
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (msg.mediaUrl != null)
              ClipRRect(
                borderRadius: BorderRadius.circular(8),
                child: Image.network(msg.mediaUrl!,
                    width: 220, fit: BoxFit.cover,
                    errorBuilder: (_, __, ___) => const Icon(Icons.broken_image)),
              ),
            if (msg.content.isNotEmpty) ...[
              const SizedBox(height: 6),
              Text(msg.content, style: GoogleFonts.cairo(color: tc, fontSize: 13)),
            ],
          ],
        );
      case 'File':
        return Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: isMe
                    ? Colors.white.withOpacity(0.2)
                    : const Color(0xFF0165FB).withOpacity(0.1),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Icon(Icons.picture_as_pdf,
                  color: isMe ? Colors.white : const Color(0xFFE53935), size: 28),
            ),
            const SizedBox(width: 10),
            Flexible(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(msg.content.isNotEmpty ? msg.content : 'ملف',
                      style: GoogleFonts.cairo(color: tc, fontWeight: FontWeight.w600)),
                  Text('PDF',
                      style: GoogleFonts.cairo(
                          color: tc.withOpacity(0.7), fontSize: 11)),
                ],
              ),
            ),
          ],
        );
      case 'Voice':
        return _VoiceBubble(url: msg.mediaUrl ?? '', isMe: isMe);
      default:
        return Text(msg.content,
            style: GoogleFonts.cairo(color: tc, fontSize: 14, height: 1.5));
    }
  }

  void _showMessageMenu(MessageModel msg, bool isMe) {
    if (msg.isDeleted) return;
    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (_) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              margin: const EdgeInsets.only(top: 10, bottom: 4),
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                  color: Colors.grey.shade300,
                  borderRadius: BorderRadius.circular(2)),
            ),
            if (isMe && msg.mediaType == 'Text') ...[
              ListTile(
                leading: const Icon(Icons.edit, color: Color(0xFF0165FB)),
                title: Text('تعديل الرسالة', style: GoogleFonts.cairo()),
                onTap: () {
                  Navigator.pop(context);
                  _startEdit(msg);
                },
              ),
              const Divider(height: 1),
            ],
            if (isMe)
              ListTile(
                leading: const Icon(Icons.delete_outline, color: Colors.red),
                title: Text('حذف الرسالة', style: GoogleFonts.cairo(color: Colors.red)),
                onTap: () {
                  Navigator.pop(context);
                  _deleteMessage(msg);
                },
              ),
            ListTile(
              leading: const Icon(Icons.copy, color: Colors.grey),
              title: Text('نسخ النص', style: GoogleFonts.cairo()),
              onTap: () => Navigator.pop(context),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildInput() {
    return Container(
      color: Colors.white,
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      child: Column(
        children: [
          if (_editingMsg != null)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              margin: const EdgeInsets.only(bottom: 6),
              decoration: BoxDecoration(
                  color: const Color(0xFF0165FB).withOpacity(0.08),
                  borderRadius: BorderRadius.circular(8)),
              child: Row(
                children: [
                  const Icon(Icons.edit, color: Color(0xFF0165FB), size: 16),
                  const SizedBox(width: 8),
                  Expanded(
                      child: Text('تعديل: ${_editingMsg!.content}',
                          style: GoogleFonts.cairo(
                              fontSize: 12,
                              color: Colors.grey.shade700),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis)),
                  GestureDetector(
                    onTap: () =>
                        setState(() {
                          _editingMsg = null;
                          _msgCtrl.clear();
                        }),
                    child: const Icon(Icons.close, size: 16, color: Colors.grey),
                  ),
                ],
              ),
            ),
          if (_recording)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
              margin: const EdgeInsets.only(bottom: 6),
              decoration: BoxDecoration(
                  color: Colors.red.shade50,
                  borderRadius: BorderRadius.circular(12)),
              child: Row(
                children: [
                  const Icon(Icons.mic, color: Colors.red, size: 20),
                  const SizedBox(width: 8),
                  Text('جاري التسجيل  ${_formatRecord(_recordSeconds)}',
                      style: GoogleFonts.cairo(color: Colors.red, fontSize: 14)),
                  const Spacer(),
                  GestureDetector(
                    onTap: _stopRecording,
                    child: Container(
                      padding: const EdgeInsets.all(8),
                      decoration: const BoxDecoration(
                          color: Colors.red, shape: BoxShape.circle),
                      child: const Icon(Icons.stop,
                          color: Colors.white, size: 18),
                    ),
                  ),
                ],
              ),
            )
          else
            Row(
              children: [
                // send / mic button
                GestureDetector(
                  onTap: _msgCtrl.text.trim().isEmpty ? null : _sendText,
                  onLongPress: _startRecording,
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 200),
                    width: 46,
                    height: 46,
                    decoration: BoxDecoration(
                      color: const Color(0xFF0165FB),
                      shape: BoxShape.circle,
                    ),
                    child: Icon(
                      _msgCtrl.text.trim().isEmpty
                          ? Icons.mic
                          : Icons.send,
                      color: Colors.white,
                      size: 20,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: TextField(
                    controller: _msgCtrl,
                    onChanged: (_) => setState(() {}),
                    textAlign: TextAlign.right,
                    maxLines: 4,
                    minLines: 1,
                    decoration: InputDecoration(
                      hintText: 'اكتب رسالتك...',
                      hintStyle:
                          GoogleFonts.cairo(color: Colors.grey, fontSize: 14),
                      contentPadding: const EdgeInsets.symmetric(
                          horizontal: 16, vertical: 10),
                      filled: true,
                      fillColor: Colors.grey.shade100,
                      border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(24),
                          borderSide: BorderSide.none),
                    ),
                    onSubmitted: (_) => _sendText(),
                  ),
                ),
                const SizedBox(width: 6),
                // attachment buttons
                PopupMenuButton<String>(
                  icon: const Icon(Icons.add, color: Colors.grey),
                  onSelected: (v) {
                    if (v == 'image') _pickImage();
                    if (v == 'file') _pickFile();
                    if (v == 'camera') _pickCamera();
                  },
                  itemBuilder: (_) => [
                    PopupMenuItem(
                      value: 'image',
                      child: Row(children: [
                        const Icon(Icons.photo, color: Color(0xFF0165FB)),
                        const SizedBox(width: 8),
                        Text('صورة من المعرض', style: GoogleFonts.cairo()),
                      ]),
                    ),
                    PopupMenuItem(
                      value: 'camera',
                      child: Row(children: [
                        const Icon(Icons.camera_alt, color: Colors.teal),
                        const SizedBox(width: 8),
                        Text('التقاط صورة', style: GoogleFonts.cairo()),
                      ]),
                    ),
                    PopupMenuItem(
                      value: 'file',
                      child: Row(children: [
                        const Icon(Icons.attach_file, color: Colors.orange),
                        const SizedBox(width: 8),
                        Text('إرفاق ملف', style: GoogleFonts.cairo()),
                      ]),
                    ),
                  ],
                ),
              ],
            ),
        ],
      ),
    );
  }

  Future<void> _pickCamera() async {
    final picker = ImagePicker();
    final xf = await picker.pickImage(source: ImageSource.camera);
    if (xf == null) return;
    setState(() => _sending = true);
    final msg = await ChatApiService.sendImage(
        widget.conversation.conversationId, File(xf.path), '');
    setState(() {
      if (msg != null) _messages.add(msg);
      _sending = false;
    });
    _scrollToBottom();
  }
}

// ─────────────────────────────────────────────
//  VOICE BUBBLE WIDGET
// ─────────────────────────────────────────────

class _VoiceBubble extends StatefulWidget {
  final String url;
  final bool isMe;
  const _VoiceBubble({required this.url, required this.isMe});

  @override
  State<_VoiceBubble> createState() => _VoiceBubbleState();
}

class _VoiceBubbleState extends State<_VoiceBubble> {
  final _player = AudioPlayer();
  bool _playing = false;
  Duration _pos = Duration.zero;
  Duration _dur = Duration.zero;

  @override
  void initState() {
    super.initState();
    _player.onDurationChanged.listen((d) => setState(() => _dur = d));
    _player.onPositionChanged.listen((p) => setState(() => _pos = p));
    _player.onPlayerComplete.listen((_) => setState(() {
          _playing = false;
          _pos = Duration.zero;
        }));
  }

  @override
  void dispose() {
    _player.dispose();
    super.dispose();
  }

  String _fmt(Duration d) =>
      '${d.inMinutes.toString().padLeft(2, '0')}:${(d.inSeconds % 60).toString().padLeft(2, '0')}';

  @override
  Widget build(BuildContext context) {
    final ic = widget.isMe ? Colors.white : const Color(0xFF0165FB);
    final tc = widget.isMe ? Colors.white : Colors.black87;
    final progress = _dur.inMilliseconds > 0
        ? _pos.inMilliseconds / _dur.inMilliseconds
        : 0.0;

    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        GestureDetector(
          onTap: () async {
            if (_playing) {
              await _player.pause();
              setState(() => _playing = false);
            } else {
              await _player.play(UrlSource(widget.url));
              setState(() => _playing = true);
            }
          },
          child: Icon(_playing ? Icons.pause_circle : Icons.play_circle,
              color: ic, size: 34),
        ),
        const SizedBox(width: 8),
        SizedBox(
          width: 120,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(4),
                child: LinearProgressIndicator(
                  value: progress.clamp(0.0, 1.0),
                  backgroundColor: ic.withOpacity(0.2),
                  color: ic,
                  minHeight: 4,
                ),
              ),
              const SizedBox(height: 4),
              Text(_fmt(_playing ? _pos : _dur),
                  style: GoogleFonts.cairo(fontSize: 11, color: tc.withOpacity(0.7))),
            ],
          ),
        ), 
      ],
    );
  }
}