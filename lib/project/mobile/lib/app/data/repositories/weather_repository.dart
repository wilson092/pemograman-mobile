import 'package:pemob/project/mobile/lib/app/data/models/forecast_item.dart';
import 'package:pemob/project/mobile/lib/app/data/models/weather_data.dart';

abstract class WeatherRepository {
  Future<WeatherData?> getWeatherByCity(String cityName);
  Future<WeatherData?> getWeatherNear(double latitude, double longitude);
  Future<List<HourlyForecast>> getHourlyForecast();
  Future<List<DailyForecast>> getDailyForecast();
  Future<List<WeatherData>> getFavoriteCities();
  Future<List<WeatherData>> getAllCities();
}
