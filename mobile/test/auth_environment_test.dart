import 'package:flutter_test/flutter_test.dart';
import 'package:roshan_khet/Core/Config/auth_environment.dart';

void main() {
  group('Firebase emulator test isolation', () {
    const validApi = 'http://127.0.0.1:8015/api/';

    test('accepts only the demo project and isolated loopback API in test mode', () {
      expect(
        () => AuthEnvironment.validateBuildConfiguration(
          debugBuild: true,
          requireEmulator: true,
          host: '127.0.0.1',
          port: 9099,
          projectId: 'demo-roshankhet',
          configuredApiBaseUrl: validApi,
        ),
        returnsNormally,
      );
    });

    test('rejects the live Firebase project before initialization', () {
      expect(
        () => AuthEnvironment.validateBuildConfiguration(
          debugBuild: true,
          requireEmulator: true,
          host: '127.0.0.1',
          port: 9099,
          projectId: 'roshan-khet',
          configuredApiBaseUrl: validApi,
        ),
        throwsStateError,
      );
      expect(
        () => AuthEnvironment.validateBuildConfiguration(
          debugBuild: true,
          requireEmulator: true,
          host: '127.0.0.1',
          port: 9099,
          projectId: 'demo-roshankhet',
          configuredApiBaseUrl: 'http://127.0.0.1/api/',
        ),
        throwsStateError,
      );
    });

    test('rejects a missing emulator host and a non-loopback host', () {
      for (final host in ['', 'firebase.example.com']) {
        expect(
          () => AuthEnvironment.validateBuildConfiguration(
            debugBuild: true,
            requireEmulator: true,
            host: host,
            port: 9099,
            projectId: 'demo-roshankhet',
            configuredApiBaseUrl: validApi,
          ),
          throwsStateError,
        );
      }
    });

    test('rejects production API and production builds in emulator mode', () {
      expect(
        () => AuthEnvironment.validateBuildConfiguration(
          debugBuild: true,
          requireEmulator: true,
          host: '127.0.0.1',
          port: 9099,
          projectId: 'demo-roshankhet',
          configuredApiBaseUrl: 'https://api.roshankhet.example/api/',
        ),
        throwsStateError,
      );
      expect(
        () => AuthEnvironment.validateBuildConfiguration(
          debugBuild: false,
          requireEmulator: true,
          host: '127.0.0.1',
          port: 9099,
          projectId: 'demo-roshankhet',
          configuredApiBaseUrl: validApi,
        ),
        throwsStateError,
      );
    });
  });
}
