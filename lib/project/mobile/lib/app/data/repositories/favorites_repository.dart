import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:pemob/project/mobile/lib/app/core/config/api_config.dart';

class FavoriteCityRecord {
  const FavoriteCityRecord({
    required this.id,
    required this.userId,
    required this.city,
    required this.countryCode,
  });

  final int id;
  final int userId;
  final String city;
  final String countryCode;

  factory FavoriteCityRecord.fromJson(Map<String, dynamic> json) {
    return FavoriteCityRecord(
      id: json['id'] as int,
      userId: json['user_id'] as int,
      city: json['city'] as String,
      countryCode: json['country_code'] as String? ?? 'ID',
    );
  }
}

class FavoritesRepository {
  FavoritesRepository({http.Client? client, String? baseUrl})
      : _client = client ?? http.Client(),
        _baseUrl =
            (baseUrl ?? ApiConfig.restBaseUrl).replaceAll(RegExp(r'/$'), '');

  final http.Client _client;
  final String _baseUrl;

  Future<List<FavoriteCityRecord>> listFavorites(int userId) async {
    final response = await _client
        .get(ApiConfig.restUri(_baseUrl, '/api/v1/favorites/$userId'),
            headers: ApiConfig.ngrokHeaders)
        .timeout(const Duration(seconds: 8));
    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw http.ClientException(
          'Favorites API returned ${response.statusCode}');
    }
    final payload = jsonDecode(response.body) as List<dynamic>;
    return payload
        .map(
            (item) => FavoriteCityRecord.fromJson(item as Map<String, dynamic>))
        .toList();
  }

  Future<FavoriteCityRecord> addFavorite({
    required int userId,
    required String city,
    String countryCode = 'ID',
  }) async {
    final response = await _client
        .post(
          ApiConfig.restUri(_baseUrl, '/api/v1/favorites'),
          headers: {
            'Content-Type': 'application/json',
            ...ApiConfig.ngrokHeaders
          },
          body: jsonEncode({
            'user_id': userId,
            'city': city,
            'country_code': countryCode,
          }),
        )
        .timeout(const Duration(seconds: 8));
    if (response.statusCode < 200 || response.statusCode >= 300) {
      var detail = 'Gagal menambahkan favorit (${response.statusCode})';
      try {
        final decoded = jsonDecode(response.body);
        if (decoded is Map<String, dynamic> && decoded['detail'] is String) {
          detail = decoded['detail'] as String;
        }
      } catch (_) {}
      throw http.ClientException(detail);
    }
    return FavoriteCityRecord.fromJson(
        jsonDecode(response.body) as Map<String, dynamic>);
  }

  Future<void> removeFavoriteByCity({
    required int userId,
    required String city,
  }) async {
    final uri =
        ApiConfig.restUri(_baseUrl, '/api/v1/favorites/by-city').replace(
      queryParameters: {
        'user_id': userId.toString(),
        'city': city,
      },
    );
    final response = await _client
        .delete(uri, headers: ApiConfig.ngrokHeaders)
        .timeout(const Duration(seconds: 8));
    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw http.ClientException(
          'Gagal menghapus favorit (${response.statusCode})');
    }
  }
}
