// Explicitly mocked widget tests. Requests are intercepted before Firebase/network.
import 'dart:async';
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:roshan_khet/Core/Network/ApiClient.dart';
import 'package:roshan_khet/Core/Validation/input_validators.dart';
import 'package:roshan_khet/Auth/forgot_password_screen.dart';
import 'package:roshan_khet/Auth/SignupScreen.dart';
import 'package:roshan_khet/Features/Marketplace/CreateListingScreen.dart';
import 'package:roshan_khet/Features/Inventory/AddInventoryScreen.dart';
import 'package:roshan_khet/Features/Forums/CreatePostScreen.dart';
import 'package:roshan_khet/Features/Feedback/SubmitFeedbackScreen.dart';
import 'package:roshan_khet/Features/Buyer/ListingDetailScreen.dart';
import 'package:roshan_khet/Features/Buyer/CartStore.dart';
import 'package:roshan_khet/Features/Buyer/CartScreen.dart';
import 'package:roshan_khet/Features/Buyer/CheckoutScreen.dart';
import 'package:roshan_khet/Features/Buyer/PaymentResultScreen.dart';
import 'package:roshan_khet/Features/Profile/SettingsScreen.dart';
import 'package:roshan_khet/Features/Profile/ProfileScreen.dart';
import 'package:roshan_khet/Core/Routing/RouteNames.dart';
import 'package:roshan_khet/Features/Profile/HelpSupportScreen.dart';
import 'package:roshan_khet/Features/Mandi/PriceAlertSheet.dart';

void main() {
  final requests = <RequestOptions>[];
  bool fail = false;
  Completer<void>? gate;
  setUp(() {
    requests.clear();
    fail = false;
    gate = null;
    CartStore.instance.clear();
    ApiClient().dio.interceptors.clear();
    ApiClient().dio.interceptors.add(
      InterceptorsWrapper(
        onRequest: (options, handler) async {
          requests.add(options);
          if (gate != null) await gate!.future;
          if (fail) {
            handler.reject(
              DioException(
                requestOptions: options,
                type: DioExceptionType.badResponse,
                response: Response(
                  requestOptions: options,
                  statusCode: 400,
                  data: {
                    'error': {'message': 'Invalid test value'},
                  },
                ),
              ),
            );
          } else {
            dynamic data = {
              'public_id': 'created-id',
              'status': 'SUCCESS',
              'results': [],
            };
            if (options.path == 'market-prices/commodities/') {
              data = {
                'results': [
                  {'public_id': 'commodity-1', 'name': 'Wheat'},
                ],
              };
            } else if (options.path == 'market-prices/markets/') {
              data = {
                'results': [
                  {
                    'public_id': 'market-1',
                    'name': 'Lahore Mandi',
                    'city': 'Lahore',
                    'district': 'Lahore',
                  },
                ],
              };
            }
            handler.resolve(
              Response(requestOptions: options, statusCode: 200, data: data),
            );
          }
        },
      ),
    );
  });
  Future<void> mount(WidgetTester tester, Widget screen) async {
    tester.view.physicalSize = const Size(1000, 1800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(
      MaterialApp(
        routes: {RouteNames.login: (_) => const Scaffold(body: Text('Login page'))},
        home: Builder(
          builder: (context) => Scaffold(
            body: TextButton(
              onPressed: () => Navigator.of(
                context,
              ).push(MaterialPageRoute(builder: (_) => screen)),
              child: const Text('Open'),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('Open'));
    await tester.pumpAndSettle();
  }

  Future<void> tap(WidgetTester tester, String label) async {
    final button = find.widgetWithText(ElevatedButton, label);
    await tester.ensureVisible(button);
    await tester.tap(button);
    for (var i = 0; i < 5; i++) {
      await tester.pump(const Duration(milliseconds: 20));
    }
  }

  testWidgets('logout confirms, awaits once and clears navigation history', (tester) async {
    final pending = Completer<void>();
    var calls = 0;
    await mount(tester, ProfileScreen(signOut: () { calls++; return pending.future; }));
    await tester.tap(find.text('Logout'));
    await tester.pumpAndSettle();
    expect(calls, 0);
    await tester.tap(find.widgetWithText(TextButton, 'Logout'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    expect(calls, 1);
    expect(tester.widget<ListTile>(find.widgetWithText(ListTile, 'Logout')).onTap, isNull);
    expect(find.byType(CircularProgressIndicator), findsOneWidget);
    expect(find.text('Login page'), findsNothing);
    pending.complete();
    await tester.pumpAndSettle();
    expect(find.text('Login page'), findsOneWidget);
    expect(Navigator.of(tester.element(find.text('Login page'))).canPop(), isFalse);
  });

  testWidgets('logout cancel and failure keep the profile usable', (tester) async {
    var calls = 0;
    await mount(tester, ProfileScreen(signOut: () async { calls++; throw StateError('secret'); }));
    await tester.tap(find.text('Logout'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();
    expect(calls, 0);
    await tester.tap(find.text('Logout'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(TextButton, 'Logout'));
    await tester.pumpAndSettle();
    expect(calls, 1);
    expect(find.text('Could not sign out. Please try again.'), findsOneWidget);
    expect(find.textContaining('secret'), findsNothing);
  });

  test(
    'validation boundaries: whitespace, symbols, email, phone, negatives, decimals, maximums',
    () {
      for (final value in ['', ' ', '\n']) {
        expect(InputValidators.requiredText(value), isNotNull);
        expect(InputValidators.decimal(value), isNotNull);
      }
      expect(InputValidators.requiredText('a'), isNull);
      expect(InputValidators.requiredText('a' * 100), isNull);
      expect(InputValidators.requiredText('a' * 101), isNotNull);
      expect(InputValidators.requiredText('Ali & Sons <wheat>'), isNull);
      expect(InputValidators.requiredText('  علی خان  '), isNull);
      expect(InputValidators.requiredText('   '), isNotNull);
      expect(InputValidators.requiredText('x' * 150, max: 150), isNull);
      expect(InputValidators.requiredText('x' * 151, max: 150), isNotNull);
      for (final value in ['x', 'x@', '@x.com', 'x y@test.com']) {
        expect(InputValidators.email(value), isNotNull);
      }
      expect(InputValidators.email(' Farmer1@GMAIL.COM '), isNull);
      expect(InputValidators.email(' farmer@example.com '), isNotNull);
      expect(InputValidators.email('x' * 250 + '@a.com'), isNotNull);
      for (final value in ['abc', '123', '-123456789', '+${'1' * 16}']) {
        expect(InputValidators.phone(value), isNotNull);
      }
      expect(InputValidators.phone('+92 300 1234567'), isNull);
      for (final value in ['0312345678', '+92 312345678', '+92 4001234567']) {
        expect(
          InputValidators.phone(value, pakistaniMobileOnly: true),
          isNotNull,
        );
      }
      expect(
        InputValidators.phone('03001234567', pakistaniMobileOnly: true),
        isNull,
      );
      expect(
        InputValidators.phone('+92 300 1234567', pakistaniMobileOnly: true),
        isNull,
      );
      expect(
        InputValidators.normalizePakistaniMobile('03001234567'),
        '03001234567',
      );
      expect(
        InputValidators.normalizePakistaniMobile('+92 300 1234567'),
        '03001234567',
      );
      for (final value in [
        '-1',
        'NaN',
        'Infinity',
        '1e3',
        '1.234',
        '99999999999',
        '0',
      ]) {
        expect(InputValidators.decimal(value), isNotNull);
      }
      for (final value in ['1', '0.01', '1000000000']) {
        expect(InputValidators.decimal(value), isNull);
      }
      expect(InputValidators.decimal('0', allowZero: true), isNull);
    },
  );
  testWidgets('signup shows inline required and terms errors on submit', (
    tester,
  ) async {
    await mount(tester, const RegisterScreen());
    await tap(tester, 'Create Account');
    expect(
      find.text(
        'Please agree to the Terms of Service and Privacy Policy to continue.',
      ),
      findsOneWidget,
    );
    final checkbox = find.byType(Checkbox);
    await tester.ensureVisible(checkbox);
    await tester.tap(checkbox);
    await tester.pumpAndSettle();
    await tap(tester, 'Create Account');
    expect(find.text('This field is required'), findsOneWidget);
    expect(find.text('Enter a valid Pakistani mobile number (11 digits starting with 03).'), findsOneWidget);
    expect(find.text('Please enter a Gmail address (example@gmail.com).'), findsOneWidget);
    expect(find.text('Use 8+ characters with uppercase, lowercase and a digit; no spaces'), findsOneWidget);
    expect(find.text('Passwords must match'), findsOneWidget);
  });
  testWidgets(
    'reset validates email, sends once, loading disables and errors allow retry',
    (tester) async {
      final calls = <String>[];
      final pending = Completer<void>();
      await mount(
        tester,
        ForgotPasswordScreen(
          sendReset: (email) {
            calls.add(email);
            return pending.future;
          },
        ),
      );
      await tester.enterText(find.byType(TextFormField), 'bad');
      await tap(tester, 'Send Reset Email');
      expect(calls, isEmpty);
      await tester.enterText(find.byType(TextFormField), ' user123@gmail.com ');
      await tap(tester, 'Send Reset Email');
      expect(
        tester.widget<ElevatedButton>(find.byType(ElevatedButton)).onPressed,
        isNull,
      );
      expect(calls, ['user123@gmail.com']);
      pending.completeError(Exception('offline'));
      await tester.pumpAndSettle();
      expect(
        find.text('Could not send reset email. Please try again.'),
        findsOneWidget,
      );
    },
  );
  testWidgets(
    'listing fields validate and submit exact trimmed payload once; server errors visible',
    (tester) async {
      await mount(tester, const CreateListingScreen());
      final fields = find.byType(TextFormField);
      for (var i = 0; i < 7; i++) {
        await tester.enterText(fields.at(i), '   ');
      }
      await tap(tester, 'Create Listing');
      expect(requests, isEmpty);
      final values = [
        'Wheat',
        ' Fresh Wheat ',
        'Description',
        '10.25',
        '2.50',
        'kg',
        'Lahore',
      ];
      for (var i = 0; i < values.length; i++) {
        await tester.enterText(fields.at(i), values[i]);
      }
      final province = find.byType(DropdownButtonFormField<String>).at(1);
      await tester.ensureVisible(province);
      await tester.tap(province);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Punjab').last);
      await tester.pumpAndSettle();
      final district = find.byType(DropdownButtonFormField<String>).at(2);
      await tester.ensureVisible(district);
      await tester.tap(district);
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.text('Lahore').last);
      await tester.tap(find.text('Lahore').last);
      await tester.pumpAndSettle();
      await tester.enterText(fields.last, 'Lahore');
      await tester.enterText(fields.at(3), '-1');
      await tap(tester, 'Create Listing');
      expect(requests, isEmpty);
      await tester.enterText(fields.at(3), '10.25');
      for (final field in tester.widgetList<TextFormField>(fields)) {
        expect(
          field.validator?.call(field.controller?.text),
          isNull,
          reason: field.controller?.text,
        );
      }
      gate = Completer<void>();
      fail = true;
      await tap(tester, 'Create Listing');
      await tester.pump();
      expect(requests.length, 1);
      expect(requests.single.path, 'marketplace/listings/');
      expect(requests.single.data['title'], 'Fresh Wheat');
      gate!.complete();
      await tester.pumpAndSettle();
      expect(find.textContaining('Invalid test value'), findsOneWidget);
      fail = false;
      gate = null;
      await tap(tester, 'Create Listing');
      await tester.pumpAndSettle();
      expect(find.byType(CreateListingScreen), findsNothing);
    },
  );
  testWidgets(
    'inventory rejects negative/whitespace, accepts decimal and returns after save',
    (tester) async {
      await mount(tester, const AddInventoryScreen());
      final fields = find.byType(TextFormField);
      await tester.enterText(fields.at(0), '  ');
      await tester.enterText(fields.at(1), '-1');
      await tester.enterText(fields.at(2), 'kg');
      await tap(tester, 'Save Item');
      expect(requests, isEmpty);
      await tester.enterText(fields.at(0), ' Seeds ');
      await tester.enterText(fields.at(1), '12.25');
      await tap(tester, 'Save Item');
      await tester.pumpAndSettle();
      expect(requests.single.path, 'inventory/');
      expect(requests.single.data['initial_quantity'], '12.25');
      expect(find.byType(AddInventoryScreen), findsNothing);
    },
  );
  testWidgets('community rejects blanks then posts and returns', (
    tester,
  ) async {
    await mount(tester, const CreatePostScreen());
    await tester.enterText(find.byType(TextField).at(0), ' ');
    await tester.enterText(find.byType(TextField).at(1), ' ');
    await tap(tester, 'Post');
    expect(requests, isEmpty);
    await tester.enterText(find.byType(TextField).at(0), ' Wheat question ');
    await tester.enterText(find.byType(TextField).at(1), ' When to sow? ');
    await tap(tester, 'Post');
    await tester.pumpAndSettle();
    expect(requests.single.path, 'community/posts/');
    expect(requests.single.data['title'], 'Wheat question');
    expect(find.byType(CreatePostScreen), findsNothing);
  });
  testWidgets(
    'feedback validates then confirmation exits without duplicate submission',
    (tester) async {
      await mount(tester, const SubmitFeedbackScreen());
      await tap(tester, 'Submit');
      expect(requests, isEmpty);
      await tester.enterText(find.byType(TextField).at(0), ' Suggestion ');
      await tester.enterText(find.byType(TextField).at(1), ' Useful app ');
      await tap(tester, 'Submit');
      await tester.pumpAndSettle();
      expect(requests.single.path, 'feedback/');
      expect(find.text('Thank You'), findsOneWidget);
      await tester.tap(find.text('OK'));
      await tester.pumpAndSettle();
      expect(find.byType(SubmitFeedbackScreen), findsNothing);
    },
  );
  testWidgets('buyer add to cart and quantity buttons change the cart', (
    tester,
  ) async {
    await mount(
      tester,
      const ListingDetailScreen(
        product: {
          'public_id': 'p1',
          'title': 'Wheat',
          'price': '10',
          'quantity': '5',
        },
      ),
    );
    await tap(tester, 'Add to Cart');
    expect(CartStore.instance.items.single.quantity, 1);
    await tester.pumpWidget(
      MaterialApp(key: UniqueKey(), home: const CartScreen()),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byIcon(Icons.add_circle_outline));
    await tester.pump();
    expect(CartStore.instance.items.single.quantity, 2);
    await tester.tap(find.byIcon(Icons.remove_circle_outline));
    await tester.pump();
    expect(CartStore.instance.items.single.quantity, 1);
    await tester.tap(find.byIcon(Icons.remove_circle_outline));
    await tester.pump();
    expect(find.text('Your cart is empty'), findsOneWidget);
  });
  testWidgets('checkout validates, sends once and shows result', (
    tester,
  ) async {
    CartStore.instance.add({
      'public_id': 'p1',
      'title': 'Wheat',
      'price': '10',
    });
    await mount(tester, const CheckoutScreen());
    await tap(tester, 'Place Order');
    expect(requests, isEmpty);
    await tester.enterText(find.byType(TextFormField).at(0), ' Main street ');
    await tester.enterText(find.byType(TextFormField).at(1), '+923001234567');
    gate = Completer<void>();
    await tap(tester, 'Place Order');
    await tester.pump();
    expect(requests.length, 1);
    expect(requests.single.path, 'orders/');
    expect(requests.single.data['delivery_address'], 'Main street');
    gate!.complete();
    await tester.pumpAndSettle();
    expect(find.byType(PaymentResultScreen), findsOneWidget);
    expect(CartStore.instance.items, isEmpty);
  });
  testWidgets('cart checkout control opens the production buyer checkout', (
    tester,
  ) async {
    CartStore.instance.add({
      'public_id': 'p1',
      'title': 'Wheat',
      'price': '10',
    });
    await tester.pumpWidget(
      MaterialApp(
        routes: {'/checkout': (_) => const CheckoutScreen()},
        home: const CartScreen(),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Proceed to Checkout'));
    await tester.pumpAndSettle();
    expect(find.byType(CheckoutScreen), findsOneWidget);
    expect(find.text('Delivery Address'), findsOneWidget);
  });
  testWidgets(
    'price alert validates, posts backend contract once, and closes',
    (tester) async {
      await mount(tester, const Material(child: PriceAlertSheet()));
      await tester.pumpAndSettle();
      await tap(tester, 'Set Alert');
      expect(
        requests.where((r) => r.path == 'market-prices/watches/'),
        isEmpty,
      );
      await tester.enterText(find.byType(TextFormField).last, '5.25');
      gate = Completer<void>();
      await tap(tester, 'Set Alert');
      await tester.pump();
      final calls = requests
          .where((r) => r.path == 'market-prices/watches/')
          .toList();
      expect(calls, hasLength(1));
      expect(calls.single.method, 'POST');
      expect(calls.single.data, containsPair('commodity', 'commodity-1'));
      expect(calls.single.data, containsPair('city', 'Lahore'));
      expect(calls.single.data, containsPair('percentage_threshold', '5.25'));
      gate!.complete();
      await tester.pumpAndSettle();
      expect(find.byType(PriceAlertSheet), findsNothing);
    },
  );
  testWidgets('settings help navigates; unavailable policies are disabled', (
    tester,
  ) async {
    await mount(tester, const SettingsScreen());
    expect(
      tester
          .widget<ListTile>(find.widgetWithText(ListTile, 'Privacy Policy'))
          .enabled,
      isFalse,
    );
    await tester.tap(find.text('Help and Support'));
    await tester.pumpAndSettle();
    expect(find.byType(HelpSupportScreen), findsOneWidget);
  });
}
