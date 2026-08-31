import 'ApiClient.dart';

class InventoryService {
  final _dio = ApiClient().dio;

  Future<List<dynamic>> getInventory() async {
    final response = await _dio.get('inventory/');
    return response.data['results'] ?? [];
  }

  Future<void> addItem({
    required String itemType,      // 'SEED', 'FERTILIZER', 'HARVESTED_WHEAT', 'OTHER'
    required String name,
    required String initialQuantity,
    required String unit,
    String? lowStockThreshold,
    String? storageLocation,
  }) async {
    await _dio.post('inventory/', data: {
      'item_type': itemType,
      'name': name,
      'initial_quantity': initialQuantity,
      'unit': unit,
      if (lowStockThreshold != null) 'low_stock_threshold': lowStockThreshold,
      if (storageLocation != null) 'storage_location': storageLocation,
    });
  }
}