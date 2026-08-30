import 'ApiClient.dart';

class MandiService {
  final _dio = ApiClient().dio;

  Future<List<dynamic>> getCurrentPrices() async {
    final response = await _dio.get('market-prices/current/');
    return response.data['results'] ?? [];
  }
}