import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:pemob/project/mobile/lib/app/data/models/activity_log.dart';
import 'package:pemob/project/mobile/lib/app/data/models/api_log.dart';
import 'package:pemob/project/mobile/lib/app/data/models/app_user.dart';
import 'package:pemob/project/mobile/lib/app/data/models/forecast_item.dart';
import 'package:pemob/project/mobile/lib/app/data/models/role.dart';
import 'package:pemob/project/mobile/lib/app/data/models/weather_data.dart';
import 'package:pemob/project/mobile/lib/app/data/models/weather_rule.dart';
import 'package:pemob/project/mobile/lib/app/data/repositories/admin_repository.dart';
import 'package:pemob/project/mobile/lib/app/data/repositories/mock_admin_repository.dart';
import 'package:pemob/project/mobile/lib/app/data/repositories/mock_weather_repository.dart';
import 'package:pemob/project/mobile/lib/app/data/repositories/api_weather_repository.dart';
import 'package:pemob/project/mobile/lib/app/data/repositories/weather_repository.dart';
import 'package:pemob/project/mobile/lib/app/data/risk_rules.dart';

final weatherRepositoryProvider = Provider<WeatherRepository>((ref) {
  const useMock = bool.fromEnvironment('USE_MOCK_WEATHER', defaultValue: false);
  return useMock ? MockWeatherRepository() : ApiWeatherRepository();
});

final adminRepositoryProvider = Provider<AdminRepository>((ref) {
  return MockAdminRepository();
});

// Weather Rules Provider (In-memory reactive)
final weatherRulesProvider = StateProvider<List<WeatherRule>>((ref) {
  return List.from(RiskRuleHelper.initialRules);
});

// The dashboard starts with live Jakarta weather; no seeded weather is shown as current data.
final selectedCityNameProvider = StateProvider<String>((ref) => 'Jakarta');
final selectedCityWeatherReloadProvider = StateProvider<int>((ref) => 0);

final selectedCityWeatherProvider = FutureProvider<WeatherData>((ref) async {
  final city = ref.watch(selectedCityNameProvider);
  ref.watch(selectedCityWeatherReloadProvider);
  final weather =
      await ref.watch(weatherRepositoryProvider).getWeatherByCity(city);
  if (weather == null) {
    throw Exception(
        'Cuaca $city tidak dapat dimuat. Periksa koneksi ke server API.');
  }
  return weather;
});

// Forecast Providers
final hourlyForecastProvider =
    FutureProvider<List<HourlyForecast>>((ref) async {
  final city = ref.watch(selectedCityNameProvider);
  const useMock = bool.fromEnvironment('USE_MOCK_WEATHER', defaultValue: false);
  final repository = useMock
      ? MockWeatherRepository()
      : ApiWeatherRepository(forecastCity: city);
  return repository.getHourlyForecast();
});

final dailyForecastProvider = FutureProvider<List<DailyForecast>>((ref) async {
  final city = ref.watch(selectedCityNameProvider);
  const useMock = bool.fromEnvironment('USE_MOCK_WEATHER', defaultValue: false);
  final repository = useMock
      ? MockWeatherRepository()
      : ApiWeatherRepository(forecastCity: city);
  return repository.getDailyForecast();
});

// Favorite Cities
final favoriteCitiesProvider = StateProvider<List<WeatherData>>((ref) {
  return [
    MockWeatherRepository.seedCities.firstWhere((c) => c.city == 'Bandung'),
    MockWeatherRepository.seedCities.firstWhere((c) => c.city == 'Surabaya'),
    MockWeatherRepository.seedCities.firstWhere((c) => c.city == 'Medan'),
  ];
});

// Admin Providers
final adminUsersProvider = StateProvider<List<AppUser>>((ref) {
  return List.from(MockAdminRepository.seedUsers);
});

final adminRolesProvider = StateProvider<List<Role>>((ref) {
  return List.from(MockAdminRepository.seedRoles);
});

final activityLogsProvider = StateProvider<List<ActivityLog>>((ref) {
  return List.from(MockAdminRepository.seedActivityLogs);
});

final apiLogsProvider = StateProvider<List<ApiLog>>((ref) {
  return List.from(MockAdminRepository.seedApiLogs);
});
