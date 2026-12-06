import '../../Core/Localization/app_language.dart';
import '../../Core/Localization/app_strings.dart';
import '../../Core/Validation/input_validators.dart';
import '../../Core/Widgets/pakistan_location_fields.dart';
import 'dart:typed_data';
import 'package:flutter/material.dart';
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
  bool _isPicking = false;

  final _picker = ImagePicker();
  final List<XFile> _images = [];

  final _categories = const {
    'CROP': 'Crops',
    'SEED': 'Seeds',
    'FERTILIZER': 'Fertilizers',
  };

  Future<void> _showImageSourceSheet() async {
    if (_isSaving || _isPicking || _images.length >= _maxImages) return;
    setState(() => _isPicking = true);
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
              title: Text(context.l10n('Take Photo', 'تصویر لیں')),
              onTap: () => Navigator.of(sheetContext).pop(ImageSource.camera),
            ),
            ListTile(
              leading: const Icon(Icons.photo_library, color: AppColors.primary),
              title: Text(context.l10n('Choose from Gallery', 'گیلری سے منتخب کریں')),
              onTap: () => Navigator.of(sheetContext).pop(ImageSource.gallery),
            ),
            const SizedBox(height: 8),
          ],
        ),
      ),
    );

    if (!mounted) return;
    if (source == null) { setState(() => _isPicking = false); return; }

    try {
    if (source == ImageSource.camera) {
      final picked = await _picker.pickImage(source: ImageSource.camera, imageQuality: 85);
      if (picked != null && mounted && _images.length < _maxImages) {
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
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              context.l10n(
                'Could not select photos. Check permissions and retry.',
                'تصاویر منتخب نہیں ہو سکیں۔ اجازتیں چیک کریں اور دوبارہ کوشش کریں۔',
              ),
            ),
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _isPicking = false);
    }
  }

  void _removeImage(int index) {
    if (_isSaving || _isPicking) return;
    setState(() => _images.removeAt(index));
  }

  Future<void> _submit() async {
    if (_isSaving || _isPicking || !_formKey.currentState!.validate()) return;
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
        } catch (_) {
          if (mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text(
                  context.l10n(
                    'Listing created, but photos failed to upload. You can add them later.',
                    'اشتہار بن گیا، لیکن تصاویر اپ لوڈ نہیں ہو سکیں۔ آپ انہیں بعد میں شامل کر سکتے ہیں۔',
                  ),
                ),
              ),
            );
          }
        }
      }

      if (!mounted) return;
      Navigator.of(context).pop(true);
    } catch (e) {
      if (!mounted) return;
      setState(() => _isSaving = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(InputValidators.apiError(e))),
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
            child: SizedBox(
              width: 90, height: 90,
              child: FutureBuilder<Uint8List>(
                future: _images[index].readAsBytes(),
                builder: (context, snapshot) {
                  if (snapshot.hasError) return const Icon(Icons.broken_image_outlined);
                  if (!snapshot.hasData) return const Center(child: CircularProgressIndicator());
                  return Image.memory(snapshot.data!, width: 90, height: 90, fit: BoxFit.cover);
                },
              ),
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
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(Icons.add_a_photo_outlined, color: AppColors.primary),
            const SizedBox(height: 4),
            Text(
              context.l10n('Add', 'شامل کریں'),
              style: const TextStyle(fontSize: 12, color: AppColors.textSecondary),
            ),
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
      appBar: AppBar(
        backgroundColor: AppColors.background,
        title: Text(context.l10n('Create Listing', 'نیا اشتہار بنائیں')),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: Form(
            key: _formKey,
      autovalidateMode: AutovalidateMode.onUserInteraction,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  context.l10n(
                    'Photos (up to $_maxImages, optional)',
                    'تصاویر (زیادہ سے زیادہ $_maxImages، اختیاری)',
                  ),
                  style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
                ),
                const SizedBox(height: 8),
                _buildImagePicker(),
                const SizedBox(height: 16),

                Text(
                  context.l10n('Category', 'زمرہ'),
                  style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
                ),
                const SizedBox(height: 8),
                DropdownButtonFormField<String>(
                  initialValue: _category,
                  items: _categories.keys
                      .map(
                        (key) => DropdownMenuItem(
                          value: key,
                          child: Text(AppStrings.category(key, isUrdu: context.isUrdu)),
                        ),
                      )
                      .toList(),
                  onChanged: (v) => setState(() => _category = v!),
                ),
                const SizedBox(height: 16),

                Text(
                  context.l10n('Crop / Item Type', 'فصل / چیز کی قسم'),
                  style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
                ),
                const SizedBox(height: 8),
                TextFormField(
                  controller: _cropTypeController,
                  maxLength: 100,
                  decoration: InputDecoration(
                    hintText: context.l10n('e.g. Wheat', 'مثلاً گندم'),
                  ),
                  validator: (v) => InputValidators.requiredText(v, max: 100),
                ),
                const SizedBox(height: 16),

                Text(
                  context.l10n('Listing Title', 'اشتہار کا عنوان'),
                  style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
                ),
                const SizedBox(height: 8),
                TextFormField(
                  controller: _nameController,
                  maxLength: 180,
                  decoration: InputDecoration(
                    hintText: context.l10n('e.g. Fresh Wheat', 'مثلاً تازہ گندم'),
                  ),
                  validator: (v) => InputValidators.requiredText(v, max: 180),
                ),
                const SizedBox(height: 16),

                Text(
                  context.l10n('Description', 'تفصیل'),
                  style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
                ),
                const SizedBox(height: 8),
                TextFormField(
                  controller: _descController,
                  maxLength: 5000,
                  maxLines: 3,
                  decoration: InputDecoration(
                    hintText: context.l10n('Describe your product...', 'اپنی مصنوعات کی تفصیل لکھیں...'),
                  ),
                  validator: (v) => InputValidators.requiredText(v, max: 5000),
                ),
                const SizedBox(height: 16),

                Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            context.l10n('Price (PKR)', 'قیمت (روپے)'),
                            style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
                          ),
                          const SizedBox(height: 8),
                          TextFormField(
                            controller: _priceController,
                  maxLength: 20,
                            keyboardType: const TextInputType.numberWithOptions(decimal: true),
                            decoration: const InputDecoration(hintText: '3950'),
                            validator: (v) => InputValidators.decimal(v, max: 100000000),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            context.l10n('Quantity', 'مقدار'),
                            style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
                          ),
                          const SizedBox(height: 8),
                          TextFormField(
                            controller: _qtyController,
                  maxLength: 20,
                            keyboardType: const TextInputType.numberWithOptions(decimal: true),
                            decoration: const InputDecoration(hintText: '200'),
                            validator: (v) => InputValidators.decimal(v, max: 100000000),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),

                Text(
                  context.l10n('Quantity Unit', 'مقدار کی اکائی'),
                  style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
                ),
                const SizedBox(height: 8),
                TextFormField(
                  controller: _qtyUnitController,
                  maxLength: 30,
                  decoration: InputDecoration(
                    hintText: context.l10n('e.g. kg, bags', 'مثلاً کلوگرام، بوری'),
                  ),
                  validator: (v) => InputValidators.requiredText(v, max: 30),
                ),
                const SizedBox(height: 16),

                PakistanLocationFields(province: _provinceController, district: _districtController, city: _cityController, enabled: !_isSaving),
                const SizedBox(height: 28),

                AppButton(
                  label: context.l10n('Create Listing', 'اشتہار بنائیں'),
                  isLoading: _isSaving,
                  onPressed: _isPicking ? null : _submit,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
