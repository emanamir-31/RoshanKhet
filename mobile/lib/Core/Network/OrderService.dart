import 'ApiClient.dart';

class OrderService {
  final _dio = ApiClient().dio;

  Future<List<dynamic>> getOrders() async {
    final response = await _dio.get('orders/');
    return response.data['results'] ?? [];
  }

  Future<Map<String, dynamic>> getOrderDetail(String publicId) async {
    final response = await _dio.get('orders/$publicId/');
    return response.data;
  }

  Future<Map<String, dynamic>> createOrder({
    required String listingId,
    required String quantity,
    required String deliveryAddress,
    required String contactPhone,
  }) async {
    final response = await _dio.post('orders/', data: {
      'listing': listingId,
      'quantity': quantity,
      'delivery_address': deliveryAddress,
      'contact_phone': contactPhone,
    });
    return Map<String, dynamic>.from(response.data as Map);
  }

  Future<void> cancelOrder(String publicId) async {
    await _dio.post('orders/$publicId/cancel/');
  }
}
