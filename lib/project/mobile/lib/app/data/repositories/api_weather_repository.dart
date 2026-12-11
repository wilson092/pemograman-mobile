import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:pemob/project/mobile/lib/app/data/models/air_quality.dart';
import 'package:pemob/project/mobile/lib/app/data/models/forecast_item.dart';
import 'package:pemob/project/mobile/lib/app/data/models/weather_data.dart';
import 'package:pemob/project/mobile/lib/app/data/repositories/weather_repository.dart';

class ApiWeatherRepository implements WeatherRepository {
  ApiWeatherRepository({
    http.Client? client,
    String? baseUrl,
    this.forecastCity = 'Jakarta',
    String? Function()? tokenProvider,
  })  : _client = client ?? http.Client(),
        _baseUrl = (baseUrl ??
                const String.fromEnvironment(
                  'WEATHER_API_URL',
                  defaultValue: 'http://10.0.2.2:8000',
                ))
            .replaceAll(RegExp(r'/$'), ''),
        _tokenProvider = tokenProvider;

  final http.Client _client;
  final String _baseUrl;
  final String forecastCity;
  final String? Function()? _tokenProvider;
  String? lastError;

  Future<Map<String, dynamic>> _get(String path) async {
    final headers = <String, String>{};
    final token = _tokenProvider?.call();
    if (token != null && token.isNotEmpty) {
      headers['Authorization'] = 'Bearer $token';
    }
    final response = await _client
        .get(Uri.parse('$_baseUrl$path'), headers: headers)
        .timeout(const Duration(seconds: 12));
    if (response.statusCode < 200 || response.statusCode >= 300) {
      var detail = 'Weather API returned ${response.statusCode}';
      try {
        final body = jsonDecode(response.body);
        if (body is Map<String, dynamic> && body['detail'] is String) {
          detail = body['detail'] as String;
        }
      } on FormatException {
        // Retain the status-based message for non-JSON error responses.
      }
      throw http.ClientException(detail);
    }
    return jsonDecode(response.body) as Map<String, dynamic>;
  }

  WeatherData _weather(Map<String, dynamic> json) => WeatherData(
        city: json['city'] as String,
        countryCode: json['country_code'] as String? ?? 'ID',
        temperature: (json['temperature'] as num).toDouble(),
        condition: json['condition'] as String,
        humidity: json['humidity'] as int,
        pressure: json['pressure'] as int,
        windSpeed: (json['wind_speed'] as num).toDouble(),
        airQuality: AirQuality(
          index: json['aqi'] as int?,
          category: json['aqi_category'] as String? ?? 'Tidak tersedia',
          criticalParameter: json['critical_parameter'] as String? ?? 'PM2.5',
          details: json['aqi_details'] as String? ?? '',
        ),
        lat: (json['latitude'] as num).toDouble(),
        lon: (json['longitude'] as num).toDouble(),
      );

  @override
  Future<WeatherData?> getWeatherByCity(String cityName) async {
    try {
      return _weather(await _get(
          '/api/v1/weather/current?city=${Uri.encodeQueryComponent(cityName)}'));
    } on http.ClientException {
      return null;
    } on FormatException {
      return null;
    } catch (_) {
      return null;
    }
  }

  @override
  Future<WeatherData?> getWeatherNear(double latitude, double longitude) async {
    try {
      lastError = null;
      return _weather(await _get(
        '/api/v1/weather/current/near?lat=$latitude&lon=$longitude',
      ));
    } on http.ClientException catch (error) {
      lastError = error.message;
      return null;
    } on FormatException catch (error) {
      lastError = 'Respons cuaca tidak valid: ${error.message}';
      return null;
    } catch (error) {
      lastError = error.toString();
      return null;
    }
  }

  Future<Map<String, dynamic>> _forecast() => _get(
        '/api/v1/weather/forecast?city=${Uri.encodeQueryComponent(forecastCity)}',
      );

  @override
  Future<List<HourlyForecast>> getHourlyForecast() async {
    final json = await _forecast();
    return (json['hourly'] as List<dynamic>).map((item) {
      final row = item as Map<String, dynamic>;
      return HourlyForecast(
        time: row['time'] as String,
        temperature: row['temperature'] as int,
        condition: row['condition'] as String,
        icon: row['icon'] as String? ?? 'cloud',
      );
    }).toList();
  }

  @override
  Future<List<DailyForecast>> getDailyForecast() async {
    final json = await _forecast();
    return (json['daily'] as List<dynamic>).map((item) {
      final row = item as Map<String, dynamic>;
      return DailyForecast(
        dayName: row['day_name'] as String,
        condition: row['condition'] as String,
        minTemp: row['min_temp'] as int,
        maxTemp: row['max_temp'] as int,
        icon: row['icon'] as String? ?? 'cloud',
      );
    }).toList();
  }

  @override
  Future<List<WeatherData>> getFavoriteCities() async => const [];

  @override
  Future<List<WeatherData>> getAllCities() async => const [];
}
