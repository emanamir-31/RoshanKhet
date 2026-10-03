import 'ApiClient.dart';

class MandiService {
  final _dio = ApiClient().dio;

  Future<List<dynamic>> getCurrentPrices({String? date}) async {
    final response = await _dio.get(
      'market-prices/latest/',
      queryParameters: {'page_size': 100, if (date != null) 'date': date},
    );
    return response.data['results'] ?? [];
  }

  Future<Map<String, dynamic>> getMarketHistory(String marketId) async {
    final response = await _dio.get(
      'market-prices/market-history/',
      queryParameters: {'market_id': marketId},
    );
    return Map<String, dynamic>.from(response.data as Map);
  }

  Future<List<Map<String, dynamic>>> getCommodities() async {
    final response = await _dio.get('market-prices/commodities/');
    final data = response.data;
    final rows = data is Map ? (data['results'] ?? <dynamic>[]) : data;
    return (rows as List)
        .map((item) => Map<String, dynamic>.from(item as Map))
        .toList();
  }

  Future<List<Map<String, dynamic>>> getMarkets() async {
    final response = await _dio.get('market-prices/markets/');
    final data = response.data;
    final rows = data is Map ? (data['results'] ?? <dynamic>[]) : data;
    return (rows as List)
        .map((item) => Map<String, dynamic>.from(item as Map))
        .toList();
  }

  Future<Map<String, dynamic>> createPriceWatch({
    required String commodity,
    required String city,
    required String district,
    required String percentageThreshold,
  }) async {
    final response = await _dio.post(
      'market-prices/watches/',
      data: {
        'commodity': commodity,
        'city': city.trim(),
        'district': district.trim(),
        'percentage_threshold': percentageThreshold,
        'enabled': true,
      },
    );
    return Map<String, dynamic>.from(response.data as Map);
  }
}
