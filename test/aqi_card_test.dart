import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pemob/project/mobile/lib/app/data/models/air_quality.dart';
import 'package:pemob/project/mobile/lib/app/widgets/aqi_card.dart';

void main() {
  testWidgets('shows AQI 1-5 scale without old ISPU labels', (tester) async {
    await tester.pumpWidget(const MaterialApp(
      home: Scaffold(
        body: AqiCard(
          aqi: AirQuality(
            index: 3,
            category: 'Sedang',
            criticalParameter: 'PM2.5',
          ),
        ),
      ),
    ));

    expect(find.text('Kualitas Udara'), findsOneWidget);
    expect(find.text('3'), findsNWidgets(2));
    expect(find.text('Sedang'), findsOneWidget);
    expect(find.text('Parameter kritis'), findsOneWidget);
    for (var index = 1; index <= 5; index++) {
      expect(find.text('$index'), findsWidgets);
    }
    expect(find.text('300+'), findsNothing);
  });

  testWidgets('AQI 5 fills the bar completely', (tester) async {
    await tester.pumpWidget(const MaterialApp(
      home: Scaffold(
        body: AqiCard(
          aqi: AirQuality(
            index: 5,
            category: 'Sangat Buruk',
            criticalParameter: 'CO',
          ),
        ),
      ),
    ));

    final progress = tester.widget<FractionallySizedBox>(
      find.byType(FractionallySizedBox),
    );
    expect(progress.widthFactor, 1.0);
    expect(find.text('Kualitas Udara'), findsOneWidget);
    expect(find.text('Kualitas Udara (ISPU)'), findsNothing);
    expect(find.text('5'), findsWidgets);
    expect(find.text('Sangat Buruk'), findsOneWidget);
  });
}
