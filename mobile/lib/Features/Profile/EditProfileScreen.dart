import '../../Core/Validation/input_validators.dart';
import 'package:flutter/material.dart';
import 'package:dio/dio.dart';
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
        'phone': _phoneController.text.trim(),
        'city': _cityController.text.trim(),
        'district': _districtController.text.trim(),
        'province': _provinceController.text.trim(),
      });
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
        title: const Text('Edit Profile'),
      ),
      body: Padding(
        padding: const EdgeInsets.all(20),
        child: Form(
          key: _formKey,
          child: ListView(
            children: [
              _field('Full Name', _nameController),
              _field('Phone', _phoneController),
              _field('City', _cityController),
              _field('District', _districtController),
              _field('Province', _provinceController),
              const SizedBox(height: 20),
              AppButton(
                label: 'Save Changes',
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
                ? (value) => InputValidators.requiredText(value, max: 150)
                : controller == _phoneController
                ? (value) => InputValidators.phone(value, required: false)
                : (value) => InputValidators.optionalText(value, max: 100),
          ),
        ],
      ),
    );
  }
}
