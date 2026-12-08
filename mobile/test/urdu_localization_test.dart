import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:roshan_khet/Auth/LoginScreen.dart';
import 'package:roshan_khet/Core/Localization/app_language.dart';
import 'package:roshan_khet/Core/Localization/app_strings.dart';
import 'package:roshan_khet/Core/Localization/language_toggle_button.dart';
import 'package:roshan_khet/Core/Network/ApiClient.dart';
import 'package:roshan_khet/Core/Theme/AppTheme.dart';
import 'package:roshan_khet/Core/Validation/input_validators.dart';
import 'package:roshan_khet/Features/Buyer/BuyerMainScreen.dart';
import 'package:roshan_khet/Features/Home/farmer_shell.dart';
import 'package:roshan_khet/Features/Language/LanguageSelectionScreen.dart';
import 'package:roshan_khet/Features/Profile/SettingsScreen.dart';
import 'package:roshan_khet/app.dart';

void main() {
  setUp(() {
    AppLanguageController.instance.setLanguage('en');
    ApiClient().dio.interceptors.clear();
    ApiClient().dio.interceptors.add(
      InterceptorsWrapper(
        onRequest: (options, handler) {
          final data = options.path == 'accounts/me/'
              ? <String, dynamic>{'full_name': 'Test User', 'role': 'FARMER'}
              : <String, dynamic>{'results': []};
          handler.resolve(
            Response(requestOptions: options, data: data, statusCode: 200),
          );
        },
      ),
    );
  });

  tearDown(() {
    AppLanguageController.instance.setLanguage('en');
  });

  Widget wrapWithAppScope(Widget child) {
    final controller = AppLanguageController.instance;
    return AppLanguageScope(
      notifier: controller,
      child: ListenableBuilder(
        listenable: controller,
        builder: (context, _) => MaterialApp(
          theme: AppTheme.lightTheme,
          locale: controller.locale,
          builder: (context, inner) => Directionality(
            textDirection: controller.textDirection,
            child: inner ?? const SizedBox.shrink(),
          ),
          home: child,
        ),
      ),
    );
  }

  testWidgets('LanguageSelectionScreen updates app language to Urdu', (
    tester,
  ) async {
    await tester.pumpWidget(wrapWithAppScope(const LanguageSelectionScreen()));
    expect(find.text('Choose your language'), findsOneWidget);

    await tester.tap(find.text('اردو'));
    await tester.pumpAndSettle();

    expect(AppLanguageController.instance.isUrdu, isTrue);
    expect(find.text('اپنی زبان منتخب کریں'), findsOneWidget);
    expect(find.text('جاری رکھیں'), findsOneWidget);
  });

  testWidgets('LanguageToggleButton switches LoginScreen and RTL live', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(400, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(wrapWithAppScope(const LoginScreen()));
    expect(find.text('Sign In'), findsOneWidget);
    expect(
      Directionality.of(tester.element(find.text('Sign In'))),
      TextDirection.ltr,
    );

    await tester.tap(find.byKey(const Key('language-toggle-button')));
    await tester.pumpAndSettle();

    expect(AppLanguageController.instance.isUrdu, isTrue);
    expect(find.text('سائن ان کریں'), findsOneWidget);
    expect(
      Directionality.of(tester.element(find.text('سائن ان کریں'))),
      TextDirection.rtl,
    );

    await tester.tap(find.byType(LanguageToggleButton));
    await tester.pumpAndSettle();
    expect(AppLanguageController.instance.isUrdu, isFalse);
    expect(find.text('Sign In'), findsOneWidget);
  });

  testWidgets('FarmerShell and BuyerMainScreen render Urdu tabs and toggle', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(420, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(wrapWithAppScope(const FarmerShell()));
    for (var i = 0; i < 10; i++) {
      await tester.pump(const Duration(milliseconds: 50));
    }

    expect(find.text('Quick Actions'), findsOneWidget);
    await tester.tap(find.byKey(const Key('language-toggle-button')).first);
    await tester.pump(const Duration(milliseconds: 100));

    expect(find.text('فوری اقدامات'), findsOneWidget);
    expect(find.text('منڈی'), findsOneWidget);
    expect(find.text('اسکین'), findsOneWidget);

    await tester.pumpWidget(wrapWithAppScope(const BuyerMainScreen()));
    for (var i = 0; i < 10; i++) {
      await tester.pump(const Duration(milliseconds: 50));
    }
    expect(find.text('فوری اقدامات'), findsOneWidget);
    expect(find.text('ٹوکری'), findsOneWidget);
    expect(find.text('آرڈرز'), findsOneWidget);
  });

  testWidgets('SettingsScreen language row toggles between English and Urdu', (
    tester,
  ) async {
    await tester.pumpWidget(wrapWithAppScope(const SettingsScreen()));
    expect(find.text('Settings'), findsOneWidget);

    await tester.tap(find.text('Language'));
    await tester.pumpAndSettle();

    expect(AppLanguageController.instance.isUrdu, isTrue);
    expect(find.text('ترتیبات'), findsOneWidget);
    expect(find.text('زبان'), findsOneWidget);
  });

  test('AppStrings and InputValidators support Urdu', () {
    expect(AppStrings.orderStatus('DELIVERED', isUrdu: true), 'پہنچا دیا گیا');
    expect(AppStrings.listingStatus('PENDING_APPROVAL', isUrdu: true), 'زیرِ غور');
    expect(AppStrings.province('Punjab', isUrdu: true), 'پنجاب');
    expect(AppStrings.formatMoney(3950, isUrdu: true), '3950 روپے');
    expect(
      AppStrings.weatherCondition('Clear sky', isUrdu: true),
      'صاف آسمان',
    );
    expect(
      AppStrings.diseaseName('Leaf Rust', isUrdu: true),
      'پتے کا زنگ (Leaf Rust)',
    );

    AppLanguageController.instance.setLanguage('ur');
    expect(InputValidators.requiredText(''), 'یہ خانہ لازمی ہے');
    expect(InputValidators.email('bad'), 'براہ کرم جی میل ایڈریس درج کریں (example@gmail.com)');
    expect(
      InputValidators.firebaseError('wrong-password'),
      'ای میل یا پاس ورڈ غلط ہے۔',
    );
  });

  testWidgets('RoshanKhetApp uses AppLanguageScope and delegates', (
    tester,
  ) async {
    await tester.pumpWidget(const RoshanKhetApp());
    expect(find.byType(MaterialApp), findsOneWidget);
    await tester.pump(const Duration(milliseconds: 100));
  });
}
