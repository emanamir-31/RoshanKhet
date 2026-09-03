import 'ApiClient.dart';

class ProfileService {
  final _dio = ApiClient().dio;

  Future<void> onboard({
    required String fullName,
    required String role,
    required String phone,
    required String city,
    required String district,
    required String province,
    String country = 'Pakistan',
  }) async {
    await _dio.post('accounts/onboard/', data: {
      'full_name': fullName,
      'role': role.toUpperCase(),
      'phone': phone,
      'city': city,
      'district': district,
      'province': province,
      'country': country,
    });
  }

  Future<Map<String, dynamic>> getMe() async {
    final response = await _dio.get('accounts/me/');
    return response.data;
  }

  Future<void> updateProfile(Map<String, dynamic> fields) async {
    await _dio.patch('accounts/me/', data: fields);
  }
}