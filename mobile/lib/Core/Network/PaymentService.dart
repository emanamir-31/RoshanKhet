import 'ApiClient.dart';

class PaymentService {
  final _dio = ApiClient().dio;

  Future<Map<String, dynamic>> initiatePayment(String orderId) async {
    final response = await _dio.post(
      'payments/initiate/',
      data: {'order': orderId},
    );
    return Map<String, dynamic>.from(response.data as Map);
  }
}
