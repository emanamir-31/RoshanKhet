import 'ApiClient.dart';

class NotificationService {
  final _dio = ApiClient().dio;

  Future<List<dynamic>> getNotifications() async {
    final response = await _dio.get('notifications/');
    return response.data['results'] ?? [];
  }

  Future<void> markAsRead(String publicId) async {
    await _dio.patch('notifications/$publicId/', data: {'is_read': true});
  }

  Future<void> markAllAsRead() async {
    await _dio.post('notifications/mark-all-read/');
  }
  Future<Map<String, dynamic>> getPreferences() async {
    final response = await _dio.get('notifications/preferences/');
    return response.data;
  }

  Future<void> updatePreferences(Map<String, bool> preferences) async {
    await _dio.patch('notifications/preferences/', data: preferences);
  }
}