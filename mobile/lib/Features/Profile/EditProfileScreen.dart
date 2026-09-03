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
  late final _nameController = TextEditingController(text: widget.profile['full_name'] ?? '');
  late final _phoneController = TextEditingController(text: widget.profile['phone'] ?? '');
  late final _cityController = TextEditingController(text: widget.profile['city'] ?? '');
  late final _districtController = TextEditingController(text: widget.profile['district'] ?? '');
  late final _provinceController = TextEditingController(text: widget.profile['province'] ?? '');
  bool _isSaving = false;

  Future<void> _save() async {
    setState(() => _isSaving = true);
    try {
      await ProfileService().updateProfile({
        'full_name': _nameController.text,
        'phone': _phoneController.text,
        'city': _cityController.text,
        'district': _districtController.text,
        'province': _provinceController.text,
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
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(backgroundColor: AppColors.background, title: const Text('Edit Profile')),
      body: Padding(
        padding: const EdgeInsets.all(20),
        child: ListView(
          children: [
            _field('Full Name', _nameController),
            _field('Phone', _phoneController),
            _field('City', _cityController),
            _field('District', _districtController),
            _field('Province', _provinceController),
            const SizedBox(height: 20),
            AppButton(label: 'Save Changes', isLoading: _isSaving, onPressed: _save),
          ],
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
          Text(label, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
          const SizedBox(height: 6),
          TextField(controller: controller),
        ],
      ),
    );
  }
}