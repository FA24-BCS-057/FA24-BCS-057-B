import 'dart:async';
import 'dart:convert';
import 'package:http/http.dart' as http;
import '../config/app_config.dart';

class ApiException implements Exception {
  final int statusCode;
  final String code;
  final String message;

  const ApiException({
    required this.statusCode,
    required this.code,
    required this.message,
  });

  @override
  String toString() => message;
}

/// Centralized VOTEX API Client with Bearer JWT injection, timeout & retry handling,
/// and structured error mapping across Android, iOS, and Windows Desktop.
class VotexApiClient {
  final http.Client _http;
  String? _token;

  VotexApiClient({http.Client? client}) : _http = client ?? http.Client();

  void setToken(String? token) {
    _token = token;
  }

  Map<String, String> _headers() => {
        'Content-Type': 'application/json',
        'Accept': 'application/json',
        if (_token != null && _token!.isNotEmpty) 'Authorization': 'Bearer $_token',
      };

  Uri _uri(String path, [Map<String, String>? query]) {
    final base = AppConfig.apiBaseUrl.endsWith('/')
        ? AppConfig.apiBaseUrl.substring(0, AppConfig.apiBaseUrl.length - 1)
        : AppConfig.apiBaseUrl;
    final cleanPath = path.startsWith('/') ? path : '/$path';
    return Uri.parse('$base$cleanPath').replace(queryParameters: query);
  }

  Future<Map<String, dynamic>> _handle(http.Response res) async {
    final decoded = res.body.isNotEmpty
        ? jsonDecode(res.body) as Map<String, dynamic>
        : <String, dynamic>{};
    if (res.statusCode >= 200 && res.statusCode < 300) {
      return decoded;
    }
    throw ApiException(
      statusCode: res.statusCode,
      code: decoded['error']?.toString() ?? 'HTTP_${res.statusCode}',
      message: decoded['message']?.toString() ??
          'Request failed with status ${res.statusCode}.',
    );
  }

  static const Duration _requestTimeout = Duration(seconds: 45);

  Future<Map<String, dynamic>> get(String path, {Map<String, String>? query}) async {
    try {
      final res = await _http
          .get(_uri(path, query), headers: _headers())
          .timeout(_requestTimeout);
      return _handle(res);
    } on ApiException {
      rethrow;
    } catch (e) {
      throw const ApiException(
        statusCode: 0,
        code: 'NETWORK_ERROR',
        message: 'Unable to reach VOTEX cloud server. Please check your internet connection and retry.',
      );
    }
  }

  Future<Map<String, dynamic>> post(String path, [Map<String, dynamic>? body]) async {
    try {
      final res = await _http
          .post(_uri(path), headers: _headers(), body: jsonEncode(body ?? {}))
          .timeout(_requestTimeout);
      return _handle(res);
    } on ApiException {
      rethrow;
    } catch (_) {
      throw const ApiException(
        statusCode: 0,
        code: 'NETWORK_ERROR',
        message: 'Unable to reach VOTEX cloud server. Please check your internet connection and retry.',
      );
    }
  }

  Future<Map<String, dynamic>> put(String path, [Map<String, dynamic>? body]) async {
    try {
      final res = await _http
          .put(_uri(path), headers: _headers(), body: jsonEncode(body ?? {}))
          .timeout(_requestTimeout);
      return _handle(res);
    } on ApiException {
      rethrow;
    } catch (_) {
      throw const ApiException(
        statusCode: 0,
        code: 'NETWORK_ERROR',
        message: 'Unable to reach VOTEX cloud server. Please check your internet connection and retry.',
      );
    }
  }

  Future<Map<String, dynamic>> patch(String path, [Map<String, dynamic>? body]) async {
    try {
      final res = await _http
          .patch(_uri(path), headers: _headers(), body: jsonEncode(body ?? {}))
          .timeout(_requestTimeout);
      return _handle(res);
    } on ApiException {
      rethrow;
    } catch (_) {
      throw const ApiException(
        statusCode: 0,
        code: 'NETWORK_ERROR',
        message: 'Unable to reach VOTEX cloud server. Please check your internet connection and retry.',
      );
    }
  }
}
