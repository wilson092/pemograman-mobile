import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:latlong2/latlong.dart';
import 'package:pemob/project/mobile/lib/app/core/constants/app_dimensions.dart';
import 'package:pemob/project/mobile/lib/app/data/models/weather_data.dart';
import 'package:pemob/project/mobile/lib/app/data/providers.dart';
import 'package:pemob/project/mobile/lib/app/data/repositories/api_weather_repository.dart';
import 'package:pemob/project/mobile/lib/app/data/risk_rules.dart';
import 'package:pemob/project/mobile/lib/app/features/map/widgets/map_controls.dart';
import 'package:pemob/project/mobile/lib/app/features/map/widgets/map_search_bar.dart';
import 'package:pemob/project/mobile/lib/app/features/map/widgets/map_weather_card.dart';

class MapScreen extends ConsumerStatefulWidget {
  const MapScreen({super.key});

  @override
  ConsumerState<MapScreen> createState() => _MapScreenState();
}

class _MapScreenState extends ConsumerState<MapScreen> {
  late final MapController _mapController;
  final TextEditingController _searchController = TextEditingController();
  WeatherData? _selectedCity;
  LatLng? _tapMarker;
  bool _isLoadingTapWeather = false;
  bool _isLoadingInitialWeather = true;
  bool _initialWeatherUnavailable = false;
  int _requestId = 0;

  static const LatLng _initialCenter = LatLng(-6.2088, 106.8456);
  static const double _initialZoom = 7.5;

  @override
  void initState() {
    super.initState();
    _mapController = MapController();
    _loadInitialWeather();
  }

  Future<void> _loadInitialWeather() async {
    final requestId = ++_requestId;
    try {
      final weather =
          await ref.read(weatherRepositoryProvider).getWeatherByCity('Jakarta');
      if (!mounted || requestId != _requestId) return;
      setState(() {
        _selectedCity = weather;
        _isLoadingInitialWeather = false;
        _initialWeatherUnavailable = weather == null;
      });
    } catch (_) {
      if (!mounted || requestId != _requestId) return;
      setState(() {
        _isLoadingInitialWeather = false;
        _initialWeatherUnavailable = true;
      });
    }
  }

  @override
  void dispose() {
    _mapController.dispose();
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _onMapTap(LatLng point) async {
    final requestId = ++_requestId;
    setState(() {
      _tapMarker = point;
      _selectedCity = null;
      _isLoadingTapWeather = true;
      _isLoadingInitialWeather = false;
    });
    final weather = await ref
        .read(weatherRepositoryProvider)
        .getWeatherNear(point.latitude, point.longitude);
    if (!mounted || requestId != _requestId) return;
    setState(() {
      _isLoadingTapWeather = false;
      _selectedCity = weather;
    });
    if (weather == null) {
      final repository = ref.read(weatherRepositoryProvider);
      final error =
          repository is ApiWeatherRepository ? repository.lastError : null;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(error == null
              ? 'Cuaca wilayah di titik ini tidak tersedia'
              : 'Cuaca titik ini gagal dimuat: $error'),
        ),
      );
    }
  }

  Future<void> _searchLocation(String query) async {
    if (query.trim().isEmpty) return;
    final requestId = ++_requestId;
    setState(() {
      _isLoadingTapWeather = true;
      _selectedCity = null;
      _tapMarker = null;
      _isLoadingInitialWeather = false;
    });
    final weather =
        await ref.read(weatherRepositoryProvider).getWeatherByCity(query);
    if (!mounted || requestId != _requestId) return;
    setState(() => _isLoadingTapWeather = false);
    if (weather == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Lokasi tidak ditemukan di peta')),
      );
      return;
    }
    setState(() => _selectedCity = weather);
    _mapController.move(LatLng(weather.latitude, weather.longitude), 9.0);
  }

  @override
  Widget build(BuildContext context) {
    final rules = ref.watch(weatherRulesProvider);
    return Scaffold(
      body: Stack(
        children: [
          FlutterMap(
            mapController: _mapController,
            options: MapOptions(
              initialCenter: _initialCenter,
              initialZoom: _initialZoom,
              onTap: (_, point) => _onMapTap(point),
            ),
            children: [
              TileLayer(
                urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                userAgentPackageName: 'com.example.pemob',
              ),
              MarkerLayer(
                markers: [
                  if (_tapMarker != null)
                    Marker(
                      point: _tapMarker!,
                      width: 46,
                      height: 54,
                      child: const Icon(
                        Icons.location_pin,
                        size: 44,
                        color: Color(0xFF2563EB),
                      ),
                    ),
                ],
              ),
            ],
          ),

          // Floating Search Bar
          Positioned(
            top: AppDimensions.space16,
            left: AppDimensions.screenPaddingH,
            right: AppDimensions.screenPaddingH,
            child: MapSearchBar(
              controller: _searchController,
              onSubmitted: _searchLocation,
              onClear: () {
                _searchController.clear();
                setState(() {});
              },
            ),
          ),

          // Floating Controls
          Positioned(
            right: AppDimensions.screenPaddingH,
            top: 80,
            child: MapControls(
              onZoomIn: () => _mapController.move(
                _mapController.camera.center,
                _mapController.camera.zoom + 1,
              ),
              onZoomOut: () => _mapController.move(
                _mapController.camera.center,
                _mapController.camera.zoom - 1,
              ),
              onRecenter: () =>
                  _mapController.move(_initialCenter, _initialZoom),
            ),
          ),

          // Floating Bottom Weather Card
          if (_isLoadingTapWeather || _isLoadingInitialWeather)
            const Positioned(
              left: AppDimensions.screenPaddingH,
              right: AppDimensions.screenPaddingH,
              bottom: AppDimensions.space16,
              child: Card(
                child: Padding(
                  padding: EdgeInsets.all(16),
                  child: Row(
                    children: [
                      SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      ),
                      SizedBox(width: 12),
                      Text('Memuat cuaca Jakarta...'),
                    ],
                  ),
                ),
              ),
            ),
          if (_selectedCity != null && !_isLoadingTapWeather)
            Positioned(
              left: AppDimensions.screenPaddingH,
              right: AppDimensions.screenPaddingH,
              bottom: AppDimensions.space16,
              child: MapWeatherCard(
                weather: _selectedCity!,
                riskLevel: RiskRuleHelper.calculateRisk(
                  _selectedCity!.temperature,
                  rules,
                  override: _selectedCity!.riskOverride,
                ),
                onClose: () => setState(() => _selectedCity = null),
              ),
            ),
          if (_initialWeatherUnavailable &&
              !_isLoadingInitialWeather &&
              !_isLoadingTapWeather &&
              _selectedCity == null)
            Positioned(
              left: AppDimensions.screenPaddingH,
              right: AppDimensions.screenPaddingH,
              bottom: AppDimensions.space16,
              child: Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Row(
                    children: [
                      const Expanded(
                        child: Text('Cuaca Jakarta tidak dapat dimuat.'),
                      ),
                      TextButton(
                        onPressed: () {
                          setState(() {
                            _isLoadingInitialWeather = true;
                            _initialWeatherUnavailable = false;
                          });
                          _loadInitialWeather();
                        },
                        child: const Text('Coba lagi'),
                      ),
                    ],
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
