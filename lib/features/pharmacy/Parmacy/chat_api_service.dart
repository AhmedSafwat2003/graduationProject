import 'dart:convert';
import 'dart:io';
import 'package:graduation_project/features/pharmacy/Parmacy/chat_models.dart';
import 'package:graduation_project/features/pharmacy/Pharmacy%20Authentication/pharmacy_authentication_api_service.dart';
import 'package:http/http.dart' as http;
import 'package:http_parser/http_parser.dart';
import 'api_constants.dart';

class ChatApiService {
  // ✅ التعديل هنا — نستخدم PharmacyAuthenticationApiService بدل ApiConstants
  static Future<Map<String, String>> _getHeaders() async {
    final token = await PharmacyAuthenticationApiService.getAccessToken();
    return {
      'Authorization': 'Bearer $token',
      'Content-Type': 'application/json',
      'accept': '*/*',
    };
  }

  // ✅ وهنا كمان
  static Future<Map<String, String>> _getAuthHeader() async {
    final token = await PharmacyAuthenticationApiService.getAccessToken();
    return {
      'Authorization': 'Bearer $token',
      'accept': '*/*',
    };
  }

  static Future<List<Conversation>> getConversations() async {
    final headers = await _getHeaders();
    print('--- GetConversations ---');
    print('Token: ${headers['Authorization']?.substring(0, 30)}...');

    final response = await http.get(
      Uri.parse('${ApiConstants.baseUrl}/Chat/conversations'),
      headers: headers,
    );

    print('Status: ${response.statusCode}');
    print('Body: ${response.body}');

    if (response.statusCode == 200) {
      Iterable l = json.decode(response.body);
      return List<Conversation>.from(l.map((model) => Conversation.fromJson(model)));
    }
    throw Exception('Conversations error (${response.statusCode}): ${response.body}');
  }

  static Future<List<ChatMessage>> getMessages(String conversationId, {int page = 1, int size = 20}) async {
    final response = await http.get(
      Uri.parse('${ApiConstants.baseUrl}/Chat/conversation/$conversationId/messages?pageNumber=$page&pageSize=$size'),
      headers: await _getHeaders(),
    );

    print('--- GetMessages ---');
    print('Status: ${response.statusCode}');
    print('Body: ${response.body}');

    if (response.statusCode == 200) {
      var data = json.decode(response.body);
      Iterable l = data['messages'];
      return List<ChatMessage>.from(l.map((model) => ChatMessage.fromJson(model)));
    }
    throw Exception('Messages error (${response.statusCode}): ${response.body}');
  }

  static Future<ChatMessage?> sendTextMessage(String conversationId, String text) async {
    final response = await http.post(
      Uri.parse('${ApiConstants.baseUrl}/Chat/conversation/$conversationId/message'),
      headers: await _getHeaders(),
      body: json.encode({"text": text}),
    );
    if (response.statusCode == 200) {
      return ChatMessage.fromJson(json.decode(response.body));
    }
    print('SendText error (${response.statusCode}): ${response.body}');
    return null;
  }

  // إرسال صورة
  static Future<ChatMessage?> sendImageMessage(String conversationId, File image, {String caption = ''}) async {
    final authHeader = await _getAuthHeader();
    var request = http.MultipartRequest(
      'POST',
      Uri.parse('${ApiConstants.baseUrl}/Chat/conversation/$conversationId/image'),
    );
    request.headers.addAll(authHeader);
    request.files.add(await http.MultipartFile.fromPath(
      'image',
      image.path,
      contentType: MediaType('image', 'jpeg'),
    ));
    request.fields['caption'] = caption;

    var streamedResponse = await request.send();
    var response = await http.Response.fromStream(streamedResponse);
    if (response.statusCode == 200) {
      return ChatMessage.fromJson(json.decode(response.body));
    }
    print('SendImage error (${response.statusCode}): ${response.body}');
    return null;
  }

  // إرسال ملف
  static Future<ChatMessage?> sendFileMessage(String conversationId, File file, {String caption = ''}) async {
    final authHeader = await _getAuthHeader();
    var request = http.MultipartRequest(
      'POST',
      Uri.parse('${ApiConstants.baseUrl}/Chat/conversation/$conversationId/file'),
    );
    request.headers.addAll(authHeader);
    request.files.add(await http.MultipartFile.fromPath('file', file.path));
    request.fields['caption'] = caption;

    var streamedResponse = await request.send();
    var response = await http.Response.fromStream(streamedResponse);
    if (response.statusCode == 200) {
      return ChatMessage.fromJson(json.decode(response.body));
    }
    print('SendFile error (${response.statusCode}): ${response.body}');
    return null;
  }

  // إرسال رسالة صوتية
  static Future<ChatMessage?> sendVoiceMessage(String conversationId, File voiceFile, {String duration = ''}) async {
    final authHeader = await _getAuthHeader();
    var request = http.MultipartRequest(
      'POST',
      Uri.parse('${ApiConstants.baseUrl}/Chat/conversation/$conversationId/voice'),
    );
    request.headers.addAll(authHeader);
    request.files.add(await http.MultipartFile.fromPath(
      'voice',
      voiceFile.path,
      contentType: MediaType('audio', 'mpeg'),
    ));
    request.fields['duration'] = duration;

    var streamedResponse = await request.send();
    var response = await http.Response.fromStream(streamedResponse);
    if (response.statusCode == 200) {
      return ChatMessage.fromJson(json.decode(response.body));
    }
    print('SendVoice error (${response.statusCode}): ${response.body}');
    return null;
  }

  // حذف رسالة
  static Future<bool> deleteMessage(String messageId) async {
    final response = await http.delete(
      Uri.parse('${ApiConstants.baseUrl}/Chat/message/$messageId'),
      headers: await _getHeaders(),
    );
    return response.statusCode == 200;
  }

  // تعديل رسالة
  static Future<bool> editMessage(String messageId, String newContent) async {
    final response = await http.put(
      Uri.parse('${ApiConstants.baseUrl}/Chat/message/$messageId?newContent=${Uri.encodeComponent(newContent)}'),
      headers: await _getHeaders(),
    );
    return response.statusCode == 200;
  }

  // البحث في الرسائل
  static Future<List<ChatMessage>> searchMessages(String conversationId, String query, {int page = 1, int size = 20}) async {
    final response = await http.get(
      Uri.parse('${ApiConstants.baseUrl}/Chat/conversation/$conversationId/search?query=${Uri.encodeComponent(query)}&pageNumber=$page&pageSize=$size'),
      headers: await _getHeaders(),
    );
    if (response.statusCode == 200) {
      var data = json.decode(response.body);
      Iterable l = data['messages'];
      return List<ChatMessage>.from(l.map((model) => ChatMessage.fromJson(model)));
    }
    throw Exception('Search error (${response.statusCode}): ${response.body}');
  }

  // إنشاء محادثة جديدة مع مستخدم
  static Future<String> createConversation(String userId) async {
    final response = await http.post(
      Uri.parse('${ApiConstants.baseUrl}/Chat/conversation/$userId'),
      headers: await _getHeaders(),
    );
    if (response.statusCode == 200) {
      return json.decode(response.body)['conversationId'];
    }
    throw Exception('Create conversation error (${response.statusCode}): ${response.body}');
  }
}