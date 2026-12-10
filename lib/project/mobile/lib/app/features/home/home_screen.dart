import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:pemob/project/mobile/lib/app/core/constants/app_dimensions.dart';
import 'package:pemob/project/mobile/lib/app/core/theme/app_colors.dart';
import 'package:pemob/project/mobile/lib/app/core/theme/app_text_styles.dart';
import 'package:pemob/project/mobile/lib/app/data/providers.dart';
import 'package:pemob/project/mobile/lib/app/data/risk_rules.dart';
import 'package:pemob/project/mobile/lib/app/features/home/widgets/favorite_cities_grid.dart';
import 'package:pemob/project/mobile/lib/app/features/home/widgets/forecast_sections.dart';
import 'package:pemob/project/mobile/lib/app/features/home/widgets/live_conditions_card.dart';
import 'package:pemob/project/mobile/lib/app/features/home/widgets/risk_analysis_card.dart';
import 'package:pemob/project/mobile/lib/app/widgets/aqi_card.dart';

class HomeScreen extends ConsumerStatefulWidget {
  const HomeScreen({super.key});

  @override
  ConsumerState<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends ConsumerState<HomeScreen> {
  final _searchController = TextEditingController();
  String? _searchError;

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _searchCity(String query) async {
    if (query.trim().isEmpty) return;
    final found =
        await ref.read(weatherRepositoryProvider).getWeatherByCity(query);
    if (!mounted) return;
    if (found != null) {
      ref.read(selectedCityNameProvider.notifier).state = found.city;
      setState(() => _searchError = null);
    } else {
      setState(() => _searchError = 'Kota tidak ditemukan');
    }
  }

  Future<void> _addNextFavoriteCity() async {
    final controller = TextEditingController();
    final cityName = await showDialog<String>(
      context: context,
      builder: (dialogCtx) => AlertDialog(
        title: const Text('Tambah Kota Favorit'),
        content: TextField(
          controller: controller,
          autofocus: true,
          textInputAction: TextInputAction.done,
          decoration: const InputDecoration(
            hintText: 'Contoh: Bandung, Yogyakarta, Tokyo',
          ),
          onSubmitted: (value) => Navigator.of(dialogCtx).pop(value.trim()),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogCtx).pop(),
            child: const Text('Batal'),
          ),
          FilledButton(
            onPressed: () =>
                Navigator.of(dialogCtx).pop(controller.text.trim()),
            child: const Text('Tambah'),
          ),
        ],
      ),
    );
    controller.dispose();

    if (cityName == null || cityName.isEmpty || !mounted) return;

    final currentFavorites = ref.read(favoriteCitiesProvider);
    if (currentFavorites
        .any((c) => c.city.toLowerCase() == cityName.toLowerCase())) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('$cityName sudah ada di favorit')),
      );
      return;
    }

    final weather =
        await ref.read(weatherRepositoryProvider).getWeatherByCity(cityName);
    if (!mounted) return;
    if (weather == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Kota "$cityName" tidak ditemukan')),
      );
      return;
    }

    try {
      final user = ref.read(currentUserProvider);
      await ref
          .read(favoriteCitiesProvider.notifier)
          .addCity(user?.id, weather);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('${weather.city} ditambahkan ke favorit')),
      );
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Gagal menambahkan favorit: $error')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final currentWeatherAsync = ref.watch(selectedCityWeatherProvider);
    final rules = ref.watch(weatherRulesProvider);
    final favorites = ref.watch(favoriteCitiesProvider);
    final hourlyAsync = ref.watch(hourlyForecastProvider);
    final dailyAsync = ref.watch(dailyForecastProvider);

    return Scaffold(
      backgroundColor: AppColors.background,
      body: SingleChildScrollView(
        padding: const EdgeInsets.symmetric(
          horizontal: AppDimensions.screenPaddingH,
          vertical: AppDimensions.space12,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            TextField(
              controller: _searchController,
              onSubmitted: _searchCity,
              textInputAction: TextInputAction.search,
              decoration: InputDecoration(
                hintText: 'Cari kota...',
                prefixIcon: const Icon(Icons.search,
                    size: 20, color: AppColors.textSecondary),
                suffixIcon: _searchController.text.isNotEmpty
                    ? IconButton(
                        icon: const Icon(Icons.close, size: 18),
                        onPressed: () {
                          _searchController.clear();
                          setState(() => _searchError = null);
                        },
                      )
                    : null,
                contentPadding:
                    const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              ),
            ),
            if (_searchError != null) ...[
              const SizedBox(height: 4),
              Text(
                _searchError!,
                style: AppTextStyles.caption.copyWith(color: AppColors.error),
              ),
            ],
            const SizedBox(height: AppDimensions.space16),
            currentWeatherAsync.when(
              loading: () => const Padding(
                padding: EdgeInsets.all(32),
                child: Center(child: CircularProgressIndicator()),
              ),
              error: (error, _) => Card(
                child: Padding(
                  padding: const EdgeInsets.all(20),
                  child: Column(
                    children: [
                      const Icon(Icons.cloud_off_outlined, size: 36),
                      const SizedBox(height: 8),
                      const Text('Cuaca live belum dapat dimuat'),
                      const SizedBox(height: 8),
                      Text('$error', textAlign: TextAlign.center),
                      const SizedBox(height: 12),
                      FilledButton.icon(
                        onPressed: () => ref
                            .read(selectedCityWeatherReloadProvider.notifier)
                            .state++,
                        icon: const Icon(Icons.refresh),
                        label: const Text('Coba lagi'),
                      ),
                    ],
                  ),
                ),
              ),
              data: (currentWeather) {
                final currentRisk = RiskRuleHelper.calculateRisk(
                  currentWeather.temperature,
                  rules,
                  override: currentWeather.riskOverride,
                );
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    LiveConditionsCard(weather: currentWeather),
                    const SizedBox(height: AppDimensions.space12),
                    RiskAnalysisCard(
                      temperature: currentWeather.temperature,
                      riskLevel: currentRisk,
                      rules: rules,
                    ),
                    const SizedBox(height: AppDimensions.space12),
                    AqiCard(aqi: currentWeather.airQuality),
                  ],
                );
              },
            ),
            const SizedBox(height: AppDimensions.space20),
            HourlyForecastSection(hourlyAsync: hourlyAsync),
            const SizedBox(height: AppDimensions.space20),
            DailyForecastSection(dailyAsync: dailyAsync),
            const SizedBox(height: AppDimensions.space20),
            FavoriteCitiesGrid(
              favorites: favorites,
              rules: rules,
              onSelectCity: (city) {
                ref.read(selectedCityNameProvider.notifier).state = city.city;
              },
              onRemoveCity: (cityName) {
                final user = ref.read(currentUserProvider);
                ref
                    .read(favoriteCitiesProvider.notifier)
                    .removeCity(user?.id, cityName);
              },
              onAddCity: _addNextFavoriteCity,
            ),
            const SizedBox(height: AppDimensions.space24),
          ],
        ),
      ),
    );
  }
}
