import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';

import 'Auth/LoginScreen.dart';
import 'Auth/SignupScreen.dart';
import 'Auth/forgot_password_screen.dart';
import 'Core/Localization/app_language.dart';
import 'Core/Routing/RouteNames.dart';
import 'Core/Theme/AppTheme.dart';
import 'Core/Notifications/push_notification_service.dart';
import 'Features/Notifications/NotificationListScreen.dart';
import 'Features/Buyer/CheckoutScreen.dart';
import 'Features/Buyer/BuyerMainScreen.dart';
import 'Features/Home/farmer_shell.dart';
import 'Features/Inventory/InventoryScreen.dart';
import 'Features/Language/LanguageSelectionScreen.dart';
import 'Features/SplashScreen.dart';
import 'OnBoarding/OnBoardingScreen.dart';

class RoshanKhetApp extends StatelessWidget {
  const RoshanKhetApp({super.key});

  @override
  Widget build(BuildContext context) {
    final controller = AppLanguageController.instance;
    return AppLanguageScope(
      notifier: controller,
      child: ListenableBuilder(
        listenable: controller,
        builder: (context, _) => MaterialApp(
          navigatorKey: PushNotificationService.navigatorKey,
          scaffoldMessengerKey: PushNotificationService.messengerKey,
          navigatorObservers: [PushNavigationObserver()],
          title: controller.isUrdu ? 'روشن کھیت' : 'Roshan Khet',
          debugShowCheckedModeBanner: false,
          theme: AppTheme.lightTheme,
          locale: controller.locale,
          supportedLocales: const [Locale('en'), Locale('ur')],
          localizationsDelegates: const [
            GlobalMaterialLocalizations.delegate,
            GlobalWidgetsLocalizations.delegate,
            GlobalCupertinoLocalizations.delegate,
          ],
          builder: (context, child) => Directionality(
            textDirection: controller.textDirection,
            child: child ?? const SizedBox.shrink(),
          ),
          initialRoute: RouteNames.splash,
          onGenerateRoute: _onGenerateRoute,
          onUnknownRoute: (_) => MaterialPageRoute<void>(
            builder: (_) => const _UnknownRouteScreen(),
          ),
        ),
      ),
    );
  }

  static Route<dynamic> _onGenerateRoute(RouteSettings settings) {
    Widget screen;
    switch (settings.name) {
      case RouteNames.splash:
        screen = const SplashScreen();
        break;
      case RouteNames.language:
        screen = const LanguageSelectionScreen();
        break;
      case RouteNames.onboarding:
        screen = const OnboardingScreen();
        break;
      case RouteNames.login:
        screen = const LoginScreen();
        break;
      case RouteNames.register:
        screen = const RegisterScreen();
        break;
      case RouteNames.forgotPassword:
        screen = const ForgotPasswordScreen();
        break;

      case RouteNames.buyerHome:
        screen = const BuyerMainScreen();
        break;

      case RouteNames.mandi:
        screen = const FarmerShell(initialIndex: 1);
        break;
      case RouteNames.scan:
        screen = const FarmerShell(initialIndex: 2);
        break;
      case RouteNames.marketplace:
        screen = const FarmerShell(initialIndex: 3);
        break;
      case RouteNames.forums:
        screen = const FarmerShell(initialIndex: 4);
        break;
      case RouteNames.checkout:
        screen = const CheckoutScreen();
        break;
      case RouteNames.inventory:
        screen = const InventoryScreen();
        break;
      case RouteNames.notifications:
        screen = const NotificationListScreen();
        break;
      case RouteNames.dashboard:
      case RouteNames.farmerHome:
        screen = const FarmerShell(initialIndex: 0);
        break;

      default:
        screen = const _UnknownRouteScreen();
    }
    return MaterialPageRoute<void>(builder: (_) => screen, settings: settings);
  }
}

class _UnknownRouteScreen extends StatelessWidget {
  const _UnknownRouteScreen();
  @override
  Widget build(BuildContext context) => Scaffold(
    body: SafeArea(
      child: Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.explore_off_outlined, size: 64),
              const SizedBox(height: 16),
              Text(
                context.l10n(
                  'This page could not be found.',
                  'یہ صفحہ نہیں مل سکا۔',
                ),
                style: const TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 16),
              FilledButton(
                onPressed: () => Navigator.of(
                  context,
                ).pushNamedAndRemoveUntil(RouteNames.dashboard, (_) => false),
                child: Text(
                  context.l10n('Go to Dashboard', 'ڈیش بورڈ پر جائیں'),
                ),
              ),
            ],
          ),
        ),
      ),
    ),
  );
}
