// Mocked smoke tests; HTTP/Firebase are not exercised.
import 'package:dio/dio.dart';
import 'package:roshan_khet/Core/Network/ApiClient.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:roshan_khet/Auth/LoginScreen.dart';
import 'package:roshan_khet/Auth/SignupScreen.dart';
import 'package:roshan_khet/Auth/forgot_password_screen.dart';
import 'package:roshan_khet/Features/Buyer/CheckoutScreen.dart';
import 'package:roshan_khet/Features/Home/farmer_shell.dart';
import 'package:roshan_khet/Features/Inventory/InventoryScreen.dart';
import 'package:roshan_khet/Features/Language/LanguageSelectionScreen.dart';
import 'package:roshan_khet/Features/SplashScreen.dart';
import 'package:roshan_khet/Core/Theme/AppTheme.dart';
import 'package:roshan_khet/Core/Routing/RouteNames.dart';

void main() {
  setUp(() {
    ApiClient().dio.interceptors.clear();
    ApiClient().dio.interceptors.add(
      InterceptorsWrapper(
        onRequest: (options, handler) {
          final data = options.path == 'accounts/me/'
              ? <String, dynamic>{'full_name': 'Test Farmer', 'role': 'FARMER'}
              : <String, dynamic>{'results': []};
          handler.resolve(
            Response(requestOptions: options, data: data, statusCode: 200),
          );
        },
      ),
    );
  });
  testWidgets('App starts successfully', (WidgetTester tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: SplashScreen(
          serverCheck: () async => true,
          restoreRole: () async => null,
        ),
        routes: {RouteNames.language: (_) => const LanguageSelectionScreen()},
      ),
    );

    expect(find.byType(SplashScreen), findsOneWidget);

    await tester.pump(const Duration(seconds: 2));
    await tester.pumpAndSettle();

    expect(find.byType(LanguageSelectionScreen), findsOneWidget);
  });

  testWidgets('restores an authenticated farmer directly to the dashboard', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        home: SplashScreen(
          serverCheck: () async => true,
          restoreRole: () async => 'farmer',
        ),
        routes: {
          RouteNames.dashboard: (_) =>
              const Scaffold(body: Text('Farmer home')),
        },
      ),
    );

    await tester.pumpAndSettle();
    expect(find.text('Farmer home'), findsOneWidget);
  });

  testWidgets('restores an authenticated buyer directly to buyer home', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        home: SplashScreen(
          serverCheck: () async => true,
          restoreRole: () async => 'buyer',
        ),
        routes: {
          RouteNames.buyerHome: (_) => const Scaffold(body: Text('Buyer home')),
        },
      ),
    );

    await tester.pumpAndSettle();
    expect(find.text('Buyer home'), findsOneWidget);
  });

  final stitchScreens = <String, Widget>{
    'Login': const LoginScreen(),
    'Signup': const RegisterScreen(),
    'Forgot password': const ForgotPasswordScreen(),
    'Farmer dashboard and tabs': const FarmerShell(),
    'Checkout': const CheckoutScreen(),
    'Inventory': const InventoryScreen(),
  };

  for (final entry in stitchScreens.entries) {
    testWidgets('${entry.key} renders on a small Android screen', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(360, 800);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(
        MaterialApp(theme: AppTheme.lightTheme, home: entry.value),
      );
      for (var i = 0; i < 20; i++) {
        await tester.pump(const Duration(milliseconds: 100));
      }

      expect(find.byType(Scaffold), findsWidgets);
    });
  }
}
