import '../../Core/Localization/app_language.dart';
import '../../Core/Validation/input_validators.dart';
import '../../Core/Widgets/pakistan_location_fields.dart';
import 'package:flutter/material.dart';
import '../../Core/Constants/AppColors.dart';
import '../../Core/Widgets/AppButton.dart';
import '../../Core/Network/ProfileService.dart';
import '../../Core/Widgets/profile_avatar.dart';
import 'package:flutter/foundation.dart';
import 'package:image_picker/image_picker.dart';

class EditProfileScreen extends StatefulWidget {
  final Map<String, dynamic> profile;
  const EditProfileScreen({
    super.key,
    required this.profile,
    this.service,
    this.pickPhoto,
  });
  final ProfileService? service;
  final Future<XFile?> Function(ImageSource source)? pickPhoto;

  @override
  State<EditProfileScreen> createState() => _EditProfileScreenState();
}

class _EditProfileScreenState extends State<EditProfileScreen> {
  final _formKey = GlobalKey<FormState>();
  late final _nameController = TextEditingController(
    text: widget.profile['full_name'] ?? '',
  );
  late final _phoneController = TextEditingController(
    text: widget.profile['phone'] ?? '',
  );
  late final _cityController = TextEditingController(
    text: widget.profile['city'] ?? '',
  );
  late final _districtController = TextEditingController(
    text: widget.profile['district'] ?? '',
  );
  late final _provinceController = TextEditingController(
    text: widget.profile['province'] ?? '',
  );
  bool _isSaving = false;
  bool _isPicking = false;
  Uint8List? _photoBytes;
  String? _photoName;
  String? _photoError;

  Future<void> _selectPhoto() async {
    if (_isSaving || _isPicking) return;
    FocusScope.of(context).unfocus();
    final source = await showModalBottomSheet<ImageSource>(
      context: context,
      builder: (sheetContext) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(Icons.photo_library_outlined),
              title: Text(
                context.l10n('Choose from gallery', 'گیلری سے منتخب کریں'),
              ),
              onTap: () => Navigator.pop(sheetContext, ImageSource.gallery),
            ),
            ListTile(
              leading: const Icon(Icons.camera_alt_outlined),
              title: Text(context.l10n('Take a photo', 'تصویر لیں')),
              onTap: () => Navigator.pop(sheetContext, ImageSource.camera),
            ),
          ],
        ),
      ),
    );
    if (source == null || !mounted) return;
    setState(() {
      _isPicking = true;
      _photoError = null;
    });
    try {
      final photo = widget.pickPhoto != null
          ? await widget.pickPhoto!(source)
          : await ImagePicker().pickImage(
              source: source,
              imageQuality: 85,
              maxWidth: 1024,
              maxHeight: 1024,
              requestFullMetadata: false,
              preferredCameraDevice: CameraDevice.front,
            );
      if (photo == null) return;
      final bytes = await photo.readAsBytes();
      ProfileService.validatePhoto(bytes, photo.name);
      if (mounted) {
        setState(() {
          _photoBytes = bytes;
          _photoName = photo.name;
        });
      }
    } catch (error) {
      if (mounted) {
        setState(
          () => _photoError = error is ProfilePhotoException
              ? error.message
              : context.l10n(
                  'Could not open or read the photo. Check permissions and try again.',
                  'تصویر کھولی نہیں جا سکی۔ اجازت چیک کر کے دوبارہ کوشش کریں۔',
                ),
        );
      }
    } finally {
      if (mounted) setState(() => _isPicking = false);
    }
  }

  Future<void> _save() async {
    if (_isSaving || _isPicking) return;
    if (!_formKey.currentState!.validate()) return;
    setState(() => _isSaving = true);
    try {
      await (widget.service ?? ProfileService()).updateProfile(
        {
          'full_name': _nameController.text.trim(),
          'phone': InputValidators.normalizePakistaniMobile(
            _phoneController.text,
          ),
          'country': 'Pakistan',
          'city': _cityController.text.trim(),
          'district': _districtController.text.trim(),
          'province': _provinceController.text.trim(),
        },
        photoBytes: _photoBytes,
        photoName: _photoName,
      );
      if (!mounted) return;
      Navigator.of(context).pop(true);
    } catch (e) {
      if (!mounted) return;
      setState(() => _isSaving = false);
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(InputValidators.apiError(e))));
    }
  }

  @override
  void dispose() {
    _nameController.dispose();
    _phoneController.dispose();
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
        title: Text(context.l10n('Edit Profile', 'پروفائل میں ترمیم کریں')),
      ),
      body: Padding(
        padding: const EdgeInsets.all(20),
        child: Form(
          key: _formKey,
          autovalidateMode: AutovalidateMode.onUserInteraction,
          child: ListView(
            children: [
              Center(
                child: Column(
                  children: [
                    InkWell(
                      onTap: _isSaving || _isPicking ? null : _selectPhoto,
                      borderRadius: BorderRadius.circular(48),
                      child: ProfileAvatar(
                        imageUrl: widget.profile['profile_image'] as String?,
                        bytes: _photoBytes,
                      ),
                    ),
                    TextButton.icon(
                      onPressed: _isSaving || _isPicking ? null : _selectPhoto,
                      icon: const Icon(Icons.add_a_photo_outlined),
                      label: Text(
                        context.l10n(
                          'Add / change photo',
                          'تصویر شامل یا تبدیل کریں',
                        ),
                      ),
                    ),
                    if (_isPicking) const CircularProgressIndicator(),
                    if (_photoBytes != null)
                      TextButton(
                        onPressed: _isSaving
                            ? null
                            : () => setState(() {
                                _photoBytes = null;
                                _photoName = null;
                              }),
                        child: Text(
                          context.l10n(
                            'Cancel photo change',
                            'تصویر کی تبدیلی منسوخ کریں',
                          ),
                        ),
                      ),
                    if (_photoError != null)
                      Text(
                        _photoError!,
                        style: const TextStyle(color: AppColors.error),
                      ),
                    Text(
                      context.l10n(
                        'JPEG, PNG or WebP · up to 5 MB',
                        'JPEG، PNG یا WebP · زیادہ سے زیادہ 5 MB',
                      ),
                      style: const TextStyle(
                        fontSize: 12,
                        color: AppColors.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 20),
              _field(context.l10n('Full Name', 'پورا نام'), _nameController),
              _field(context.l10n('Phone', 'فون نمبر'), _phoneController),
              PakistanLocationFields(
                province: _provinceController,
                district: _districtController,
                city: _cityController,
                enabled: !_isSaving,
              ),
              const SizedBox(height: 20),
              AppButton(
                label: context.l10n('Save Changes', 'تبدیلیاں محفوظ کریں'),
                isLoading: _isSaving,
                onPressed: _isPicking ? null : _save,
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _field(String label, TextEditingController controller) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
          ),
          const SizedBox(height: 6),
          TextFormField(
            controller: controller,
            maxLength: controller == _nameController
                ? 50
                : (controller == _phoneController ? 30 : 100),
            inputFormatters: controller == _nameController
                ? [InputValidators.fullNameInputFormatter]
                : const [],
            keyboardType: controller == _phoneController
                ? TextInputType.phone
                : TextInputType.text,
            validator: controller == _nameController
                ? (value) => InputValidators.fullName(value)
                : controller == _phoneController
                ? (value) => InputValidators.phone(value)
                : (value) => InputValidators.optionalText(value, max: 100),
          ),
        ],
      ),
    );
  }
}
