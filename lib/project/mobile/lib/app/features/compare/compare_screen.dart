import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:pemob/project/mobile/lib/app/core/constants/app_dimensions.dart';
import 'package:pemob/project/mobile/lib/app/core/theme/app_colors.dart';
import 'package:pemob/project/mobile/lib/app/core/theme/app_text_styles.dart';
import 'package:pemob/project/mobile/lib/app/data/models/weather_data.dart';
import 'package:pemob/project/mobile/lib/app/data/providers.dart';
import 'package:pemob/project/mobile/lib/app/data/risk_rules.dart';
import 'package:pemob/project/mobile/lib/app/features/compare/widgets/compare_city_card.dart';
import 'package:pemob/project/mobile/lib/app/features/compare/widgets/compare_summary_card.dart';

class CompareScreen extends ConsumerStatefulWidget {
  const CompareScreen({super.key});

  @override
  ConsumerState<CompareScreen> createState() => _CompareScreenState();
}

class _CompareScreenState extends ConsumerState<CompareScreen> {
  final _cityAController = TextEditingController();
  final _cityBController = TextEditingController();
  WeatherData? _cityA;
  WeatherData? _cityB;
  bool _loadingA = false;
  bool _loadingB = false;
  String? _errorA;
  String? _errorB;
  int _requestA = 0;
  int _requestB = 0;

  @override
  void dispose() {
    _cityAController.dispose();
    _cityBController.dispose();
    super.dispose();
  }

  Future<void> _searchCity(String query, bool isCityA) async {
    final trimmedQuery = query.trim();
    if (trimmedQuery.isEmpty) {
      setState(() {
        if (isCityA) {
          _errorA = 'Masukkan nama Kota A';
        } else {
          _errorB = 'Masukkan nama Kota B';
        }
      });
      return;
    }

    if (trimmedQuery.toLowerCase() ==
        (isCityA ? _cityB?.city : _cityA?.city)?.toLowerCase()) {
      setState(() {
        if (isCityA) {
          _errorA = 'Pilih kota yang berbeda dari Kota B';
        } else {
          _errorB = 'Pilih kota yang berbeda dari Kota A';
        }
      });
      return;
    }

    final requestId = isCityA ? ++_requestA : ++_requestB;
    setState(() {
      if (isCityA) {
        _loadingA = true;
        _errorA = null;
      } else {
        _loadingB = true;
        _errorB = null;
      }
    });

    final weather = await ref
        .read(weatherRepositoryProvider)
        .getWeatherByCity(trimmedQuery);
    if (!mounted || requestId != (isCityA ? _requestA : _requestB)) return;

    setState(() {
      if (isCityA) {
        _loadingA = false;
        _cityA = weather;
        _errorA = weather == null
            ? 'Kota tidak ditemukan atau cuaca tidak tersedia'
            : null;
      } else {
        _loadingB = false;
        _cityB = weather;
        _errorB = weather == null
            ? 'Kota tidak ditemukan atau cuaca tidak tersedia'
            : null;
      }
    });
  }

  Widget _buildCitySearch({required bool isCityA}) {
    final label = isCityA ? 'KOTA A' : 'KOTA B';
    final controller = isCityA ? _cityAController : _cityBController;
    final error = isCityA ? _errorA : _errorB;
    final loading = isCityA ? _loadingA : _loadingB;

    return Expanded(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label,
              style:
                  AppTextStyles.label.copyWith(color: AppColors.textSecondary)),
          const SizedBox(height: 6),
          TextField(
            key: ValueKey(label),
            controller: controller,
            textInputAction: TextInputAction.search,
            onSubmitted: (query) => _searchCity(query, isCityA),
            decoration: InputDecoration(
              hintText: 'Cari kota...',
              prefixIcon: const Icon(Icons.search),
              suffixIcon: loading
                  ? const Padding(
                      padding: EdgeInsets.all(12),
                      child: SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      ),
                    )
                  : IconButton(
                      tooltip: 'Cari $label',
                      icon: const Icon(Icons.arrow_forward),
                      onPressed: () => _searchCity(controller.text, isCityA),
                    ),
              errorText: error,
              filled: true,
              fillColor: Colors.white,
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(AppDimensions.radiusInput),
              ),
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final rules = ref.watch(weatherRulesProvider);
    final cityA = _cityA;
    final cityB = _cityB;
    final riskA = cityA == null
        ? null
        : RiskRuleHelper.calculateRisk(cityA.temperature, rules,
            override: cityA.riskOverride);
    final riskB = cityB == null
        ? null
        : RiskRuleHelper.calculateRisk(cityB.temperature, rules,
            override: cityB.riskOverride);

    return Scaffold(
      backgroundColor: AppColors.background,
      body: SingleChildScrollView(
        padding: const EdgeInsets.symmetric(
          horizontal: AppDimensions.screenPaddingH,
          vertical: AppDimensions.space16,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              'Pilih 2 Kota untuk Dibandingkan',
              style: AppTextStyles.titleCard.copyWith(fontSize: 15),
            ),
            const SizedBox(height: AppDimensions.space12),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _buildCitySearch(isCityA: true),
                const SizedBox(width: 12),
                _buildCitySearch(isCityA: false),
              ],
            ),
            if (cityA != null || cityB != null) ...[
              const SizedBox(height: AppDimensions.space16),
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: cityA == null
                        ? const SizedBox.shrink()
                        : CompareCityCard(weather: cityA, riskLevel: riskA!),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: cityB == null
                        ? const SizedBox.shrink()
                        : CompareCityCard(weather: cityB, riskLevel: riskB!),
                  ),
                ],
              ),
            ],
            if (cityA != null && cityB != null) ...[
              const SizedBox(height: AppDimensions.space20),
              CompareSummaryCard(
                cityA: cityA,
                cityB: cityB,
              ),
            ],
            const SizedBox(height: AppDimensions.space24),
          ],
        ),
      ),
    );
  }
}
