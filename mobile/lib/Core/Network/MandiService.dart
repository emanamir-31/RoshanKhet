import 'ApiClient.dart';

class MandiService {
  final _dio = ApiClient().dio;

  Future<List<dynamic>> getCurrentPrices({String? date}) async {
    final response = await _dio.get('market-prices/latest/', queryParameters: {
      'page_size': 100,
      if (date != null) 'date': date,
    });
    return response.data['results'] ?? [];
  }

  Future<Map<String, dynamic>> getMarketHistory(String marketId) async {
    final response = await _dio.get('market-prices/market-history/', queryParameters: {'market_id': marketId});
    return Map<String, dynamic>.from(response.data as Map);
  }
}
