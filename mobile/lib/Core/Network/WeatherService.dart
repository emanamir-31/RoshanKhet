import 'package:dio/dio.dart';
import 'ApiClient.dart';
import 'LocationService.dart';

class WeatherService {
  WeatherService({Dio? dio}) : _dio = dio ?? ApiClient().dio;
  final Dio _dio;
  Future<Map<String, dynamic>> _get(
    String endpoint,
    WeatherLocation location, {
    int? days,
  }) async {
    final response = await _dio.get(
      'weather/$endpoint/',
      queryParameters: {
        'lat': location.latitude,
        'lon': location.longitude,
        'days': ?days,
      },
    );
    return Map<String, dynamic>.from(response.data as Map);
  }

  Future<Map<String, dynamic>> getCurrentWeather(WeatherLocation location) =>
      _get('current', location);
  Future<Map<String, dynamic>> getForecast(
    WeatherLocation location, {
    int days = 7,
  }) => _get('forecast', location, days: days);
  Future<Map<String, dynamic>> getAlerts(
    WeatherLocation location, {
    int days = 7,
  }) => _get('alerts', location, days: days);
}
