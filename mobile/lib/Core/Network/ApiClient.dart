import 'package:dio/dio.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';

String _defaultApiBaseUrl() {
  // Flutter web and desktop can reach the locally-running Django server via
  // localhost. Android emulators expose the host machine as 10.0.2.2.
  if (!kIsWeb && defaultTargetPlatform == TargetPlatform.android) {
    return 'http://10.0.2.2:8000/api/';
  }
  return 'http://localhost:8000/api/';
}

class ApiClient {
  static final ApiClient _instance = ApiClient._internal();
  factory ApiClient() => _instance;

  late final Dio dio;

  ApiClient._internal() {
    const configuredBaseUrl = String.fromEnvironment('API_BASE_URL');
    dio = Dio(
      BaseOptions(
        baseUrl: configuredBaseUrl.isEmpty
            ? _defaultApiBaseUrl()
            : configuredBaseUrl,
        connectTimeout: const Duration(seconds: 15),
        receiveTimeout: const Duration(seconds: 15),
      ),
    );

    dio.interceptors.add(
      InterceptorsWrapper(
        onRequest: (options, handler) async {
          options.headers.remove('Authorization');
          final user = FirebaseAuth.instance.currentUser;
          if (user != null) {
            try {
              final token = await user.getIdToken();
              if (FirebaseAuth.instance.currentUser?.uid != user.uid) {
                handler.reject(
                  DioException(
                    requestOptions: options,
                    type: DioExceptionType.cancel,
                  ),
                );
                return;
              }
              if (token != null) {
                options.headers['Authorization'] = 'Bearer $token';
              }
            } catch (error) {
              handler.reject(
                DioException(requestOptions: options, error: error),
              );
              return;
            }
          }
          handler.next(options);
        },
      ),
    );
  }

  void clearSession() {
    dio.options.headers.remove('Authorization');
  }

  Future<void> ensureServerReady() async {
    final health = Dio(
      BaseOptions(
        baseUrl: dio.options.baseUrl,
        connectTimeout: const Duration(seconds: 15),
        sendTimeout: const Duration(seconds: 5),
        receiveTimeout: const Duration(seconds: 90),
      ),
    );
    try {
      final response = await health.get('health/ready/');
      if (response.data is! Map || response.data['status'] != 'ready') {
        throw StateError('Backend is not ready.');
      }
    } finally {
      health.close(force: true);
    }
  }

  Future<bool> isServerAvailable() async {
    final healthClient = Dio(
      BaseOptions(
        baseUrl: dio.options.baseUrl,
        connectTimeout: const Duration(seconds: 5),
        sendTimeout: const Duration(seconds: 5),
        receiveTimeout: const Duration(seconds: 5),
      ),
    );
    try {
      final response = await healthClient.get(
        'health/',
        queryParameters: {'check': DateTime.now().millisecondsSinceEpoch},
      );
      final data = response.data;
      return response.statusCode == 200 &&
          data is Map &&
          data['status'] == 'ok';
    } on DioException {
      return false;
    }
  }
}
