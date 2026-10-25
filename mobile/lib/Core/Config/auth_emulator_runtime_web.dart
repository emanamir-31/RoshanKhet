import 'dart:js_interop';
import 'package:web/web.dart' as web;

String? configuredAuthEmulatorOrigin(String appName) =>
    web.window.sessionStorage.getItem('$appName-firebaseEmulatorOrigin');

@JS('window.__ROSHAN_AUTH_EMULATOR_REQUIRED__')
external set _emulatorRequired(bool value);

@JS('window.__ROSHAN_AUTH_NETWORK_GUARD_VIOLATION__')
external bool? get _networkGuardViolated;

void enableAuthNetworkGuard() => _emulatorRequired = true;

bool authNetworkGuardViolated() => _networkGuardViolated ?? false;
