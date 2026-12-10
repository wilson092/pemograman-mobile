import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pemob/project/mobile/lib/app/data/providers.dart';
import 'package:pemob/project/mobile/lib/app/data/repositories/mock_weather_repository.dart';
import 'package:pemob/project/mobile/lib/app/features/home/home_screen.dart';

void main() {
  testWidgets('HomeScreen renders live weather and empty favorites by default',
      (WidgetTester tester) async {
    tester.view.physicalSize = const Size(800, 1600);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });

    final container = ProviderContainer(
      overrides: [
        weatherRepositoryProvider.overrideWithValue(MockWeatherRepository()),
      ],
    );
    addTearDown(container.dispose);

    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: const MaterialApp(
          home: HomeScreen(),
        ),
      ),
    );
    await tester.pumpAndSettle();

    // Verify Live Conditions card
    expect(find.text('LIVE CONDITIONS'), findsOneWidget);
    expect(find.text('Jakarta, ID'), findsOneWidget);
    expect(find.text('31.4°C'), findsOneWidget);
    expect(find.text('Berawan'), findsWidgets);

    // Verify Analisis Risiko Cuaca
    expect(find.text('Analisis Risiko Cuaca'), findsOneWidget);
    expect(find.text('SEDANG'), findsWidgets);

    // Verify Kualitas Udara
    expect(find.text('Kualitas Udara'), findsOneWidget);
    expect(find.text('3'), findsWidgets);
    expect(find.text('Sedang'), findsWidgets);

    // Verify Prakiraan
    expect(find.text('Prakiraan Per 3 Jam'), findsOneWidget);
    expect(find.text('Prakiraan 5 Hari'), findsOneWidget);

    // Verify Kota Favorit starts empty
    expect(find.text('Kota Favorit'), findsOneWidget);
    expect(find.text('Bandung, ID'), findsNothing);

    // Adding cities updates the grid
    container.read(favoriteCitiesProvider.notifier).setCities([
      MockWeatherRepository.seedCities.firstWhere((c) => c.city == 'Bandung'),
      MockWeatherRepository.seedCities.firstWhere((c) => c.city == 'Surabaya'),
    ]);
    await tester.pumpAndSettle();

    expect(find.text('Bandung, ID'), findsOneWidget);
    expect(find.text('Surabaya, ID'), findsOneWidget);
  });

  testWidgets(
      'HomeScreen search updates live condition and handles unknown city',
      (WidgetTester tester) async {
    tester.view.physicalSize = const Size(800, 1600);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          weatherRepositoryProvider.overrideWithValue(MockWeatherRepository()),
        ],
        child: const MaterialApp(
          home: HomeScreen(),
        ),
      ),
    );
    await tester.pumpAndSettle();

    // Search for Bandung
    final searchInput = find.byType(TextField);
    await tester.enterText(searchInput, 'Bandung');
    await tester.testTextInput.receiveAction(TextInputAction.search);
    await tester.pumpAndSettle();

    // Now Live Conditions should show Bandung, ID with 24.8°C
    expect(find.text('Bandung, ID'), findsWidgets);
    expect(find.text('24.8°C'), findsWidgets);

    // Search for unknown city
    await tester.enterText(searchInput, 'Atlantis');
    await tester.testTextInput.receiveAction(TextInputAction.search);
    await tester.pumpAndSettle();

    expect(find.text('Kota tidak ditemukan'), findsOneWidget);
  });
}
