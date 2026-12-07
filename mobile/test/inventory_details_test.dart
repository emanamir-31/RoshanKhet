import 'dart:async';
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:roshan_khet/Core/Localization/app_language.dart';
import 'package:roshan_khet/Core/Network/ApiClient.dart';
import 'package:roshan_khet/Core/Network/InventoryService.dart';
import 'package:roshan_khet/Features/Inventory/inventory_detail_screen.dart';
import 'package:roshan_khet/Features/Inventory/InventoryScreen.dart';

void main() {
  late Map<String, dynamic> item;
  late List<Map<String, dynamic>> history;
  late List<RequestOptions> writes;
  late Dio dio;
  bool rejectWrite = false;
  Completer<void>? pending;

  setUp(() {
    AppLanguageController.instance.setLanguage('en');
    item = {
      'public_id': 'wheat-1',
      'name': 'Wheat',
      'item_type': 'SEED',
      'quantity': '100.00',
      'unit': 'bags',
      'storage_location': 'Barn',
      'low_stock_threshold': '10.00',
    };
    history = [];
    writes = [];
    rejectWrite = false;
    pending = null;
    dio = Dio(BaseOptions(baseUrl: 'http://test/api/'));
    dio.interceptors.add(
      InterceptorsWrapper(
        onRequest: (options, handler) async {
          dynamic result;
          if (options.method == 'GET') {
            result = options.path.endsWith('transactions/')
                ? history
                : Map.of(item);
          } else {
            writes.add(options);
            if (pending != null) await pending!.future;
            if (rejectWrite) {
              handler.reject(
                DioException(
                  requestOptions: options,
                  type: DioExceptionType.badResponse,
                  response: Response(
                    requestOptions: options,
                    statusCode: 400,
                    data: {
                      'quantity': ['Insufficient stock.'],
                    },
                  ),
                ),
              );
              return;
            }
            if (options.method == 'PATCH') {
              item.addAll(Map<String, dynamic>.from(options.data as Map));
              result = item;
            } else {
              final amount = num.parse(options.data['quantity'].toString());
              final previous = item['quantity'].toString();
              final next =
                  num.parse(previous) +
                  (options.path.endsWith('stock-in/') ? amount : -amount);
              item['quantity'] = next.toStringAsFixed(2);
              history.insert(0, {
                'transaction_type': options.path.endsWith('stock-in/')
                    ? 'STOCK_IN'
                    : 'STOCK_OUT',
                'quantity': options.data['quantity'],
                'previous_quantity': previous,
                'resulting_quantity': item['quantity'],
                'created_at': '2026-12-07T10:00:00Z',
                'reference': options.data['reference'],
                'notes': options.data['notes'],
              });
              result = history.first;
            }
          }
          handler.resolve(
            Response(requestOptions: options, statusCode: 200, data: result),
          );
        },
      ),
    );
  });

  Future<void> open(WidgetTester tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: InventoryDetailScreen(
          itemId: 'wheat-1',
          service: InventoryService(dio: dio),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  testWidgets('stock-in updates balance and displays returned history', (
    tester,
  ) async {
    await open(tester);
    await tester.tap(find.byKey(const Key('stock-in')));
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(const Key('stock-quantity')), '20.50');
    await tester.tap(find.byKey(const Key('save-inventory-change')));
    await tester.pumpAndSettle();
    expect(writes.single.path, 'inventory/wheat-1/stock-in/');
    expect(writes.single.data['quantity'], '20.50');
    expect(find.text('120.50 bags'), findsOneWidget);
    expect(find.textContaining('100.00 → 120.50'), findsOneWidget);
  });

  testWidgets(
    'stock-out rejects invalid quantities and excess stock before sending',
    (tester) async {
      await open(tester);
      await tester.tap(find.byKey(const Key('stock-out')));
      await tester.pumpAndSettle();
      for (final invalid in ['0', '-1', 'NaN', '2.555', '101']) {
        await tester.enterText(
          find.byKey(const Key('stock-quantity')),
          invalid,
        );
        await tester.tap(find.byKey(const Key('save-inventory-change')));
        await tester.pumpAndSettle();
        expect(writes, isEmpty);
      }
      await tester.enterText(find.byKey(const Key('stock-quantity')), '25');
      await tester.tap(find.byKey(const Key('save-inventory-change')));
      await tester.pumpAndSettle();
      expect(writes.single.path, 'inventory/wheat-1/stock-out/');
      expect(find.text('75.00 bags'), findsOneWidget);
    },
  );

  testWidgets(
    'server stock conflict remains recoverable without changing the balance',
    (tester) async {
      rejectWrite = true;
      await open(tester);
      await tester.tap(find.byKey(const Key('stock-out')));
      await tester.pumpAndSettle();
      await tester.enterText(find.byKey(const Key('stock-quantity')), '25');
      await tester.tap(find.byKey(const Key('save-inventory-change')));
      await tester.pumpAndSettle();
      expect(find.byType(AlertDialog), findsOneWidget);
      expect(find.textContaining('Insufficient stock'), findsOneWidget);
      expect(item['quantity'], '100.00');
      rejectWrite = false;
      await tester.tap(find.byKey(const Key('save-inventory-change')));
      await tester.pumpAndSettle();
      expect(find.text('75.00 bags'), findsOneWidget);
    },
  );

  testWidgets(
    'edit clears threshold with null and leaves quantity out of patch',
    (tester) async {
      await open(tester);
      await tester.tap(find.byKey(const Key('edit-inventory')));
      await tester.pumpAndSettle();
      await tester.enterText(find.byKey(const Key('inventory-threshold')), '');
      await tester.tap(find.byKey(const Key('save-inventory-change')));
      await tester.pumpAndSettle();
      expect(writes.single.data, {
        'name': 'Wheat',
        'storage_location': 'Barn',
        'low_stock_threshold': null,
      });
      expect(find.textContaining('Not set'), findsOneWidget);
      expect(find.text('100.00 bags'), findsOneWidget);
    },
  );

  testWidgets('save is disabled while a stock request is pending', (
    tester,
  ) async {
    pending = Completer<void>();
    await open(tester);
    await tester.tap(find.byKey(const Key('stock-in')));
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(const Key('stock-quantity')), '5');
    await tester.tap(find.byKey(const Key('save-inventory-change')));
    await tester.pumpAndSettle();
    expect(
      tester
          .widget<FilledButton>(find.byKey(const Key('save-inventory-change')))
          .onPressed,
      isNull,
    );
    expect(writes.length, 1);
    pending!.complete();
    await tester.pumpAndSettle();
    expect(find.text('105.00 bags'), findsOneWidget);
  });

  testWidgets('inventory card opens the details screen', (tester) async {
    final api = ApiClient().dio;
    final previous = List<Interceptor>.from(api.interceptors);
    api.interceptors.clear();
    api.interceptors.add(
      InterceptorsWrapper(
        onRequest: (options, handler) {
          handler.resolve(
            Response(
              requestOptions: options,
              statusCode: 200,
              data: options.path == 'inventory/'
                  ? {
                      'results': [item],
                    }
                  : options.path.endsWith('transactions/')
                  ? history
                  : item,
            ),
          );
        },
      ),
    );
    addTearDown(() {
      api.interceptors.clear();
      api.interceptors.addAll(previous);
    });
    await tester.pumpWidget(const MaterialApp(home: InventoryScreen()));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Wheat'));
    await tester.pumpAndSettle();
    expect(find.byType(InventoryDetailScreen), findsOneWidget);
    expect(find.byKey(const Key('stock-in')), findsOneWidget);
    await tester.pageBack();
    await tester.pumpAndSettle();
    expect(find.byType(InventoryScreen), findsOneWidget);
  });
}
