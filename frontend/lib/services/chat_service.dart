import 'dart:convert';
import 'package:somio/services/api_service.dart';
import 'package:http/http.dart' as http;

class ChatService {
  final String token;

  ChatService(this.token);

  Future<http.Response> startChat(int participantId) {
    return ApiService.post(
      '/api/chat/start',
      token,
      body: jsonEncode({'participant_id': participantId}),
    );
  }

  Future<http.Response> fetchMessages(int chatId) {
    return ApiService.get('/api/chat/$chatId/messages', token);
  }

  Future<http.Response> sendMessage(int chatId, String message) {
    return ApiService.post(
      '/api/chat/send',
      token,
      body: jsonEncode({'chat_id': chatId, 'content': message}),
    );
  }
}
