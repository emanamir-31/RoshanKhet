import 'ApiClient.dart';

class CommunityService {
  final _dio = ApiClient().dio;

  Future<List<dynamic>> getPosts() async {
    final response = await _dio.get('community/posts/');
    return response.data['results'] ?? [];
  }

  Future<void> createPost({
    required String title,
    required String content,
    String? cropType,
    String? topic,
  }) async {
    await _dio.post('community/posts/', data: {
      'title': title,
      'content': content,
      if (cropType != null) 'crop_type': cropType,
      if (topic != null) 'topic': topic,
    });
  }

  Future<List<dynamic>> getComments(String postId) async {
    final response = await _dio.get('community/posts/$postId/comments/');
    return response.data['results'] ?? response.data;
  }

  Future<void> addComment(String postId, String content) async {
    await _dio.post('community/posts/$postId/comments/', data: {'content': content});
  }

  Future<void> unlikePost(String postId) async {
    await _dio.delete('community/posts/$postId/like/');
  }

  Future<void> likePost(String postId) async {
    await _dio.post('community/posts/$postId/like/');
  }
}