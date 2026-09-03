import 'ApiClient.dart';

class ActivityService {
  final _dio = ApiClient().dio;

  Future<Map<String, dynamic>> getActivity() async {
    final response = await _dio.get('profiles/me/activity/');
    return response.data;
  }
}