import 'dart:async';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import '../../firebase_options.dart';
import '../Localization/app_language.dart';
import '../Routing/RouteNames.dart';
import 'push_navigation.dart';

@pragma('vm:entry-point')
Future<void> firebaseMessagingBackgroundHandler(RemoteMessage message) async {
  if (Firebase.apps.isEmpty) {
    await Firebase.initializeApp(
      options: DefaultFirebaseOptions.currentPlatform,
    );
  }
  // Notification payloads are displayed by the OS. Do not display a second
  // notification here or perform navigation from the background isolate.
}

class PushNotificationService {
  PushNotificationService._();
  static final instance = PushNotificationService._();
  static final navigatorKey = GlobalKey<NavigatorState>();
  static final messengerKey = GlobalKey<ScaffoldMessengerState>();
  late final PushNavigation navigation = PushNavigation(
    currentUid: () => FirebaseAuth.instance.currentUser?.uid,
    openInbox: () =>
        navigatorKey.currentState?.pushNamed(RouteNames.notifications),
  );
  bool _started = false;
  StreamSubscription<RemoteMessage>? _foreground;
  StreamSubscription<RemoteMessage>? _opened;
  StreamSubscription<User?>? _auth;

  Future<void> start() async {
    if (_started ||
        kIsWeb ||
        (defaultTargetPlatform != TargetPlatform.android &&
            defaultTargetPlatform != TargetPlatform.iOS)) {
      return;
    }
    _started = true;
    FirebaseMessaging.onBackgroundMessage(firebaseMessagingBackgroundHandler);
    _foreground = FirebaseMessaging.onMessage.listen((message) {
      if (!navigation.canDisplay(message.data)) return;
      final notice = message.notification;
      if (notice == null) return;
      final text = [
        notice.title,
        notice.body,
      ].whereType<String>().where((value) => value.isNotEmpty).join('\n');
      if (text.isEmpty) return;
      final context = navigatorKey.currentContext;
      messengerKey.currentState?.showSnackBar(
        SnackBar(
          content: Text(text, maxLines: 3, overflow: TextOverflow.ellipsis),
          duration: const Duration(seconds: 6),
          action: SnackBarAction(
            label: context?.l10n('View', 'دیکھیں') ?? 'View',
            onPressed: () => navigation.receiveTap(message.data),
          ),
        ),
      );
    });
    _opened = FirebaseMessaging.onMessageOpenedApp.listen(
      (message) => navigation.receiveTap(message.data),
    );
    String? previousUid = FirebaseAuth.instance.currentUser?.uid;
    _auth = FirebaseAuth.instance.authStateChanges().listen((user) {
      if (user == null && previousUid != null) {
        navigation.signedOut();
        messengerKey.currentState?.clearSnackBars();
      }
      previousUid = user?.uid;
    });
    // Initial-message retrieval must not delay startup or sign-in.
    unawaited(
      FirebaseMessaging.instance
          .getInitialMessage()
          .then((message) {
            if (message != null) navigation.receiveTap(message.data);
          })
          .catchError((Object _) {
            if (kDebugMode) {
              debugPrint('Initial push notification could not be read.');
            }
          }),
    );
  }

  Future<void> dispose() async {
    await _foreground?.cancel();
    await _opened?.cancel();
    await _auth?.cancel();
    navigation.signedOut();
    _started = false;
  }
}

class PushNavigationObserver extends NavigatorObserver {
  void _update(Route<dynamic>? route) {
    final name = route?.settings.name;
    if (name == null) return;
    const signedOutRoutes = {
      RouteNames.splash,
      RouteNames.login,
      RouteNames.register,
      RouteNames.language,
      RouteNames.onboarding,
      RouteNames.forgotPassword,
      RouteNames.roleSelection,
      RouteNames.otpVerification,
      RouteNames.profileCompletion,
    };
    WidgetsBinding.instance.addPostFrameCallback((_) {
      PushNotificationService.instance.navigation.setReady(
        !signedOutRoutes.contains(name),
      );
    });
  }

  @override
  void didPush(Route<dynamic> route, Route<dynamic>? previousRoute) =>
      _update(route);
  @override
  void didReplace({Route<dynamic>? newRoute, Route<dynamic>? oldRoute}) =>
      _update(newRoute);
  @override
  void didPop(Route<dynamic> route, Route<dynamic>? previousRoute) =>
      _update(previousRoute);
}
