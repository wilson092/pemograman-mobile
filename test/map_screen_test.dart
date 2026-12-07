import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pemob/project/mobile/lib/app/data/models/air_quality.dart';
import 'package:pemob/project/mobile/lib/app/data/models/forecast_item.dart';
import 'package:pemob/project/mobile/lib/app/data/models/weather_data.dart';
import 'package:pemob/project/mobile/lib/app/data/providers.dart';
import 'package:pemob/project/mobile/lib/app/data/repositories/weather_repository.dart';
import 'package:pemob/project/mobile/lib/app/features/map/map_screen.dart';

class _TestWeatherRepository implements WeatherRepository {
  @override
  Future<WeatherData?> getWeatherByCity(String cityName) async => WeatherData(
        city: cityName,
        countryCode: 'ID',
        temperature: cityName == 'Jakarta' ? 30.0 : 34.1,
        condition: 'Cerah',
        humidity: 70,
        pressure: 1010,
        windSpeed: 2.5,
        airQuality: const AirQuality(
          index: 2,
          category: 'Cukup',
          criticalParameter: 'PM2.5',
        ),
        lat: -6.2,
        lon: 106.8,
      );

  @override
  Future<WeatherData?> getWeatherNear(double latitude, double longitude) =>
      getWeatherByCity('Balaraja');

  @override
  Future<List<HourlyForecast>> getHourlyForecast() async => const [];

  @override
  Future<List<DailyForecast>> getDailyForecast() async => const [];

  @override
  Future<List<WeatherData>> getFavoriteCities() async => const [];

  @override
  Future<List<WeatherData>> getAllCities() async => const [];
}

Widget _testMapScreen() => ProviderScope(
      overrides: [
        weatherRepositoryProvider.overrideWithValue(_TestWeatherRepository()),
      ],
      child: const MaterialApp(home: MapScreen()),
    );

void main() {
  testWidgets(
      'MapScreen renders map, search bar, controls, and default weather card',
      (WidgetTester tester) async {
    tester.view.physicalSize = const Size(800, 1600);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });

    await tester.pumpWidget(
      _testMapScreen(),
    );
    await tester.pumpAndSettle();

    // Verify search bar
    expect(find.text('Cari lokasi di peta...'), findsOneWidget);

    // Verify controls
    expect(find.byIcon(Icons.add), findsOneWidget);
    expect(find.byIcon(Icons.remove), findsOneWidget);
    expect(find.byIcon(Icons.my_location), findsOneWidget);

    // Verify floating bottom weather card default is Jakarta
    expect(find.text('Jakarta, ID'), findsOneWidget);
    expect(find.text('30.0°C'), findsOneWidget);
    expect(find.text('Cerah'), findsOneWidget);
    expect(find.text('Kelembapan'), findsOneWidget);
    expect(find.text('70%'), findsOneWidget);
    expect(find.text('Angin'), findsOneWidget);
    expect(find.text('2.5 m/s'), findsOneWidget);
    expect(find.text('AQI'), findsOneWidget);
    expect(find.text('2'), findsOneWidget);
    expect(find.text('Depok'), findsNothing);
    expect(find.text('Medan'), findsNothing);
    expect(find.text('Bekasi'), findsNothing);

    // Verify closing the card
    final closeBtn = find.byIcon(Icons.close);
    await tester.tap(closeBtn);
    await tester.pumpAndSettle();

    // After closing, bottom card details should not be shown
    expect(find.text('Kelembapan'), findsNothing);
  });

  testWidgets('MapScreen search location updates card',
      (WidgetTester tester) async {
    tester.view.physicalSize = const Size(800, 1600);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });

    await tester.pumpWidget(
      _testMapScreen(),
    );
    await tester.pumpAndSettle();

    // Search for Surabaya
    final searchInput = find.byType(TextField);
    await tester.enterText(searchInput, 'Surabaya');
    await tester.testTextInput.receiveAction(TextInputAction.search);
    await tester.pumpAndSettle();

    expect(find.text('Surabaya, ID'), findsOneWidget);
    expect(find.text('34.1°C'), findsOneWidget);
  });
}
