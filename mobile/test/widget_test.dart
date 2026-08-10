import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:roshan_khet/app.dart';
import 'package:roshan_khet/Auth/LoginScreen.dart';
import 'package:roshan_khet/Auth/SignupScreen.dart';
import 'package:roshan_khet/Auth/forgot_password_screen.dart';
import 'package:roshan_khet/Features/Admin/admin_dashboard_screen.dart';
import 'package:roshan_khet/Features/Checkout/checkout_screen.dart';
import 'package:roshan_khet/Features/Home/farmer_shell.dart';
import 'package:roshan_khet/Features/Inventory/inventory_screen.dart';
import 'package:roshan_khet/Features/Language/LanguageSelectionScreen.dart';
import 'package:roshan_khet/Features/SplashScreen.dart';
import 'package:roshan_khet/Core/Theme/AppTheme.dart';

void main() {
  testWidgets('App starts successfully', (WidgetTester tester) async {
    await tester.pumpWidget(const RoshanKhetApp());

    expect(find.byType(SplashScreen), findsOneWidget);

    await tester.pump(const Duration(seconds: 2));
    await tester.pumpAndSettle();

    expect(find.byType(LanguageSelectionScreen), findsOneWidget);
  });

  final stitchScreens = <String, Widget>{
    'Login': const LoginScreen(),
    'Signup': const RegisterScreen(),
    'Forgot password': const ForgotPasswordScreen(),
    'Farmer dashboard and tabs': const FarmerShell(),
    'Checkout': const CheckoutScreen(),
    'Inventory': const InventoryScreen(),
    'Admin dashboard': const AdminDashboardScreen(),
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
      await tester.pump();

      expect(find.byType(Scaffold), findsWidgets);
    });
  }
}
