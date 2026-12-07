import 'package:flutter/material.dart';
import 'package:pemob/project/mobile/lib/app/core/constants/app_dimensions.dart';
import 'package:pemob/project/mobile/lib/app/core/theme/app_colors.dart';
import 'package:pemob/project/mobile/lib/app/core/theme/app_text_styles.dart';
import 'package:pemob/project/mobile/lib/app/data/models/weather_data.dart';

class CompareSummaryCard extends StatelessWidget {
  final WeatherData cityA;
  final WeatherData cityB;

  const CompareSummaryCard({
    super.key,
    required this.cityA,
    required this.cityB,
  });

  String _temperatureText() {
    final difference = (cityA.temperature - cityB.temperature).abs();
    if (difference < 0.1) {
      return 'Suhu ${cityA.city} dan ${cityB.city} hampir sama (${cityA.temperature.toStringAsFixed(1)}°C).';
    }
    final warmer = cityA.temperature > cityB.temperature ? cityA : cityB;
    final cooler = identical(warmer, cityA) ? cityB : cityA;
    return 'Suhu ${warmer.city} lebih tinggi ${difference.toStringAsFixed(1)}°C daripada ${cooler.city}.';
  }

  String _humidityText() {
    final difference = (cityA.humidity - cityB.humidity).abs();
    if (difference == 0) {
      return 'Kelembapan ${cityA.city} dan ${cityB.city} sama, yaitu ${cityA.humidity}%.';
    }
    final moreHumid = cityA.humidity > cityB.humidity ? cityA : cityB;
    final lessHumid = identical(moreHumid, cityA) ? cityB : cityA;
    return 'Kelembapan ${moreHumid.city} lebih tinggi $difference poin persentase daripada ${lessHumid.city}.';
  }

  String _windText() {
    final difference = (cityA.windSpeed - cityB.windSpeed).abs();
    if (difference < 0.1) {
      return 'Kecepatan angin di ${cityA.city} dan ${cityB.city} hampir sama (${cityA.windSpeed.toStringAsFixed(1)} m/s).';
    }
    final windier = cityA.windSpeed > cityB.windSpeed ? cityA : cityB;
    final calmer = identical(windier, cityA) ? cityB : cityA;
    return 'Angin di ${windier.city} lebih kencang ${difference.toStringAsFixed(1)} m/s daripada ${calmer.city}.';
  }

  String _airQualityText() {
    final airA = cityA.airQuality;
    final airB = cityB.airQuality;
    final indexA = airA.index;
    final indexB = airB.index;
    final nameA = cityA.city;
    final nameB = cityB.city;

    if (indexA == null || indexB == null) {
      if (indexA == null && indexB == null) {
        return 'Data kualitas udara di $nameA dan $nameB belum tersedia, jadi belum dapat dibandingkan.';
      }
      final missingCity = indexA == null ? nameA : nameB;
      return 'Data kualitas udara di $missingCity belum tersedia, jadi belum dapat dibandingkan.';
    }

    final categoryA = airA.category.toLowerCase();
    final categoryB = airB.category.toLowerCase();
    final goodA = categoryA == 'baik' || indexA == 1;
    final goodB = categoryB == 'baik' || indexB == 1;
    if (goodA && goodB) {
      return 'Kualitas udara $nameA dan $nameB baik.';
    }
    if (goodA != goodB) {
      final better = goodA ? nameA : nameB;
      final worse = goodA ? nameB : nameA;
      return 'Kualitas udara $better lebih bagus daripada $worse.';
    }

    if (indexA == indexB) {
      return 'Kualitas udara $nameA dan $nameB sama-sama ${airA.category.toLowerCase()}.';
    }

    // The OpenWeather air-pollution scale runs from 1 (best) through 5 (worst).
    final better = indexA < indexB ? nameA : nameB;
    final worse = indexA < indexB ? nameB : nameA;
    return 'Kualitas udara $better lebih bagus daripada $worse.';
  }

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(AppDimensions.cardPadding),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Icon(Icons.analytics_outlined,
                    size: 18, color: AppColors.textPrimary),
                const SizedBox(width: 8),
                Text(
                  'Ringkasan Perbandingan',
                  style: AppTextStyles.titleCard.copyWith(fontSize: 15),
                ),
              ],
            ),
            const SizedBox(height: 14),
            _buildBulletPoint(Icons.thermostat_outlined, _temperatureText()),
            const SizedBox(height: 10),
            _buildBulletPoint(Icons.water_drop_outlined, _humidityText()),
            const SizedBox(height: 10),
            _buildBulletPoint(Icons.air_outlined, _windText()),
            const SizedBox(height: 10),
            _buildBulletPoint(Icons.eco_outlined, _airQualityText()),
          ],
        ),
      ),
    );
  }

  Widget _buildBulletPoint(IconData icon, String text) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, size: 16, color: AppColors.textSecondary),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            text,
            style: AppTextStyles.body.copyWith(fontSize: 13, height: 1.4),
          ),
        ),
      ],
    );
  }
}
