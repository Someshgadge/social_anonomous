import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:http/http.dart' as http;

class ApiService {
  static Uri endpoint(String path, [Map<String, String>? query]) {
    final baseUrl = dotenv.env['API_BASE_URL'] ?? 'http://localhost:8000';
    final uri = Uri.parse('$baseUrl$path');
    return query != null ? uri.replace(queryParameters: query) : uri;
  }

  static Map<String, String> authHeaders(String token) {
    return {
      'Authorization': 'Bearer $token',
      'Content-Type': 'application/json',
    };
  }

  static Future<http.Response> get(String path, String token,
      {Map<String, String>? query}) {
    return http.get(endpoint(path, query), headers: authHeaders(token));
  }

  static Future<http.Response> post(String path, String token,
      {Map<String, String>? query, Object? body}) {
    return http.post(endpoint(path, query),
        headers: authHeaders(token), body: body);
  }

  static Future<http.Response> postAnonymous(String path, {Object? body}) {
    return http.post(endpoint(path),
        headers: {'Content-Type': 'application/json'}, body: body);
  }
}
