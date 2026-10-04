import 'dart:io';

import 'package:dio/dio.dart';
import 'package:crypto/crypto.dart';
import 'package:flutter/foundation.dart';

import 'ApiClient.dart';

class DiseaseService {
  DiseaseService({Dio? dio}) : _dio = dio ?? ApiClient().dio;
  final Dio _dio;

  Future<Map<String, dynamic>> analyze({
    required String imagePath,
    required String captureSource,
    String? cropId,
  }) async {
    final file = File(imagePath);
    final filename = Uri.file(imagePath).pathSegments.last;
    final bytes = await file.readAsBytes();
    if (kDebugMode) {
      debugPrint(
        'Disease upload: filename=$filename bytes=${bytes.length} '
        'sha256=${sha256.convert(bytes)}',
      );
    }
    final fields = <String, dynamic>{
      'capture_source': captureSource,
      // Hash and multipart body are derived from the exact same immutable bytes.
      'image': MultipartFile.fromBytes(bytes, filename: filename),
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
