import '../../Core/Validation/input_validators.dart';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:dio/dio.dart';
import 'package:image_picker/image_picker.dart';
import '../../Core/Constants/AppColors.dart';
import '../../Core/Widgets/AppButton.dart';
import '../../Core/Network/MarketplaceService.dart';

class CreateListingScreen extends StatefulWidget {
  const CreateListingScreen({super.key});

  @override
  State<CreateListingScreen> createState() => _CreateListingScreenState();
}

class _CreateListingScreenState extends State<CreateListingScreen> {
  static const int _maxImages = 8;

  final _formKey = GlobalKey<FormState>();
  String _category = 'CROP';
  final _cropTypeController = TextEditingController();
  final _nameController = TextEditingController();
  final _descController = TextEditingController();
  final _priceController = TextEditingController();
  final _qtyController = TextEditingController();
  final _qtyUnitController = TextEditingController(text: 'kg');
  final _cityController = TextEditingController();
  final _districtController = TextEditingController();
  final _provinceController = TextEditingController();
  bool _isSaving = false;

  final _picker = ImagePicker();
  final List<XFile> _images = [];

  final _categories = const {
    'CROP': 'Crops',
    'SEED': 'Seeds',
    'FERTILIZER': 'Fertilizers',
  };

  Future<void> _showImageSourceSheet() async {
    if (_isSaving || _images.length >= _maxImages) return;
    final source = await showModalBottomSheet<ImageSource>(
      context: context,
      backgroundColor: AppColors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
      ),
      builder: (sheetContext) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const SizedBox(height: 8),
            ListTile(
              leading: const Icon(Icons.photo_camera, color: AppColors.primary),
              title: const Text('Take Photo'),
              onTap: () => Navigator.of(sheetContext).pop(ImageSource.camera),
            ),
            ListTile(
              leading: const Icon(Icons.photo_library, color: AppColors.primary),
              title: const Text('Choose from Gallery'),
              onTap: () => Navigator.of(sheetContext).pop(ImageSource.gallery),
            ),
            const SizedBox(height: 8),
          ],
        ),
      ),
    );

    if (source == null) return;

    try {
    if (source == ImageSource.camera) {
      final picked = await _picker.pickImage(source: ImageSource.camera, imageQuality: 85);
      if (picked != null && mounted) {
        setState(() => _images.add(picked));
      }
    } else {
      final picked = await _picker.pickMultiImage(imageQuality: 85);
      if (picked.isNotEmpty && mounted) {
        final remaining = _maxImages - _images.length;
        setState(() => _images.addAll(picked.take(remaining)));
      }
    }
    } catch (_) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Could not select photos. Check permissions and retry.')));
    }
  }

  void _removeImage(int index) {
    setState(() => _images.removeAt(index));
  }

  Future<void> _submit() async {
    if (_isSaving || !_formKey.currentState!.validate()) return;
    setState(() => _isSaving = true);
    try {
      final publicId = await MarketplaceService().createListing(
        title: _nameController.text.trim(),
        description: _descController.text.trim(),
        category: _category,
        cropType: _cropTypeController.text.trim(),
        price: _priceController.text.trim(),
        quantity: _qtyController.text.trim(),
        quantityUnit: _qtyUnitController.text.trim(),
        city: _cityController.text.trim(),
        district: _districtController.text.trim(),
        province: _provinceController.text.trim(),
      );

      if (_images.isNotEmpty) {
        try {
          await MarketplaceService().uploadListingImages(publicId, _images);
        } on DioException {
          if (mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(
                content: Text('Listing created, but photos failed to upload. You can add them later.'),
              ),
            );
          }
        }
      }

      if (!mounted) return;
      Navigator.of(context).pop(true);
    } on DioException catch (e) {
      if (!mounted) return;
      setState(() => _isSaving = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Failed: ${e.response?.data ?? e.message}')),
      );
    }
  }

  Widget _buildImagePicker() {
    return SizedBox(
      height: 90,
      child: ListView(
        scrollDirection: Axis.horizontal,
        children: [
          for (int i = 0; i < _images.length; i++) _buildThumbnail(i),
          if (_images.length < _maxImages) _buildAddTile(),
        ],
      ),
    );
  }

  Widget _buildThumbnail(int index) {
    return Padding(
      padding: const EdgeInsets.only(right: 10),
      child: Stack(
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(12),
            child: Image.file(
              File(_images[index].path),
              width: 90,
              height: 90,
              fit: BoxFit.cover,
            ),
          ),
          Positioned(
            top: 4,
            right: 4,
            child: GestureDetector(
              onTap: () => _removeImage(index),
              child: Container(
                padding: const EdgeInsets.all(2),
                decoration: const BoxDecoration(
                  color: Colors.black54,
                  shape: BoxShape.circle,
                ),
                child: const Icon(Icons.close, size: 16, color: Colors.white),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildAddTile() {
    return GestureDetector(
      onTap: _showImageSourceSheet,
      child: Container(
        width: 90,
        height: 90,
        decoration: BoxDecoration(
          color: AppColors.surfaceLow,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: AppColors.border, style: BorderStyle.solid),
        ),
        child: const Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.add_a_photo_outlined, color: AppColors.primary),
            SizedBox(height: 4),
            Text('Add', style: TextStyle(fontSize: 12, color: AppColors.textSecondary)),
          ],
        ),
      ),
    );
  }

  @override
  void dispose() {
    _cropTypeController.dispose();
    _nameController.dispose();
    _descController.dispose();
    _priceController.dispose();
    _qtyController.dispose();
    _qtyUnitController.dispose();
    _cityController.dispose();
    _districtController.dispose();
    _provinceController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(backgroundColor: AppColors.background, title: const Text('Create Listing')),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text('Photos (up to $_maxImages, optional)',
                    style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
                const SizedBox(height: 8),
                _buildImagePicker(),
                const SizedBox(height: 16),

                const Text('Category', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
                const SizedBox(height: 8),
                DropdownButtonFormField<String>(
                  initialValue: _category,
                  items: _categories.entries
                      .map((e) => DropdownMenuItem(value: e.key, child: Text(e.value)))
                      .toList(),
                  onChanged: (v) => setState(() => _category = v!),
                ),
                const SizedBox(height: 16),

                const Text('Crop / Item Type', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
                const SizedBox(height: 8),
                TextFormField(
                  controller: _cropTypeController,
                  maxLength: 100,
                  decoration: const InputDecoration(hintText: 'e.g. Wheat'),
                  validator: (v) => InputValidators.requiredText(v, max: 100),
                ),
                const SizedBox(height: 16),

                const Text('Listing Title', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
                const SizedBox(height: 8),
                TextFormField(
                  controller: _nameController,
                  maxLength: 180,
                  decoration: const InputDecoration(hintText: 'e.g. Fresh Wheat'),
                  validator: (v) => InputValidators.requiredText(v, max: 180),
                ),
                const SizedBox(height: 16),

                const Text('Description', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
                const SizedBox(height: 8),
                TextFormField(
                  controller: _descController,
                  maxLength: 5000,
                  maxLines: 3,
                  decoration: const InputDecoration(hintText: 'Describe your product...'),
                  validator: (v) => InputValidators.requiredText(v, max: 5000),
                ),
                const SizedBox(height: 16),

                Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text('Price (PKR)', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
                          const SizedBox(height: 8),
                          TextFormField(
                            controller: _priceController,
                  maxLength: 20,
                            keyboardType: const TextInputType.numberWithOptions(decimal: true),
                            decoration: const InputDecoration(hintText: '3950'),
                            validator: (v) => InputValidators.decimal(v, allowZero: false, wholeDigits: 10),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text('Quantity', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
                          const SizedBox(height: 8),
                          TextFormField(
                            controller: _qtyController,
                  maxLength: 20,
                            keyboardType: const TextInputType.numberWithOptions(decimal: true),
                            decoration: const InputDecoration(hintText: '200'),
                            validator: (v) => InputValidators.decimal(v, allowZero: false, wholeDigits: 10),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),

                const Text('Quantity Unit', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
                const SizedBox(height: 8),
                TextFormField(
                  controller: _qtyUnitController,
                  maxLength: 30,
                  decoration: const InputDecoration(hintText: 'e.g. kg, bags'),
                  validator: (v) => InputValidators.requiredText(v, max: 30),
                ),
                const SizedBox(height: 16),

                const Text('City', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
                const SizedBox(height: 8),
                TextFormField(
                  controller: _cityController,
                  maxLength: 100,
                  decoration: const InputDecoration(hintText: 'e.g. Islamabad'),
                  validator: (v) => InputValidators.requiredText(v, max: 100),
                ),
                const SizedBox(height: 16),

                const Text('District', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
                const SizedBox(height: 8),
                TextFormField(
                  controller: _districtController,
                  maxLength: 100,
                  decoration: const InputDecoration(hintText: 'e.g. Islamabad'),
                  validator: (v) => InputValidators.requiredText(v, max: 100),
                ),
                const SizedBox(height: 16),

                const Text('Province', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
                const SizedBox(height: 8),
                TextFormField(
                  controller: _provinceController,
                  maxLength: 100,
                  decoration: const InputDecoration(hintText: 'e.g. Punjab'),
                  validator: (v) => InputValidators.requiredText(v, max: 100),
                ),
                const SizedBox(height: 28),

                AppButton(
                  label: 'Create Listing',
                  isLoading: _isSaving,
                  onPressed: _submit,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
