import 'package:dio/dio.dart';
import 'package:image_picker/image_picker.dart';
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

  /// Creates the listing and returns its `public_id`, so the caller can
  /// follow up with [uploadListingImages] on the images sub-endpoint.
  Future<String> createListing({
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
    final response = await _dio.post('marketplace/listings/', data: {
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
      'uploaded_images': [],   // creation ke waqt images khali — image upload alag call se hota hai
    });

    final data = response.data;
    if (data is Map && data['public_id'] != null) {
      return data['public_id'] as String;
    }
    throw DioException(
      requestOptions: response.requestOptions,
      error: 'Listing created but public_id missing in response',
      response: response,
    );
  }

  Future<void> uploadListingImages(String publicId, List<XFile> images) async {
    if (images.isEmpty) return;

    final formData = FormData();
    for (final image in images) {
      formData.files.add(
        MapEntry(
          'uploaded_images',
          await MultipartFile.fromFile(image.path, filename: image.name),
        ),
      );
    }

    await _dio.post('marketplace/listings/$publicId/images/', data: formData);
  }
}