import 'package:dio/dio.dart';
import 'ApiClient.dart';

class WeatherService {
  final _dio = ApiClient().dio;

  Future<Map<String, dynamic>> getCurrentWeather() async {
    try {
      final response = await _dio.get('weather/current/');
      return response.data;
    } on DioException catch (e) {
      print('WEATHER 400 BODY: ${e.response?.data}');
      rethrow;
    }
  }
}