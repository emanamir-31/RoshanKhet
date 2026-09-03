import 'ApiClient.dart';

class FarmService {
  final _dio = ApiClient().dio;

  Future<List<dynamic>> getFarms() async {
    final response = await _dio.get('farms/');
    return response.data['results'] ?? [];
  }

  Future<void> createFarm({
    required String name,
    required String area,
    required String areaUnit,
    required String city,
    required String district,
    required String province,
    String? latitude,
    String? longitude,
  }) async {
    await _dio.post('farms/', data: {
      'name': name,
      'area': area,
      'area_unit': areaUnit,
      'city': city,
      'district': district,
      'province': province,
      if (latitude != null) 'latitude': latitude,
      if (longitude != null) 'longitude': longitude,
    });
  }
}