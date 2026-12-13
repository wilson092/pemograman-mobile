import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:pemob/project/mobile/lib/app/core/config/api_config.dart';
import 'package:pemob/project/mobile/lib/app/data/models/air_quality.dart';
import 'package:pemob/project/mobile/lib/app/data/models/forecast_item.dart';
import 'package:pemob/project/mobile/lib/app/data/models/weather_data.dart';
import 'package:pemob/project/mobile/lib/app/data/repositories/weather_repository.dart';

class GraphqlWeatherRepository implements WeatherRepository {
  GraphqlWeatherRepository({
    http.Client? client,
    String? graphqlUrl,
    this.forecastCity = 'Jakarta',
    String? Function()? tokenProvider,
  })  : _client = client ?? http.Client(),
        _graphqlUrl =
            (graphqlUrl ?? ApiConfig.graphqlUrl).replaceAll(RegExp(r'/$'), ''),
        _tokenProvider = tokenProvider;

  final http.Client _client;
  final String _graphqlUrl;
  final String forecastCity;
  final String? Function()? _tokenProvider;
  String? lastError;

  static const String _weatherQuery = r'''
    query GetWeather($city: String!) {
      weather(city: $city) {
        city
        countryCode
        temperature
        condition
        humidity
        pressure
        windSpeed
        latitude
        longitude
        aqi
        aqiCategory
        criticalParameter
        aqiDetails
      }
    }
  ''';

  static const String _weatherNearQuery = r'''
    query GetWeatherByCoordinates($latitude: Float!, $longitude: Float!) {
      weatherByCoordinates(latitude: $latitude, longitude: $longitude) {
        city
        countryCode
        temperature
        condition
        humidity
        pressure
        windSpeed
        latitude
        longitude
        aqi
        aqiCategory
        criticalParameter
        aqiDetails
      }
    }
  ''';

  static const String _forecastQuery = r'''
    query GetForecast($city: String!) {
      forecast(city: $city) {
        hourly {
          time
          temperature
          condition
          icon
        }
        daily {
          dayName
          condition
          minTemp
          maxTemp
          icon
        }
      }
    }
  ''';

  Future<Map<String, dynamic>> _query(
    String document,
    Map<String, dynamic> variables,
  ) async {
    final headers = <String, String>{
      'Content-Type': 'application/json',
      ...ApiConfig.ngrokHeaders,
    };
    final token = _tokenProvider?.call();
    if (token != null && token.isNotEmpty) {
      headers['Authorization'] = 'Bearer $token';
    }
    final response = await _client
        .post(
          Uri.parse(_graphqlUrl),
          headers: headers,
          body: jsonEncode({
            'query': document,
            'variables': variables,
          }),
        )
        .timeout(const Duration(seconds: 12));

    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw http.ClientException(
        'GraphQL API returned ${response.statusCode}',
      );
    }

    final decoded = jsonDecode(response.body);
    if (decoded is! Map<String, dynamic>) {
      throw const FormatException('Respons GraphQL tidak valid');
    }

    final errors = decoded['errors'];
    if (errors is List && errors.isNotEmpty) {
      final first = errors.first;
      final message =
          first is Map<String, dynamic> && first['message'] is String
              ? first['message'] as String
              : 'Permintaan GraphQL gagal';
      throw http.ClientException(message);
    }

    final data = decoded['data'];
    if (data is! Map<String, dynamic>) {
      throw const FormatException('Data GraphQL tidak ditemukan');
    }
    return data;
  }

  WeatherData _weatherFromGraphql(Map<String, dynamic> json) => WeatherData(
        city: json['city'] as String,
        countryCode: json['countryCode'] as String? ?? 'ID',
        temperature: (json['temperature'] as num).toDouble(),
        condition: json['condition'] as String,
        humidity: (json['humidity'] as num).toInt(),
        pressure: (json['pressure'] as num).toInt(),
        windSpeed: (json['windSpeed'] as num).toDouble(),
        airQuality: AirQuality(
          index: (json['aqi'] as num?)?.toInt(),
          category: json['aqiCategory'] as String? ?? 'Tidak tersedia',
          criticalParameter: json['criticalParameter'] as String? ?? 'PM2.5',
          details: json['aqiDetails'] as String? ?? '',
        ),
        lat: (json['latitude'] as num).toDouble(),
        lon: (json['longitude'] as num).toDouble(),
      );

  @override
  Future<WeatherData?> getWeatherByCity(String cityName) async {
    try {
      lastError = null;
      final data = await _query(_weatherQuery, {'city': cityName});
      return _weatherFromGraphql(data['weather'] as Map<String, dynamic>);
    } on http.ClientException catch (error) {
      lastError = error.message;
      return null;
    } on FormatException catch (error) {
      lastError = error.message;
      return null;
    } catch (error) {
      lastError = error.toString();
      return null;
    }
  }

  @override
  Future<WeatherData?> getWeatherNear(double latitude, double longitude) async {
    try {
      lastError = null;
      final data = await _query(_weatherNearQuery, {
        'latitude': latitude,
        'longitude': longitude,
      });
      return _weatherFromGraphql(
          data['weatherByCoordinates'] as Map<String, dynamic>);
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

  @override
  Future<List<HourlyForecast>> getHourlyForecast() async {
    final data = await _query(_forecastQuery, {'city': forecastCity});
    final forecast = data['forecast'] as Map<String, dynamic>;
    return (forecast['hourly'] as List<dynamic>).map((item) {
      final row = item as Map<String, dynamic>;
      return HourlyForecast(
        time: row['time'] as String,
        temperature: (row['temperature'] as num).toInt(),
        condition: row['condition'] as String,
        icon: row['icon'] as String? ?? 'cloud',
      );
    }).toList();
  }

  @override
  Future<List<DailyForecast>> getDailyForecast() async {
    final data = await _query(_forecastQuery, {'city': forecastCity});
    final forecast = data['forecast'] as Map<String, dynamic>;
    return (forecast['daily'] as List<dynamic>).map((item) {
      final row = item as Map<String, dynamic>;
      return DailyForecast(
        dayName: row['dayName'] as String,
        condition: row['condition'] as String,
        minTemp: (row['minTemp'] as num).toInt(),
        maxTemp: (row['maxTemp'] as num).toInt(),
        icon: row['icon'] as String? ?? 'cloud',
      );
    }).toList();
  }

  @override
  Future<List<WeatherData>> getFavoriteCities() async => const [];

  @override
  Future<List<WeatherData>> getAllCities() async => const [];
}
