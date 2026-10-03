import 'package:dio/dio.dart';

import 'ApiClient.dart';

class DiseaseService {
  DiseaseService({Dio? dio}) : _dio = dio ?? ApiClient().dio;
  final Dio _dio;

  Future<List<Map<String, dynamic>>> getCrops() async {
    final response = await _dio.get('crops/');
    final rows = response.data is List
        ? response.data
        : response.data['results'];
    return (rows as List)
        .map((item) => Map<String, dynamic>.from(item as Map))
        .toList();
  }

  Future<Map<String, dynamic>> analyze({
    required String imagePath,
    required String cropId,
    required String captureSource,
  }) async {
    final form = FormData.fromMap({
      'crop': cropId,
      'capture_source': captureSource,
      'image': await MultipartFile.fromFile(imagePath),
    });
    final response = await _dio.post('disease-detection/analyze/', data: form);
    return Map<String, dynamic>.from(response.data as Map);
  }

  Future<List<Map<String, dynamic>>> getHistory() async {
    final response = await _dio.get('disease-detection/history/');
    final rows = response.data is List
        ? response.data
        : response.data['results'];
    return (rows as List)
        .map((item) => Map<String, dynamic>.from(item as Map))
        .toList();
  }
}
