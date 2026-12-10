import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:pemob/project/mobile/lib/app/data/models/app_user.dart';

class AuthException implements Exception {
  AuthException(this.message);
  final String message;

  @override
  String toString() => message;
}

class AuthRepository {
  AuthRepository({http.Client? client, String? baseUrl})
      : _client = client ?? http.Client(),
        _baseUrl = (baseUrl ??
                const String.fromEnvironment(
                  'WEATHER_API_URL',
                  defaultValue: 'http://10.0.2.2:8000',
                ))
            .replaceAll(RegExp(r'/$'), '');

  final http.Client _client;
  final String _baseUrl;

  Future<AppUser> login(String email, String password) async {
    return _postAuth('/api/v1/auth/login', {
      'email': email.trim(),
      'password': password,
    });
  }

  Future<AppUser> register({
    required String name,
    required String email,
    required String password,
  }) async {
    return _postAuth('/api/v1/auth/register', {
      'name': name.trim(),
      'email': email.trim(),
      'password': password,
    });
  }

  Future<AppUser> _postAuth(String path, Map<String, dynamic> body) async {
    try {
      final response = await _client
          .post(
            Uri.parse('$_baseUrl$path'),
            headers: {'Content-Type': 'application/json'},
            body: jsonEncode(body),
          )
          .timeout(const Duration(seconds: 10));

      final decoded = jsonDecode(response.body);
      if (response.statusCode < 200 || response.statusCode >= 300) {
        final detail = decoded is Map<String, dynamic> && decoded['detail'] is String
            ? decoded['detail'] as String
            : 'Autentikasi gagal (${response.statusCode})';
        throw AuthException(detail);
      }

      if (decoded is! Map<String, dynamic>) {
        throw AuthException('Respons server tidak valid');
      }

      return AppUser(
        id: decoded['id'] as int,
        name: decoded['name'] as String,
        email: decoded['email'] as String,
        role: decoded['role']?.toString().toLowerCase() == 'admin'
            ? UserRole.admin
            : UserRole.user,
        isActive: decoded['is_active'] as bool? ?? true,
      );
    } on AuthException {
      rethrow;
    } catch (_) {
      throw AuthException('Tidak dapat terhubung ke server API');
    }
  }
}
