import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:pemob/project/mobile/lib/app/data/models/weather_rule.dart';
import 'package:pemob/project/mobile/lib/app/data/risk_rules.dart';

class WeatherRulesRepository {
  WeatherRulesRepository({http.Client? client, String? baseUrl})
      : _client = client ?? http.Client(),
        _baseUrl = (baseUrl ??
                const String.fromEnvironment(
                  'WEATHER_API_URL',
                  defaultValue: 'http://10.0.2.2:8000',
                ))
            .replaceAll(RegExp(r'/$'), '');

  final http.Client _client;
  final String _baseUrl;

  Future<List<WeatherRule>> getRules() async {
    final response = await _client
        .get(Uri.parse('$_baseUrl/api/v1/weather/rules'))
        .timeout(const Duration(seconds: 8));
    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw http.ClientException(
          'Weather rules API returned ${response.statusCode}');
    }

    return _parseRules(jsonDecode(response.body));
  }

  List<WeatherRule> _parseRules(dynamic payload) {
    if (payload is! List) {
      throw const FormatException('Weather rules response must be a list');
    }

    final parsed = payload.map((item) {
      if (item is! Map<String, dynamic>) {
        throw const FormatException('Invalid weather rule');
      }
      final level = switch (item['level']?.toString().toLowerCase()) {
        'low' || 'rendah' => RiskLevel.rendah,
        'moderate' || 'medium' || 'sedang' => RiskLevel.sedang,
        'high' || 'tinggi' => RiskLevel.tinggi,
        _ => throw FormatException('Unknown risk level: ${item['level']}'),
      };
      final min = item['min_temperature'];
      final max = item['max_temperature'];
      if (min is! num || max is! num || min >= max) {
        throw const FormatException('Invalid weather rule temperature range');
      }
      return WeatherRule(
        level: level,
        minTemp: min.toDouble(),
        maxTemp: max.toDouble(),
      );
    }).toList();

    if (RiskRuleHelper.validateRules(parsed) != null) {
      throw const FormatException(
          'Weather rules are incomplete or inconsistent');
    }
    return parsed;
  }
}
