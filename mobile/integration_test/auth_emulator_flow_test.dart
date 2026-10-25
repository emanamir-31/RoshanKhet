import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:roshan_khet/Auth/LoginScreen.dart';
import 'package:roshan_khet/Auth/SignupScreen.dart';
import 'package:roshan_khet/Core/Network/ProfileService.dart';
import 'package:roshan_khet/Core/Config/auth_environment.dart';
import 'package:roshan_khet/Features/Buyer/BuyerMainScreen.dart';
import 'package:roshan_khet/Features/Home/farmer_shell.dart';
import 'package:roshan_khet/Features/Language/LanguageSelectionScreen.dart';
import 'package:roshan_khet/app.dart';
import 'package:roshan_khet/main.dart' as application;

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('Firebase Emulator Farmer and Buyer journeys through the app', (
    tester,
  ) async {
    application.main();
    await _waitFor(tester, find.byType(LanguageSelectionScreen));
    expect(Firebase.app().options.projectId, 'demo-roshankhet');
    expect(
      FirebaseAuth.instance.app.options.projectId,
      'demo-roshankhet',
    );
    AuthEnvironment.ensureAuthOperationAllowed();
    await tester.tap(find.text('Continue'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Skip'));
    await _waitFor(tester, find.byType(LoginScreen));

    final suffix = DateTime.now().millisecondsSinceEpoch.toString();
    final farmerEmail = 'flutter-farmer-$suffix@example.test';
    const password = 'Emulator-Only-Password-123!';

    await _register(tester, farmerEmail, password, role: 'farmer');
    expect(find.byType(FarmerShell), findsOneWidget);
    final farmerProfile = await ProfileService().getMe();
    expect(farmerProfile['role'], 'FARMER');
    expect(await FirebaseAuth.instance.currentUser!.getIdToken(), isNotEmpty);

    await _logout(tester);
    expect(FirebaseAuth.instance.currentUser, isNull);

    await _login(tester, farmerEmail, 'Wrong-Password-999!');
    expect(find.byType(LoginScreen), findsOneWidget);
    expect(find.text('Email ya password galat hai'), findsOneWidget);
    await _login(tester, farmerEmail, password);
    expect(find.byType(FarmerShell), findsOneWidget);

    // Recreate the Flutter widget tree to exercise initial Firebase auth-state
    // restoration and the splash-time backend role lookup.
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pumpAndSettle();
    await tester.pumpWidget(const RoshanKhetApp());
    await _waitFor(tester, find.byType(FarmerShell));
    expect((await ProfileService().getMe())['role'], 'FARMER');

    await _logout(tester);
    final buyerEmail = 'flutter-buyer-$suffix@example.test';
    await tester.ensureVisible(find.text('Register Now'));
    await tester.tap(find.text('Register Now'));
    await _register(tester, buyerEmail, password, role: 'buyer');
    expect(find.byType(BuyerMainScreen), findsOneWidget);
    expect((await ProfileService().getMe())['role'], 'BUYER');
    expect(await FirebaseAuth.instance.currentUser!.getIdToken(), isNotEmpty);

    await _logout(tester);
    expect(FirebaseAuth.instance.currentUser, isNull);
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pumpAndSettle();
    expect(find.byType(LoginScreen), findsNothing);
    expect(find.byType(FarmerShell), findsNothing);
    expect(find.byType(BuyerMainScreen), findsNothing);
  });
}

Future<void> _register(
  WidgetTester tester,
  String email,
  String password, {
  required String role,
}) async {
  if (find.byType(RegisterScreen).evaluate().isEmpty) {
    await tester.ensureVisible(find.text('Register Now'));
    await tester.tap(find.text('Register Now'));
    await tester.pumpAndSettle();
  }
  if (role == 'buyer') {
    await tester.tap(find.text('Buyer').first);
  }
  final fields = find.byType(TextFormField);
  await _enter(tester, fields.at(0), 'Flutter Test User');
  await _enter(tester, fields.at(1), '03001234567');
  await _enter(tester, fields.at(2), email);
  await _enter(tester, fields.at(3), password);
  await tester.ensureVisible(find.byType(Checkbox));
  await tester.tap(find.byType(Checkbox));
  await tester.ensureVisible(find.text('Create Account'));
  await tester.tap(find.text('Create Account'));
  await _waitFor(tester, find.text('Complete Your Profile'));

  final profileFields = find.byType(TextFormField);
  await _enter(
    tester,
    profileFields.at(0),
    role == 'farmer' ? 'Flutter Test Farm' : 'Flutter Test Business',
  );
  final province = find.byType(DropdownButtonFormField<String>);
  await tester.ensureVisible(province);
  await tester.tap(province);
  await tester.pumpAndSettle();
  await tester.tap(find.text('Punjab').last);
  await tester.pumpAndSettle();
  await _enter(tester, find.byType(TextFormField).at(1), 'Lahore');
  await _enter(tester, find.byType(TextFormField).at(2), 'Lahore');
  if (role == 'buyer') {
    await _enter(tester, find.byType(TextFormField).at(3), '03001234567');
  }
  await tester.ensureVisible(find.text('Save & Continue'));
  await tester.tap(find.text('Save & Continue'));
  await _waitFor(
    tester,
    role == 'farmer' ? find.byType(FarmerShell) : find.byType(BuyerMainScreen),
  );
}

Future<void> _login(WidgetTester tester, String email, String password) async {
  await _enter(tester, find.byType(TextFormField).at(0), email);
  await _enter(tester, find.byType(TextFormField).at(1), password);
  await tester.ensureVisible(find.text('Sign In'));
  await tester.tap(find.text('Sign In'));
  if (password.startsWith('Wrong')) {
    await _waitFor(tester, find.text('Email ya password galat hai'));
  } else {
    await _waitFor(tester, find.byType(FarmerShell));
  }
}

Future<void> _logout(WidgetTester tester) async {
  await tester.ensureVisible(find.text('Profile').last);
  await tester.tap(find.text('Profile').last);
  await tester.pumpAndSettle();
  await tester.ensureVisible(find.text('Logout').last);
  await tester.tap(find.text('Logout').last);
  await tester.pumpAndSettle();
  await tester.tap(find.widgetWithText(TextButton, 'Logout'));
  await _waitFor(tester, find.byType(LoginScreen));
}

Future<void> _enter(WidgetTester tester, Finder field, String value) async {
  await tester.ensureVisible(field);
  await tester.enterText(field, value);
}

Future<void> _waitFor(WidgetTester tester, Finder finder) async {
  for (var attempt = 0; attempt < 120; attempt++) {
    if (finder.evaluate().isNotEmpty) return;
    await tester.pump(const Duration(milliseconds: 250));
  }
  fail('Timed out waiting for the expected authentication screen.');
}
