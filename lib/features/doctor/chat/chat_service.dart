// lib/features/doctor/chat/chat_service.dart
import 'dart:convert';
import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

const String _base = 'https://medix.runasp.net/api';

// ══════════════════════════════════════════════════════════════════
// MODELS
// ══════════════════════════════════════════════════════════════════

class ChatConversation {
  final String conversationId;
  final String otherPartyName;
  final String? otherPartyImage;
  final String otherPartyType;
  final String? lastMessage;
  final String? lastMessageTime;
  final int unreadCount;

  ChatConversation({
    required this.conversationId,
    required this.otherPartyName,
    this.otherPartyImage,
    required this.otherPartyType,
    this.lastMessage,
    this.lastMessageTime,
    required this.unreadCount,
  });

  factory ChatConversation.fromJson(Map<String, dynamic> j) => ChatConversation(
        conversationId: j['conversationId'] ?? '',
        otherPartyName: j['otherPartyName'] ?? '',
        otherPartyImage: j['otherPartyImage'],
        otherPartyType: j['otherPartyType'] ?? '',
        lastMessage: j['lastMessage'],
        lastMessageTime: j['lastMessageTime'],
        unreadCount: (j['unreadCount'] as num?)?.toInt() ?? 0,
      );
}

class ChatMessage {
  final String messageId;
  final String senderId;
  final String senderName;
  final String? content;
  final String? mediaUrl;
  final String mediaType; // Text | Image | File | Voice
  final bool isRead;
  final String sentAt;
  final bool isEdited;
  final bool isDeleted;

  ChatMessage({
    required this.messageId,
    required this.senderId,
    required this.senderName,
    this.content,
    this.mediaUrl,
    required this.mediaType,
    required this.isRead,
    required this.sentAt,
    required this.isEdited,
    required this.isDeleted,
  });

  factory ChatMessage.fromJson(Map<String, dynamic> j) => ChatMessage(
        messageId:  j['messageId']  ?? '',
        senderId:   j['senderId']   ?? '',
        senderName: j['senderName'] ?? '',
        content:    j['content'],
        mediaUrl:   j['mediaUrl'],
        mediaType:  j['mediaType']  ?? 'Text',
        isRead:     j['isRead']     ?? false,
        sentAt:     j['sentAt']     ?? '',
        isEdited:   j['isEdited']   ?? false,
        isDeleted:  j['isDeleted']  ?? false,
      );
}

// ══════════════════════════════════════════════════════════════════
// SERVICE
// ══════════════════════════════════════════════════════════════════

class ChatService {
  static Future<String?> _token() async {
    final p = await SharedPreferences.getInstance();
    return p.getString('doctor_access_token') ??
           p.getString('access_token');
  }

  static Future<Map<String, String>> _headers({bool multipart = false}) async {
    final token = await _token();
    final h = <String, String>{
      'accept': '*/*',
      'Authorization': 'Bearer $token',
    };
    if (!multipart) h['Content-Type'] = 'application/json';
    return h;
  }

  // ── GET /api/Chat/conversations ──────────────────────────────
  static Future<List<ChatConversation>> getConversations() async {
    final res = await http.get(
      Uri.parse('$_base/Chat/conversations'),
      headers: await _headers(),
    );
    final list = jsonDecode(res.body) as List;
    return list.map((e) => ChatConversation.fromJson(e)).toList();
  }

  // ── POST /api/Chat/conversation/{userId2} ────────────────────
  static Future<String?> createOrGetConversation(String userId2) async {
    final res = await http.post(
      Uri.parse('$_base/Chat/conversation/$userId2'),
      headers: await _headers(),
    );
    final data = jsonDecode(res.body);
    return data['conversationId'];
  }

  // ── GET /api/Chat/conversation/{id}/messages ─────────────────
  static Future<List<ChatMessage>> getMessages(
      String conversationId, {int page = 1, int pageSize = 50}) async {
    final uri = Uri.parse('$_base/Chat/conversation/$conversationId/messages')
        .replace(queryParameters: {
      'pageNumber': '$page',
      'pageSize':   '$pageSize',
    });
    final res = await http.get(uri, headers: await _headers());
    final data = jsonDecode(res.body);
    final msgs = data['messages'] as List? ?? [];
    return msgs.map((e) => ChatMessage.fromJson(e)).toList();
  }

  // ── POST /api/Chat/conversation/{id}/message ─────────────────
  static Future<ChatMessage?> sendText(
      String conversationId, String text) async {
    final res = await http.post(
      Uri.parse('$_base/Chat/conversation/$conversationId/message'),
      headers: await _headers(),
      body: jsonEncode({'text': text}),
    );
    if (res.statusCode == 200) {
      return ChatMessage.fromJson(jsonDecode(res.body));
    }
    return null;
  }

  // ── POST /api/Chat/conversation/{id}/image ───────────────────
  static Future<ChatMessage?> sendImage(
      String conversationId, File image, {String caption = ''}) async {
    final headers = await _headers(multipart: true);
    final req = http.MultipartRequest(
        'POST', Uri.parse('$_base/Chat/conversation/$conversationId/image'));
    req.headers.addAll(headers);
    req.files.add(await http.MultipartFile.fromPath('image', image.path));
    if (caption.isNotEmpty) req.fields['caption'] = caption;
    final streamed = await req.send();
    final body = await streamed.stream.bytesToString();
    if (streamed.statusCode == 200) return ChatMessage.fromJson(jsonDecode(body));
    return null;
  }

  // ── POST /api/Chat/conversation/{id}/file ────────────────────
  static Future<ChatMessage?> sendFile(
      String conversationId, File file, {String caption = ''}) async {
    final headers = await _headers(multipart: true);
    final req = http.MultipartRequest(
        'POST', Uri.parse('$_base/Chat/conversation/$conversationId/file'));
    req.headers.addAll(headers);
    req.files.add(await http.MultipartFile.fromPath('file', file.path));
    if (caption.isNotEmpty) req.fields['caption'] = caption;
    final streamed = await req.send();
    final body = await streamed.stream.bytesToString();
    if (streamed.statusCode == 200) return ChatMessage.fromJson(jsonDecode(body));
    return null;
  }

  // ── POST /api/Chat/conversation/{id}/voice ───────────────────
  static Future<ChatMessage?> sendVoice(
      String conversationId, File voiceFile, {String duration = ''}) async {
    final headers = await _headers(multipart: true);
    final req = http.MultipartRequest(
        'POST', Uri.parse('$_base/Chat/conversation/$conversationId/voice'));
    req.headers.addAll(headers);
    req.files.add(await http.MultipartFile.fromPath('voice', voiceFile.path));
    if (duration.isNotEmpty) req.fields['duration'] = duration;
    final streamed = await req.send();
    final body = await streamed.stream.bytesToString();
    if (streamed.statusCode == 200) return ChatMessage.fromJson(jsonDecode(body));
    return null;
  }

  // ── DELETE /api/Chat/message/{messageId} ─────────────────────
  static Future<bool> deleteMessage(String messageId) async {
    final res = await http.delete(
      Uri.parse('$_base/Chat/message/$messageId'),
      headers: await _headers(),
    );
    return res.statusCode == 200;
  }

  // ── PUT /api/Chat/message/{messageId}?newContent=... ─────────
  static Future<bool> editMessage(String messageId, String newContent) async {
    final uri = Uri.parse('$_base/Chat/message/$messageId')
        .replace(queryParameters: {'newContent': newContent});
    final res = await http.put(uri, headers: await _headers());
    return res.statusCode == 200;
  }

  // ── GET /api/Chat/conversation/{id}/search ───────────────────
  static Future<List<ChatMessage>> searchMessages(
      String conversationId, String query,
      {int page = 1, int pageSize = 20}) async {
    final uri =
        Uri.parse('$_base/Chat/conversation/$conversationId/search')
            .replace(queryParameters: {
      'query':      query,
      'pageNumber': '$page',
      'pageSize':   '$pageSize',
    });
    final res = await http.get(uri, headers: await _headers());
    final data = jsonDecode(res.body);
    final msgs = data['messages'] as List? ?? [];
    return msgs.map((e) => ChatMessage.fromJson(e)).toList();
  }

  // ── My userId from token ──────────────────────────────────────
  static Future<String> getMyUserId() async {
    final token = await _token() ?? '';
    if (token.isEmpty) return '';
    try {
      final parts = token.split('.');
      if (parts.length != 3) return '';
      final payload = utf8.decode(base64Url.decode(base64Url.normalize(parts[1])));
      final map = jsonDecode(payload) as Map<String, dynamic>;
      return map['http://schemas.xmlsoap.org/ws/2005/05/identity/claims/nameidentifier']
              ?.toString() ??
          map['sub']?.toString() ??
          '';
    } catch (_) {
      return '';
    }
  }
}