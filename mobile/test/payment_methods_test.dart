// Provider responses are fixtures; these tests never contact a payment gateway.
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:roshan_khet/Core/Localization/app_language.dart';
import 'package:roshan_khet/Core/Network/ApiClient.dart';
import 'package:roshan_khet/Core/Network/PaymentService.dart';
import 'package:roshan_khet/Features/Buyer/CartStore.dart';
import 'package:roshan_khet/Features/Buyer/CheckoutScreen.dart';
import 'package:roshan_khet/Features/Buyer/PaymentResultScreen.dart';

void main() {
  setUp(() {
    AppLanguageController.instance.setLanguage('en');
    CartStore.instance.clear();
    ApiClient().dio.interceptors.clear();
  });
  tearDown(() {
    CartStore.instance.clear();
    AppLanguageController.instance.setLanguage('en');
  });

  for (final method in ['easypaisa', 'payfast']) {
    test(
      'payment service sends explicit $method and preserves transaction envelope',
      () async {
        final dio = Dio(BaseOptions(baseUrl: 'http://test/api/'));
        dio.interceptors.add(
          InterceptorsWrapper(
            onRequest: (options, handler) {
              expect(options.data, {
                'order': 'order-1',
                'payment_method': method,
              });
              handler.resolve(
                Response(
                  requestOptions: options,
                  statusCode: 201,
                  data: {
                    'transaction': {'status': 'PROCESSING', 'provider': method},
                    'provider_response': {},
                  },
                ),
              );
            },
          ),
        );
        final result = await PaymentService(
          dio: dio,
        ).initiatePayment('order-1', paymentMethod: method);
        expect((result['transaction'] as Map)['status'], 'PROCESSING');
      },
    );

    testWidgets(
      '$method pending onboarding never creates an order or clears cart',
      (tester) async {
        final calls = <RequestOptions>[];
        ApiClient().dio.interceptors.add(
          InterceptorsWrapper(
            onRequest: (options, handler) {
              calls.add(options);
              handler.resolve(
                Response(
                  requestOptions: options,
                  statusCode: 200,
                  data: {
                    'methods': [
                      {'id': 'cod', 'available': true},
                      {
                        'id': method,
                        'available': false,
                        'environment': 'sandbox',
                      },
                    ],
                  },
                ),
              );
            },
          ),
        );
        CartStore.instance.add({
          'public_id': 'listing-1',
          'title': 'Wheat',
          'price': '100',
        });
        await tester.pumpWidget(const MaterialApp(home: CheckoutScreen()));
        await tester.pumpAndSettle();
        expect(find.text('Mobile Wallet'), findsNothing);
        final option = find.text(
          method == 'easypaisa' ? 'Easypaisa' : 'Bank Transfer (PayFast)',
        );
        await tester.ensureVisible(option);
        await tester.tap(option);
        await tester.pumpAndSettle();
        expect(
          find.text(
            'Sandbox payments are not available yet. Please choose Cash on Delivery.',
          ),
          findsOneWidget,
        );
        expect(calls.single.path, 'payments/methods/');
        expect(CartStore.instance.items, hasLength(1));
        final placeOrder = tester.widget<ElevatedButton>(
          find.widgetWithText(ElevatedButton, 'Place Order'),
        );
        expect(placeOrder.onPressed, isNull);
        await tester.ensureVisible(find.text('Cash on Delivery'));
        await tester.tap(find.text('Cash on Delivery'));
        await tester.pumpAndSettle();
        expect(
          tester
              .widget<ElevatedButton>(
                find.widgetWithText(ElevatedButton, 'Place Order'),
              )
              .onPressed,
          isNotNull,
        );
        expect(calls, hasLength(1));
        expect(tester.takeException(), isNull);
      },
    );
  }

  testWidgets('unavailable methods API does not enable online checkout', (
    tester,
  ) async {
    ApiClient().dio.interceptors.add(
      InterceptorsWrapper(
        onRequest: (options, handler) {
          handler.reject(
            DioException(
              requestOptions: options,
              type: DioExceptionType.connectionError,
            ),
          );
        },
      ),
    );
    CartStore.instance.add({
      'public_id': 'listing-1',
      'title': 'Wheat',
      'price': '100',
    });
    await tester.pumpWidget(const MaterialApp(home: CheckoutScreen()));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Easypaisa'));
    await tester.tap(find.text('Easypaisa'));
    await tester.pumpAndSettle();
    expect(
      find.textContaining('Sandbox payments are not available'),
      findsOneWidget,
    );
    expect(CartStore.instance.items, hasLength(1));
    expect(tester.takeException(), isNull);
  });

  testWidgets(
    'named gateway rejects mock success instead of showing paid result',
    (tester) async {
      final calls = <RequestOptions>[];
      ApiClient().dio.interceptors.add(
        InterceptorsWrapper(
          onRequest: (options, handler) {
            calls.add(options);
            final data = switch (options.path) {
              'payments/methods/' => {
                'methods': [
                  {
                    'id': 'easypaisa',
                    'available': true,
                    'environment': 'sandbox',
                  },
                ],
              },
              'orders/' => {'public_id': 'order-1'},
              _ => {
                'transaction': {
                  'status': 'SUCCESS',
                  'provider': 'mock',
                  'provider_metadata': {'mock': true},
                },
              },
            };
            handler.resolve(
              Response(requestOptions: options, statusCode: 200, data: data),
            );
          },
        ),
      );
      CartStore.instance.add({
        'public_id': 'listing-1',
        'title': 'Wheat',
        'price': '100',
      });
      await tester.pumpWidget(const MaterialApp(home: CheckoutScreen()));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextFormField).at(0), 'Main Street');
      await tester.enterText(find.byType(TextFormField).at(1), '+923001234567');
      await tester.ensureVisible(find.text('Easypaisa'));
      await tester.tap(find.text('Easypaisa'));
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.text('Place Order'));
      await tester.tap(find.text('Place Order'));
      await tester.pumpAndSettle();
      expect(find.byType(PaymentResultScreen), findsNothing);
      final payment = calls.singleWhere((r) => r.path == 'payments/initiate/');
      expect(payment.data, {'order': 'order-1', 'payment_method': 'easypaisa'});
      expect(
        find.textContaining('Check My Orders before retrying.'),
        findsOneWidget,
      );
    },
  );
}
