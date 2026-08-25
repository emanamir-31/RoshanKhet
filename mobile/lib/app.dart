import 'package:flutter/material.dart';

import 'Auth/LoginScreen.dart';
import 'Auth/SignupScreen.dart';
import 'Auth/forgot_password_screen.dart';
import 'Core/Routing/RouteNames.dart';
import 'Core/Theme/AppTheme.dart';
import 'Features/Admin/admin_dashboard_screen.dart';
import 'Features/Checkout/checkout_screen.dart';
import 'Features/Farmer/FarmerMainScreen.dart';
import 'Features/Buyer/BuyerMainScreen.dart';
import 'Features/Home/farmer_shell.dart';
import 'Features/Inventory/InventoryScreen.dart';
import 'Features/Language/LanguageSelectionScreen.dart';
import 'Features/SplashScreen.dart';
import 'OnBoarding/OnBoardingScreen.dart';

class RoshanKhetApp extends StatelessWidget {
  const RoshanKhetApp({super.key});

  @override
  Widget build(BuildContext context) => MaterialApp(
    title: 'Roshan Khet',
    debugShowCheckedModeBanner: false,
    theme: AppTheme.lightTheme,
    initialRoute: RouteNames.splash,
    onGenerateRoute: _onGenerateRoute,
    onUnknownRoute: (_) =>
        MaterialPageRoute<void>(builder: (_) => const _UnknownRouteScreen()),
  );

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

      case RouteNames.farmerHome:
        screen = const FarmerShell(initialIndex: 0);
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
      case RouteNames.admin:
        screen = const AdminDashboardScreen();
        break;
      case RouteNames.dashboard:
      screen = const FarmerMainScreen();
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
              const Text(
                'This page could not be found.',
                style: TextStyle(fontSize: 20, fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 16),
              FilledButton(
                onPressed: () => Navigator.of(
                  context,
                ).pushNamedAndRemoveUntil(RouteNames.dashboard, (_) => false),
                child: const Text('Go to Dashboard'),
              ),
            ],
          ),
        ),
      ),
    ),
  );
}
