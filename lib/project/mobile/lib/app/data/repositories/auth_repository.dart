import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:pemob/project/mobile/lib/app/core/config/api_config.dart';
import 'package:pemob/project/mobile/lib/app/data/models/app_user.dart';

class AuthException implements Exception {
  AuthException(this.message);
  final String message;

  @override
  String toString() => message;
}

class AuthRepository {
  AuthRepository({http.Client? client, String? baseUrl, String? graphqlUrl})
      : _client = client ?? http.Client(),
        _baseUrl =
            (baseUrl ?? ApiConfig.restBaseUrl).replaceAll(RegExp(r'/$'), ''),
        _graphqlUrl =
            (graphqlUrl ?? ApiConfig.graphqlUrl).replaceAll(RegExp(r'/$'), '');

  final http.Client _client;
  final String _baseUrl;
  final String _graphqlUrl;
  String? lastAccessToken;

  static const String _googleLoginMutation = r'''
    mutation LoginWithGoogle($idToken: String!) {
      loginWithGoogle(idToken: $idToken) {
        accessToken
        tokenType
        user {
          id
          name
          email
          role
          isActive
        }
      }
    }
  ''';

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

  Future<AppUser> loginWithGoogle(String idToken) async {
    try {
      final response = await _client
          .post(
            Uri.parse(_graphqlUrl),
            headers: {
              'Content-Type': 'application/json',
              ...ApiConfig.ngrokHeaders,
            },
            body: jsonEncode({
              'query': _googleLoginMutation,
              'variables': {'idToken': idToken},
            }),
          )
          .timeout(const Duration(seconds: 12));

      final decoded = jsonDecode(response.body);
      if (response.statusCode < 200 || response.statusCode >= 300) {
        throw AuthException('Login Google gagal (${response.statusCode})');
      }
      if (decoded is! Map<String, dynamic>) {
        throw AuthException('Respons GraphQL tidak valid');
      }
      final errors = decoded['errors'];
      if (errors is List && errors.isNotEmpty) {
        final first = errors.first;
        final msg = first is Map<String, dynamic> && first['message'] is String
            ? first['message'] as String
            : 'Verifikasi Google gagal';
        throw AuthException(msg);
      }

      final payload =
          (decoded['data'] as Map<String, dynamic>?)?['loginWithGoogle']
              as Map<String, dynamic>?;
      if (payload == null) {
        throw AuthException('Data login Google tidak ditemukan');
      }
      lastAccessToken = payload['accessToken'] as String?;
      final userJson = payload['user'] as Map<String, dynamic>;
      return AppUser(
        id: (userJson['id'] as num).toInt(),
        name: userJson['name'] as String,
        email: userJson['email'] as String,
        role: userJson['role']?.toString().toLowerCase() == 'admin'
            ? UserRole.admin
            : UserRole.user,
        isActive: userJson['isActive'] as bool? ?? true,
      );
    } on AuthException {
      rethrow;
    } catch (_) {
      throw AuthException('Tidak dapat terhubung ke server GraphQL');
    }
  }

  Future<AppUser> _postAuth(String path, Map<String, dynamic> body) async {
    try {
      final response = await _client
          .post(
            ApiConfig.restUri(_baseUrl, path),
            headers: {
              'Content-Type': 'application/json',
              ...ApiConfig.ngrokHeaders,
            },
            body: jsonEncode(body),
          )
          .timeout(const Duration(seconds: 10));

      final decoded = jsonDecode(response.body);
      if (response.statusCode < 200 || response.statusCode >= 300) {
        final detail =
            decoded is Map<String, dynamic> && decoded['detail'] is String
                ? decoded['detail'] as String
                : 'Autentikasi gagal (${response.statusCode})';
        throw AuthException(detail);
      }

      if (decoded is! Map<String, dynamic>) {
        throw AuthException('Respons server tidak valid');
      }

      lastAccessToken = decoded['access_token'] as String?;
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
