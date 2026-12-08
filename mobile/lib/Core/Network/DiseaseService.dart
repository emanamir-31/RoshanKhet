import 'package:image_picker/image_picker.dart';

import 'package:dio/dio.dart';
import 'package:crypto/crypto.dart';
import 'package:flutter/foundation.dart';

import 'ApiClient.dart';

class DiseaseImageException implements Exception {
  const DiseaseImageException(this.message);
  final String message;

  @override
  String toString() => message;
}

class DiseaseService {
  DiseaseService({Dio? dio, Future<void> Function()? ensureReady})
    : _dio = dio ?? ApiClient().dio,
      _ensureReady =
          ensureReady ?? (dio == null ? ApiClient().ensureServerReady : null);
  final Dio _dio;
  final Future<void> Function()? _ensureReady;

  Future<Map<String, dynamic>> analyze({
    required String imagePath,
    required String captureSource,
    String? cropId,
    Uint8List? imageBytes,
    String? imageName,
    void Function(String stage)? onStage,
  }) async {
    final file = XFile(imagePath);
    final filename = (imageName ?? file.name)
        .replaceAll('\\', '/')
        .split('/')
        .last;
    late final Uint8List bytes;
    try {
      bytes = imageBytes ?? await file.readAsBytes();
    } catch (_) {
      throw const DiseaseImageException(
        'The selected image could not be read. Please choose another photo.',
      );
    }
    if (bytes.isEmpty) {
      throw const DiseaseImageException(
        'The selected image is empty. Please choose another photo.',
      );
    }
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
    if (kDebugMode) {
      debugPrint(
        'Disease endpoint: ${_dio.options.baseUrl}disease-detection/analyze/',
      );
    }
    late final Response<dynamic> response;
    if (_ensureReady != null) {
      onStage?.call('connecting');
      try {
        await _ensureReady();
      } catch (_) {
        throw const DiseaseImageException(
          'The server is not ready yet. Your photo has not been uploaded. Please retry.',
        );
      }
    }
    onStage?.call('uploading');
    try {
      response = await _dio.post(
        'disease-detection/analyze/',
        data: form,
        onSendProgress: (sent, total) {
          if (total > 0 && sent >= total) onStage?.call('processing');
        },
        options: Options(
          sendTimeout: const Duration(seconds: 45),
          receiveTimeout: const Duration(seconds: 60),
        ),
      );
    } on DioException catch (error) {
      // Invalid images are a normal analysis result, not a transport failure.
      final errorData = error.response?.data;
      if ((error.response?.statusCode == 422 && errorData is Map) ||
          (error.response?.statusCode == 503 &&
              errorData is Map &&
              errorData['scan'] is Map)) {
        response = error.response!;
      } else {
        rethrow;
      }
    }
    if (kDebugMode) {
      debugPrint(
        'Disease response: status=${response.statusCode} body=${response.data}',
      );
    }
    if (response.data is! Map) {
      throw const FormatException(
        'Disease API returned a non-object response.',
      );
    }
    final result = Map<String, dynamic>.from(response.data as Map);
    final receivedHash = result['upload_sha256'];
    if (receivedHash != null &&
        receivedHash != sha256.convert(bytes).toString()) {
      throw const FormatException(
        'The server result does not match the uploaded photo.',
      );
    }
    if (result['scan'] is! Map || result['status'] is! String) {
      throw const FormatException(
        'Disease API response is missing status or scan.',
      );
    }
    final scan = Map<String, dynamic>.from(result['scan'] as Map);
    if (scan['public_id'] != null) onStage?.call('saved');
    final confidence = scan['confidence'];
    if (confidence != null &&
        confidence is! num &&
        double.tryParse(confidence.toString()) == null) {
      throw const FormatException('Disease API confidence is not numeric.');
    }
    return result;
  }

  Future<List<Map<String, dynamic>>> getHistory() async {
    final history = <Map<String, dynamic>>[];
    var page = 1;
    while (true) {
      final response = await _dio.get(
        'disease-detection/history/',
        queryParameters: {'page': page, 'page_size': 100},
      );
      final data = response.data;
      final rows = data is List
          ? data
          : data is Map
          ? data['results']
          : null;
      if (rows is! List) {
        throw const FormatException('Scan history is not a list.');
      }
      history.addAll(
        rows.map((item) => Map<String, dynamic>.from(item as Map)),
      );
      if (data is List || data['next'] == null) break;
      page++;
    }
    return history;
  }
}
