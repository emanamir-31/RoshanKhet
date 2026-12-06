import 'ApiClient.dart';
import 'package:dio/dio.dart';

class PaymentService {
  PaymentService({Dio? dio}) : _dio = dio ?? ApiClient().dio;
  final Dio _dio;

  Future<List<Map<String, dynamic>>> getMethods() async {
    final response = await _dio.get('payments/methods/');
    final data = response.data;
    if (data is! Map || data['methods'] is! List) {
      throw const FormatException('Payment methods are unavailable.');
    }
    return (data['methods'] as List)
        .map((item) => Map<String, dynamic>.from(item as Map))
        .toList();
  }

  Future<Map<String, dynamic>> initiatePayment(
    String orderId, {
    required String paymentMethod,
  }) async {
    if (paymentMethod != 'easypaisa' && paymentMethod != 'payfast') {
      throw ArgumentError.value(paymentMethod, 'paymentMethod');
    }
    final response = await _dio.post(
      'payments/initiate/',
      data: {'order': orderId, 'payment_method': paymentMethod},
    );
    return Map<String, dynamic>.from(response.data as Map);
  }
}
