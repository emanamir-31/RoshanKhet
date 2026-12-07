import 'package:dio/dio.dart';
import 'ApiClient.dart';

class InventoryService {
  InventoryService({Dio? dio}) : _dio = dio ?? ApiClient().dio;
  final Dio _dio;

  Future<Map<String, dynamic>> getItem(String id) async {
    final response = await _dio.get('inventory/$id/');
    return Map<String, dynamic>.from(response.data as Map);
  }

  Future<List<dynamic>> getTransactions(String id) async {
    final response = await _dio.get('inventory/$id/transactions/');
    return List<dynamic>.from(response.data as List);
  }

  Future<void> updateItem(String id, Map<String, dynamic> details) async {
    await _dio.patch('inventory/$id/', data: details);
  }

  Future<void> changeStock(
    String id, {
    required bool stockIn,
    required String quantity,
    String reference = '',
    String notes = '',
  }) async {
    await _dio.post(
      'inventory/$id/${stockIn ? 'stock-in' : 'stock-out'}/',
      data: {'quantity': quantity, 'reference': reference, 'notes': notes},
    );
  }

  Future<List<dynamic>> getInventory() async {
    final response = await _dio.get('inventory/');
    return response.data['results'] ?? [];
  }

  Future<void> addItem({
    required String
    itemType, // 'SEED', 'FERTILIZER', 'HARVESTED_WHEAT', 'OTHER'
    required String name,
    required String initialQuantity,
    required String unit,
    String? lowStockThreshold,
    String? storageLocation,
  }) async {
    await _dio.post(
      'inventory/',
      data: {
        'item_type': itemType,
        'name': name,
        'initial_quantity': initialQuantity,
        'unit': unit,
        'low_stock_threshold': ?lowStockThreshold,
        'storage_location': ?storageLocation,
      },
    );
  }
}
