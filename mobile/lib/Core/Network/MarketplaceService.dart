import 'ApiClient.dart';

class MarketplaceService {
  final _dio = ApiClient().dio;

  Future<List<dynamic>> getListings() async {
    final response = await _dio.get('marketplace/listings/');
    // response.data ki exact shape confirm karni hai — list seedha hai ya {results: [...]} wrapped hai
    return response.data is List ? response.data : response.data['results'];
  }

  Future<List<dynamic>> getMyListings() async {
    final response = await _dio.get('marketplace/my-listings/');
    return response.data is List ? response.data : response.data['results'];
  }

  Future<void> createListing({
    required String title,
    required String description,
    required String category,       // 'CROP', 'SEED', 'FERTILIZER' — exact values confirm karne honge
    required String cropType,
    required String price,
    required String quantity,
    required String quantityUnit,
    required String city,
    required String district,
    required String province,
  }) async {
    await _dio.post('marketplace/listings/', data: {
      'title': title,
      'description': description,
      'category': category,
      'crop_type': cropType,
      'price': price,
      'quantity': quantity,
      'quantity_unit': quantityUnit,
      'city': city,
      'district': district,
      'province': province,
      'uploaded_images': [],   // abhi image upload alag endpoint se hoga, khali chhod do
    });
  }
}