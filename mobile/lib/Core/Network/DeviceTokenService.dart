import 'dart:async';

import 'package:dio/dio.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';

import 'ApiClient.dart';

class DeviceTokenApi {
  DeviceTokenApi({Dio? dio}) : _dio = dio ?? ApiClient().dio;

  final Dio _dio;

  Future<String> register(String token, String platform) async {
    final response = await _dio.post(
      'notifications/devices/',
      data: {'token': token, 'platform': platform},
    );
    return (response.data as Map)['public_id'].toString();
  }

  Future<void> deactivate(String publicId) async {
    await _dio.delete('notifications/devices/$publicId/');
  }
}

class PushTokenService {
  PushTokenService._();
  static final PushTokenService _instance = PushTokenService._();
  factory PushTokenService() => _instance;

  final FirebaseMessaging _messaging = FirebaseMessaging.instance;
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final DeviceTokenApi _api = DeviceTokenApi();
  StreamSubscription<String>? _refreshSubscription;
  StreamSubscription<User?>? _authSubscription;
  String? _registeredToken;
  String? _registeredDeviceId;
  bool _started = false;
  bool _loggingOut = false;
  Future<void> _pendingSync = Future.value();

  String get _platform {
    if (kIsWeb) return 'WEB';
    return defaultTargetPlatform == TargetPlatform.iOS ? 'IOS' : 'ANDROID';
  }

  Future<void> start() async {
    if (_started) return;
    _started = true;
    try {
      await _messaging.requestPermission();
    } catch (_) {
      // Registration remains best-effort when notification permission is denied.
    }
    _refreshSubscription = _messaging.onTokenRefresh.listen(
      (token) => syncToken(token: token),
    );
    _authSubscription = _auth.authStateChanges().listen((user) {
      if (user == null) {
        _registeredToken = null;
        _registeredDeviceId = null;
      } else {
        _loggingOut = false;
        syncToken();
      }
    });
    if (_auth.currentUser != null) unawaited(syncToken());
  }

  Future<void> syncToken({String? token}) {
    _pendingSync = _pendingSync.then((_) => _syncToken(token: token));
    return _pendingSync;
  }

  Future<void> _syncToken({String? token, bool duringLogout = false}) async {
    if (_auth.currentUser == null || (_loggingOut && !duringLogout)) return;
    final uid = _auth.currentUser?.uid;
    try {
      final currentToken = token ?? await _messaging.getToken();
      if (currentToken == null || currentToken.isEmpty) return;
      if (_auth.currentUser?.uid != uid || (_loggingOut && !duringLogout)) return;
      final previousToken = _registeredToken;
      final previousDeviceId = _registeredDeviceId;
      final deviceId = await _api.register(currentToken, _platform);
      if (_auth.currentUser?.uid != uid) return;
      _registeredToken = currentToken;
      _registeredDeviceId = deviceId;
      if (previousToken != null &&
          previousToken != currentToken &&
          previousDeviceId != null &&
          previousDeviceId != deviceId) {
        try {
          await _api.deactivate(previousDeviceId);
        } catch (_) {
          // The new token is already registered; stale-token cleanup is best-effort.
        }
      }
    } catch (_) {
      // Push registration must not block authentication or app startup.
    }
  }

  Future<void> deactivateCurrentToken() async {
    if (_auth.currentUser == null) return;
    _loggingOut = true;
    final uid = _auth.currentUser?.uid;
    try {
      await _pendingSync;
      if (_auth.currentUser?.uid != uid) return;
      final deviceId = _registeredDeviceId;
      if (deviceId != null) await _api.deactivate(deviceId);
    } catch (_) {
      // Normal Firebase logout must still complete if the backend is unavailable.
    } finally {
      if (_auth.currentUser?.uid == uid || _auth.currentUser == null) {
        _registeredToken = null;
        _registeredDeviceId = null;
      }
    }
  }

  @visibleForTesting
  Future<void> dispose() async {
    await _refreshSubscription?.cancel();
    await _authSubscription?.cancel();
    _started = false;
  }
}
