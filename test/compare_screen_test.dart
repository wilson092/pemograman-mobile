import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pemob/project/mobile/lib/app/data/models/air_quality.dart';
import 'package:pemob/project/mobile/lib/app/data/models/forecast_item.dart';
import 'package:pemob/project/mobile/lib/app/data/models/weather_data.dart';
import 'package:pemob/project/mobile/lib/app/data/providers.dart';
import 'package:pemob/project/mobile/lib/app/data/repositories/weather_repository.dart';
import 'package:pemob/project/mobile/lib/app/features/compare/compare_screen.dart';

class _CompareWeatherRepository implements WeatherRepository {
  final Map<String, WeatherData> weatherByCity;
  final searchedCities = <String>[];

  _CompareWeatherRepository(this.weatherByCity);

  @override
  Future<WeatherData?> getWeatherByCity(String cityName) async {
    searchedCities.add(cityName);
    return weatherByCity[cityName.toLowerCase()];
  }

  @override
  Future<WeatherData?> getWeatherNear(
          double latitude, double longitude) async =>
      null;

  @override
  Future<List<HourlyForecast>> getHourlyForecast() async => [];

  @override
  Future<List<DailyForecast>> getDailyForecast() async => [];

  @override
  Future<List<WeatherData>> getFavoriteCities() async => [];

  @override
  Future<List<WeatherData>> getAllCities() async => [];
}

WeatherData _weather({
  required String city,
  required double temperature,
  required int humidity,
  required double wind,
  required int? airIndex,
  required String airCategory,
}) =>
    WeatherData(
      city: city,
      countryCode: 'ID',
      temperature: temperature,
      condition: 'Cerah',
      humidity: humidity,
      pressure: 1010,
      windSpeed: wind,
      airQuality: AirQuality(
        index: airIndex,
        category: airCategory,
        criticalParameter: 'PM2.5',
      ),
    );

void main() {
  testWidgets('CompareScreen starts empty with two city search fields',
      (WidgetTester tester) async {
    final repository = _CompareWeatherRepository({});
    await tester.pumpWidget(
      ProviderScope(
        overrides: [weatherRepositoryProvider.overrideWithValue(repository)],
        child: const MaterialApp(home: CompareScreen()),
      ),
    );

    expect(find.text('KOTA A'), findsOneWidget);
    expect(find.text('KOTA B'), findsOneWidget);
    expect(find.byType(TextField), findsNWidgets(2));
    expect(find.text('Ringkasan Perbandingan'), findsNothing);
    expect(find.text('Jakarta, ID'), findsNothing);
    expect(repository.searchedCities, isEmpty);
  });

  testWidgets('searching both cities shows cards and prose for every parameter',
      (WidgetTester tester) async {
    tester.view.physicalSize = const Size(900, 1800);
    tester.view.devicePixelRatio = 1;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });
    final repository = _CompareWeatherRepository({
      'jakarta': _weather(
        city: 'Jakarta',
        temperature: 31.4,
        humidity: 78,
        wind: 3.2,
        airIndex: 1,
        airCategory: 'Baik',
      ),
      'bandung': _weather(
        city: 'Bandung',
        temperature: 24.8,
        humidity: 84,
        wind: 2.1,
        airIndex: 1,
        airCategory: 'Baik',
      ),
    });

    await tester.pumpWidget(
      ProviderScope(
        overrides: [weatherRepositoryProvider.overrideWithValue(repository)],
        child: const MaterialApp(home: CompareScreen()),
      ),
    );

    await tester.enterText(find.byType(TextField).at(0), 'Jakarta');
    await tester.testTextInput.receiveAction(TextInputAction.search);
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField).at(1), 'Bandung');
    await tester.testTextInput.receiveAction(TextInputAction.search);
    await tester.pumpAndSettle();

    expect(repository.searchedCities, ['Jakarta', 'Bandung']);
    expect(find.text('Jakarta, ID'), findsOneWidget);
    expect(find.text('Bandung, ID'), findsOneWidget);
    expect(
        find.textContaining(
            'Suhu Jakarta lebih tinggi 6.6°C daripada Bandung.'),
        findsOneWidget);
    expect(
        find.textContaining(
            'Kelembapan Bandung lebih tinggi 6 poin persentase daripada Jakarta.'),
        findsOneWidget);
    expect(
        find.textContaining(
            'Angin di Jakarta lebih kencang 1.1 m/s daripada Bandung.'),
        findsOneWidget);
    expect(find.textContaining('Kualitas udara Jakarta dan Bandung baik.'),
        findsOneWidget);
    expect(find.textContaining('saran'), findsNothing);
    expect(find.text('ISPU'), findsNothing);
  });

  testWidgets('rejects comparing a city with itself',
      (WidgetTester tester) async {
    final repository = _CompareWeatherRepository({
      'jakarta': _weather(
        city: 'Jakarta',
        temperature: 30,
        humidity: 70,
        wind: 2,
        airIndex: 1,
        airCategory: 'Baik',
      ),
    });
    await tester.pumpWidget(
      ProviderScope(
        overrides: [weatherRepositoryProvider.overrideWithValue(repository)],
        child: const MaterialApp(home: CompareScreen()),
      ),
    );
    await tester.enterText(find.byType(TextField).at(0), 'Jakarta');
    await tester.testTextInput.receiveAction(TextInputAction.search);
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField).at(1), 'Jakarta');
    await tester.testTextInput.receiveAction(TextInputAction.search);
    await tester.pumpAndSettle();

    expect(find.text('Pilih kota yang berbeda dari Kota A'), findsOneWidget);
    expect(repository.searchedCities, ['Jakarta']);
  });

  testWidgets(
      'air quality summary describes better, equal, and unavailable data',
      (WidgetTester tester) async {
    tester.view.physicalSize = const Size(900, 1800);
    tester.view.devicePixelRatio = 1;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });
    final repository = _CompareWeatherRepository({
      'a': _weather(
          city: 'Kota A',
          temperature: 30,
          humidity: 70,
          wind: 2,
          airIndex: 1,
          airCategory: 'Baik'),
      'b': _weather(
          city: 'Kota B',
          temperature: 30,
          humidity: 70,
          wind: 2,
          airIndex: 3,
          airCategory: 'Sedang'),
      'c': _weather(
          city: 'Kota C',
          temperature: 30,
          humidity: 70,
          wind: 2,
          airIndex: 1,
          airCategory: 'Baik'),
      'd': _weather(
          city: 'Kota D',
          temperature: 30,
          humidity: 70,
          wind: 2,
          airIndex: null,
          airCategory: 'Tidak tersedia'),
    });
    await tester.pumpWidget(
      ProviderScope(
        overrides: [weatherRepositoryProvider.overrideWithValue(repository)],
        child: const MaterialApp(home: CompareScreen()),
      ),
    );

    Future<void> search(int index, String city) async {
      await tester.enterText(find.byType(TextField).at(index), city);
      await tester.testTextInput.receiveAction(TextInputAction.search);
      await tester.pumpAndSettle();
    }

    await search(0, 'a');
    await search(1, 'b');
    expect(
        find.textContaining(
            'Kualitas udara Kota A lebih bagus daripada Kota B.'),
        findsOneWidget);
    await search(1, 'c');
    expect(find.textContaining('Kualitas udara Kota A dan Kota C baik.'),
        findsOneWidget);
    await search(1, 'd');
    expect(find.textContaining('Data kualitas udara di Kota D belum tersedia'),
        findsOneWidget);
  });
}
