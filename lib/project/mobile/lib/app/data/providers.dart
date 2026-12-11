import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:pemob/project/mobile/lib/app/data/models/activity_log.dart';
import 'package:pemob/project/mobile/lib/app/data/models/api_log.dart';
import 'package:pemob/project/mobile/lib/app/data/models/app_user.dart';
import 'package:pemob/project/mobile/lib/app/data/models/forecast_item.dart';
import 'package:pemob/project/mobile/lib/app/data/models/role.dart';
import 'package:pemob/project/mobile/lib/app/data/models/weather_data.dart';
import 'package:pemob/project/mobile/lib/app/data/models/weather_rule.dart';
import 'package:pemob/project/mobile/lib/app/data/repositories/admin_repository.dart';
import 'package:pemob/project/mobile/lib/app/data/repositories/auth_repository.dart';
import 'package:pemob/project/mobile/lib/app/data/repositories/favorites_repository.dart';
import 'package:pemob/project/mobile/lib/app/data/repositories/mock_admin_repository.dart';
import 'package:pemob/project/mobile/lib/app/data/repositories/mock_weather_repository.dart';
import 'package:pemob/project/mobile/lib/app/data/repositories/graphql_weather_repository.dart';
import 'package:pemob/project/mobile/lib/app/data/repositories/weather_repository.dart';
import 'package:pemob/project/mobile/lib/app/data/repositories/weather_rules_repository.dart';
import 'package:pemob/project/mobile/lib/app/data/risk_rules.dart';

final weatherRepositoryProvider = Provider<WeatherRepository>((ref) {
  const useMock = bool.fromEnvironment('USE_MOCK_WEATHER', defaultValue: false);
  return useMock
      ? MockWeatherRepository()
      : GraphqlWeatherRepository(
          tokenProvider: () => ref.read(authTokenProvider),
        );
});

final weatherRulesRepositoryProvider = Provider<WeatherRulesRepository>((ref) {
  return WeatherRulesRepository();
});

final authRepositoryProvider = Provider<AuthRepository>((ref) {
  return AuthRepository();
});

final favoritesRepositoryProvider = Provider<FavoritesRepository>((ref) {
  return FavoritesRepository();
});

final currentUserProvider = StateProvider<AppUser?>((ref) => null);
final authTokenProvider = StateProvider<String?>((ref) => null);

final adminRepositoryProvider = Provider<AdminRepository>((ref) {
  return MockAdminRepository();
});

class WeatherRulesNotifier extends StateNotifier<List<WeatherRule>> {
  WeatherRulesNotifier(this._repository)
      : super(List.from(RiskRuleHelper.initialRules));

  final WeatherRulesRepository _repository;

  Future<void> refresh() async {
    try {
      final remoteRules = await _repository.getRules();
      if (mounted && remoteRules.isNotEmpty) {
        state = remoteRules;
      }
    } catch (_) {
      // Keep existing rules when offline or backend is unreachable.
    }
  }

  void setRules(List<WeatherRule> rules) {
    state = List.from(rules);
  }
}

// Weather Rules Provider (Reactive & synced with FastAPI backend)
final weatherRulesProvider =
    StateNotifierProvider<WeatherRulesNotifier, List<WeatherRule>>((ref) {
  return WeatherRulesNotifier(ref.watch(weatherRulesRepositoryProvider));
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
      : GraphqlWeatherRepository(
          forecastCity: city,
          tokenProvider: () => ref.read(authTokenProvider),
        );
  return repository.getHourlyForecast();
});

final dailyForecastProvider = FutureProvider<List<DailyForecast>>((ref) async {
  final city = ref.watch(selectedCityNameProvider);
  const useMock = bool.fromEnvironment('USE_MOCK_WEATHER', defaultValue: false);
  final repository = useMock
      ? MockWeatherRepository()
      : GraphqlWeatherRepository(
          forecastCity: city,
          tokenProvider: () => ref.read(authTokenProvider),
        );
  return repository.getDailyForecast();
});

class FavoriteCitiesNotifier extends StateNotifier<List<WeatherData>> {
  FavoriteCitiesNotifier(this._favoritesRepository, this._weatherRepository)
      : super(const []);

  final FavoritesRepository _favoritesRepository;
  final WeatherRepository _weatherRepository;

  Future<void> loadForUser(int userId) async {
    try {
      final records = await _favoritesRepository.listFavorites(userId);
      if (records.isEmpty) {
        if (mounted) state = const [];
        return;
      }
      final weatherList = await Future.wait(
        records.map((record) => _weatherRepository.getWeatherByCity(record.city)),
      );
      if (mounted) {
        state = weatherList.whereType<WeatherData>().toList();
      }
    } catch (_) {
      if (mounted) state = const [];
    }
  }

  Future<void> addCity(int? userId, WeatherData weather) async {
    if (state.any((c) => c.city.toLowerCase() == weather.city.toLowerCase())) {
      return;
    }
    if (userId != null) {
      await _favoritesRepository.addFavorite(
        userId: userId,
        city: weather.city,
        countryCode: weather.countryCode,
      );
    }
    if (mounted) {
      state = [...state, weather];
    }
  }

  Future<void> removeCity(int? userId, String cityName) async {
    if (userId != null) {
      try {
        await _favoritesRepository.removeFavoriteByCity(
          userId: userId,
          city: cityName,
        );
      } catch (_) {
        // Still remove from UI if backend record was already deleted.
      }
    }
    if (mounted) {
      state = state
          .where((c) => c.city.toLowerCase() != cityName.toLowerCase())
          .toList();
    }
  }

  void setCities(List<WeatherData> cities) {
    state = List.from(cities);
  }

  void clear() {
    state = const [];
  }
}

// Favorite Cities (starts empty; loaded per-user from FastAPI)
final favoriteCitiesProvider =
    StateNotifierProvider<FavoriteCitiesNotifier, List<WeatherData>>((ref) {
  return FavoriteCitiesNotifier(
    ref.watch(favoritesRepositoryProvider),
    ref.watch(weatherRepositoryProvider),
  );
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
