import 'package:dio/dio.dart';

import 'ApiClient.dart';

class DiseaseService {
  DiseaseService({Dio? dio}) : _dio = dio ?? ApiClient().dio;
  final Dio _dio;

  Future<Map<String, dynamic>> analyze({
    required String imagePath,
    required String captureSource,
    String? cropId,
  }) async {
    final fields = <String, dynamic>{
      'capture_source': captureSource,
      'image': await MultipartFile.fromFile(imagePath),
    };
    if (cropId != null) fields['crop'] = cropId;
    final form = FormData.fromMap(fields);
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
