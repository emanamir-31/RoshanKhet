import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart' show kDebugMode, kIsWeb;

import 'auth_emulator_runtime_stub.dart'
    if (dart.library.html) 'auth_emulator_runtime_web.dart' as runtime;

class AuthEnvironment {
  static const emulatorRequired = bool.fromEnvironment(
    'FIREBASE_AUTH_EMULATOR_REQUIRED',
  );
  static const emulatorHost = String.fromEnvironment(
    'FIREBASE_AUTH_EMULATOR_HOST',
  );
  static const emulatorPort = int.fromEnvironment(
    'FIREBASE_AUTH_EMULATOR_PORT',
    defaultValue: 9099,
  );
  static const emulatorProjectId = String.fromEnvironment(
    'FIREBASE_PROJECT_ID',
  );
  static const apiBaseUrl = String.fromEnvironment('API_BASE_URL');

  static bool _emulatorConnected = false;

  static void validateBuildConfiguration({
    required bool debugBuild,
    required bool requireEmulator,
    required String host,
    required int port,
    required String projectId,
    required String configuredApiBaseUrl,
  }) {
    final usingEmulator = host.isNotEmpty;
    if (!usingEmulator) {
      if (requireEmulator) {
        throw StateError('This test build requires Firebase Auth Emulator.');
      }
      return;
    }

    final supportedLoopbackHost =
        host == '127.0.0.1' || host == 'localhost' || host == '10.0.2.2';
    if (!debugBuild || !supportedLoopbackHost || port != 9099 ||
        projectId != 'demo-roshankhet') {
      throw StateError('Unsafe Firebase Auth Emulator configuration.');
    }

    if (requireEmulator) {
      final apiUri = Uri.tryParse(configuredApiBaseUrl);
      if (host != '127.0.0.1' ||
          apiUri == null ||
          apiUri.scheme != 'http' ||
          apiUri.host != '127.0.0.1' ||
          !apiUri.hasPort ||
          apiUri.port == 8000 ||
          !apiUri.path.endsWith('/api/')) {
        throw StateError('Emulator tests require an isolated loopback API URL.');
      }
    }
  }

  static void validateStartup() {
    validateBuildConfiguration(
      debugBuild: kDebugMode,
      requireEmulator: emulatorRequired,
      host: emulatorHost,
      port: emulatorPort,
      projectId: emulatorProjectId,
      configuredApiBaseUrl: apiBaseUrl,
    );
    if (emulatorRequired && kIsWeb) runtime.enableAuthNetworkGuard();
  }

  static FirebaseOptions optionsFor(FirebaseOptions configuredOptions) =>
      emulatorHost.isEmpty
          ? configuredOptions
          : configuredOptions.copyWith(projectId: emulatorProjectId);

  static void verifyFirebaseProject(FirebaseApp app) {
    if (emulatorHost.isNotEmpty &&
        app.options.projectId != emulatorProjectId) {
      throw StateError(
        'Firebase project mismatch: refusing authentication initialization.',
      );
    }
  }

  static void markEmulatorConnected(FirebaseApp app) {
    verifyFirebaseProject(app);
    if (emulatorHost.isEmpty) return;
    final expectedOrigin = 'http://$emulatorHost:$emulatorPort';
    final actualOrigin = runtime.configuredAuthEmulatorOrigin(app.name);
    if (kIsWeb && actualOrigin != expectedOrigin) {
      throw StateError(
        'Firebase Auth Emulator was not registered for this Web app.',
      );
    }
    _emulatorConnected = true;
  }

  static void ensureAuthOperationAllowed() {
    if (!emulatorRequired) return;
    if (!_emulatorConnected || Firebase.apps.isEmpty) {
      throw StateError('Firebase Auth test preflight has not completed.');
    }
    verifyFirebaseProject(Firebase.app());
    if (kIsWeb &&
        runtime.configuredAuthEmulatorOrigin(Firebase.app().name) !=
            'http://$emulatorHost:$emulatorPort') {
      throw StateError('Firebase Auth Emulator preflight did not pass.');
    }
    if (kIsWeb && runtime.authNetworkGuardViolated()) {
      throw StateError('A live Firebase Auth endpoint was blocked.');
    }
  }
}
