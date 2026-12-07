import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'firebase_options.dart';
import 'app.dart';
import 'Core/Config/auth_environment.dart';
import 'Core/Network/DeviceTokenService.dart';
import 'Core/Notifications/push_notification_service.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  try {
    AuthEnvironment.validateStartup();
    final configuredOptions = DefaultFirebaseOptions.currentPlatform;
    final useAuthEmulator = AuthEnvironment.emulatorHost.isNotEmpty;
    await Firebase.initializeApp(
      options: AuthEnvironment.optionsFor(configuredOptions),
    );
    final firebaseApp = Firebase.app();
    AuthEnvironment.verifyFirebaseProject(firebaseApp);
    if (useAuthEmulator) {
      await FirebaseAuth.instance.useAuthEmulator(
        AuthEnvironment.emulatorHost,
        AuthEnvironment.emulatorPort,
      );
      AuthEnvironment.markEmulatorConnected(firebaseApp);
    }
    runApp(const RoshanKhetApp());
    // Render the app before asking for notification permission. Web push has not
    // been configured, so do not attempt token registration in the browser.
    if (!useAuthEmulator &&
        !kIsWeb &&
        (defaultTargetPlatform == TargetPlatform.android ||
            defaultTargetPlatform == TargetPlatform.iOS)) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        unawaited(_startPush());
      });
    }
  } catch (error) {
    if (kDebugMode) {
      debugPrint('App initialization failed: ${error.runtimeType}');
    }
    runApp(
      MaterialApp(
        home: Scaffold(
          body: SafeArea(
            child: Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(Icons.cloud_off_outlined, size: 48),
                    const SizedBox(height: 16),
                    const Text(
                      'Could not start Roshan Khet. Check your connection and try again.',
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 16),
                    FilledButton(onPressed: main, child: const Text('Retry')),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

Future<void> _startPush() async {
  try {
    await PushNotificationService.instance.start();
    await PushTokenService().start();
  } catch (error) {
    if (kDebugMode) debugPrint('Push setup unavailable: ${error.runtimeType}');
  }
}
