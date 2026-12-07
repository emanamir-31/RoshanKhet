import 'ApiClient.dart';
import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';

class ProfilePhotoException implements Exception {
  const ProfilePhotoException(this.message);
  final String message;
  @override
  String toString() => message;
}

class ProfileService {
  ProfileService({Dio? dio}) : _dio = dio ?? ApiClient().dio;
  final Dio _dio;
  static final changes = ValueNotifier<int>(0);

  static void validatePhoto(Uint8List bytes, String filename) {
    if (bytes.isEmpty) {
      throw const ProfilePhotoException('Choose a non-empty image.');
    }
    if (bytes.length > 5 * 1024 * 1024) {
      throw const ProfilePhotoException(
        'Profile photo must be 5 MB or smaller.',
      );
    }
    final extension = filename.split('.').last.toLowerCase();
    if (!const ['jpg', 'jpeg', 'png', 'webp'].contains(extension)) {
      throw const ProfilePhotoException('Choose a JPEG, PNG, or WebP image.');
    }
  }

  Future<Map<String, dynamic>> onboard({
    required String fullName,
    required String role,
    required String phone,
    required String city,
    required String district,
    required String province,
    String country = 'Pakistan',
    String? farmName,
    String? farmSize,
  }) async {
    final response = await _dio.post(
      'accounts/onboard/',
      data: {
        'full_name': fullName,
        'role': role.toUpperCase(),
        'phone': phone,
        'city': city,
        'district': district,
        'province': province,
        'country': country,
        if (farmName != null && farmName.trim().isNotEmpty)
          'farm_name': farmName.trim(),
        if (farmSize != null && farmSize.trim().isNotEmpty)
          'farm_size': farmSize.trim(),
      },
    );
    return Map<String, dynamic>.from(response.data as Map);
  }

  Future<Map<String, dynamic>> getMe() async {
    final response = await _dio.get('accounts/me/');
    return response.data;
  }

  Future<Map<String, dynamic>> updateProfile(
    Map<String, dynamic> fields, {
    Uint8List? photoBytes,
    String? photoName,
  }) async {
    dynamic data = fields;
    if (photoBytes != null) {
      final filename = (photoName ?? 'profile.jpg')
          .replaceAll('\\', '/')
          .split('/')
          .last;
      validatePhoto(photoBytes, filename);
      data = FormData.fromMap({
        ...fields,
        'profile_image': MultipartFile.fromBytes(
          photoBytes,
          filename: filename,
        ),
      });
    }
    final response = await _dio.patch('accounts/me/', data: data);
    final profile = Map<String, dynamic>.from(response.data as Map);
    changes.value++;
    return profile;
  }
}
