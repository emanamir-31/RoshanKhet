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
  if (!useAuthEmulator) {
    await PushNotificationService.instance.start();
    await PushTokenService().start();
  }
  runApp(const RoshanKhetApp());
}
