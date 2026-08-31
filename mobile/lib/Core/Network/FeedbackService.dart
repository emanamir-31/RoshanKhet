import 'ApiClient.dart';

class FeedbackService {
  final _dio = ApiClient().dio;

  Future<void> submitFeedback({
    required String category,   // 'COMPLAINT', 'SUGGESTION', 'OTHER'
    required String subject,
    required String message,
  }) async {
    await _dio.post('feedback/', data: {
      'category': category,
      'subject': subject,
      'message': message,
    });
  }
}