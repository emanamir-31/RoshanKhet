import '../../Core/Localization/app_language.dart';
import '../../Core/Validation/input_validators.dart';
import '../../Core/Widgets/pakistan_location_fields.dart';
import 'package:flutter/material.dart';
import '../../Core/Constants/AppColors.dart';
import '../../Core/Widgets/AppButton.dart';
import '../../Core/Network/ProfileService.dart';

class EditProfileScreen extends StatefulWidget {
  final Map<String, dynamic> profile;
  const EditProfileScreen({super.key, required this.profile});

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

  Future<void> _save() async {
    if (_isSaving) return;
    if (!_formKey.currentState!.validate()) return;
    setState(() => _isSaving = true);
    try {
      await ProfileService().updateProfile({
        'full_name': _nameController.text.trim(),
        'phone': InputValidators.normalizePakistaniMobile(_phoneController.text),
        'country': 'Pakistan',
        'city': _cityController.text.trim(),
        'district': _districtController.text.trim(),
        'province': _provinceController.text.trim(),
      });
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
              _field(context.l10n('Full Name', 'پورا نام'), _nameController),
              _field(context.l10n('Phone', 'فون نمبر'), _phoneController),
              PakistanLocationFields(province: _provinceController, district: _districtController, city: _cityController, enabled: !_isSaving),
              const SizedBox(height: 20),
              AppButton(
                label: context.l10n('Save Changes', 'تبدیلیاں محفوظ کریں'),
                isLoading: _isSaving,
                onPressed: _save,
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
                ? 150
                : (controller == _phoneController ? 30 : 100),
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
