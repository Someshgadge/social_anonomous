import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:flutter_dotenv/flutter_dotenv.dart';

class AuthService with ChangeNotifier {
  String? _token;
  String? _handle;

  String? get token => _token;
  String? get handle => _handle;
  bool get isAuthenticated => _token != null;

  Future<bool> login(String email, String password) async {
    final url = Uri.parse('${dotenv.env['API_BASE_URL']}/api/auth/token');
    final response = await http.post(url, body: {
      'username': email,
      'password': password,
    });
    if (response.statusCode == 200) {
      final data = jsonDecode(response.body);
      _token = data['access_token'];
      _handle = data['anonymous_handle'] as String?;
      notifyListeners();
      return true;
    }
    return false;
  }

  Future<bool> register(
      String email, String password, String anonymousHandle) async {
    final url = Uri.parse('${dotenv.env['API_BASE_URL']}/api/auth/register');
    final response = await http.post(
      url,
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode({
        'email': email,
        'password': password,
        'anonymous_handle': anonymousHandle,
      }),
    );
    if (response.statusCode == 200) {
      _handle = anonymousHandle;
      final loginSuccess = await login(email, password);
      return loginSuccess;
    }
    return false;
  }

  void logout() {
    _token = null;
    notifyListeners();
  }
}
