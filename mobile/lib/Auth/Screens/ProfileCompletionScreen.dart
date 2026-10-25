import 'package:flutter/material.dart';
import '../../Core/Validation/input_validators.dart';
import '../../Core/Constants/AppColors.dart';
import '../../Core/Widgets/AppButton.dart';
import '../../Core/Routing/RouteNames.dart';
import '../../Core/Network/ProfileService.dart';
import 'package:dio/dio.dart';
import '../../Core/Network/DeviceTokenService.dart';

class ProfileCompletionScreen extends StatefulWidget {
  final String role; // 'farmer' or 'buyer'
  final String? fullName;
  final String? phone;

  const ProfileCompletionScreen({
    super.key,
    required this.role,
    this.fullName,
    this.phone,
  });

  @override
  State<ProfileCompletionScreen> createState() =>
      _ProfileCompletionScreenState();
}

class _ProfileCompletionScreenState extends State<ProfileCompletionScreen> {
  final _formKey = GlobalKey<FormState>();
  bool _isSaving = false;

  // Naye controllers — jab fullName/phone Login se null aayen, ye khud user se lenge
  late final _fullNameController = TextEditingController(
    text: widget.fullName ?? '',
  );
  late final _phoneNumberController = TextEditingController(
    text: widget.phone ?? '',
  );

  // Farmer fields
  final _farmNameController = TextEditingController();
  final _farmSizeController = TextEditingController();
  final _cropsController = TextEditingController();

  // Buyer fields
  final _businessNameController = TextEditingController();
  final _contactController = TextEditingController();

  String? _province;

  final _provinces = const ['Punjab', 'Sindh', 'KPK', 'Balochistan'];
  final _districtController = TextEditingController();
  final _cityController = TextEditingController();

  @override
  void dispose() {
    _fullNameController.dispose();
    _phoneNumberController.dispose();
    _farmNameController.dispose();
    _farmSizeController.dispose();
    _cropsController.dispose();
    _businessNameController.dispose();
    _contactController.dispose();
    _districtController.dispose();
    _cityController.dispose();
    super.dispose();
  }

  void _handleSave() async {
    if (_formKey.currentState!.validate()) {
      setState(() => _isSaving = true);
      try {
        await ProfileService().onboard(
          fullName: _fullNameController.text.trim(),
          role: widget.role,
          phone:
              (widget.role == 'farmer'
                      ? _phoneNumberController
                      : _contactController)
                  .text
                  .trim(),
          city: _cityController.text.trim(),
          district: _districtController.text.trim(),
          province: _province ?? '',
        );
        await PushTokenService().syncToken();
        if (!mounted) return;
        setState(() => _isSaving = false);
        Navigator.of(context).pushNamedAndRemoveUntil(
          widget.role == 'buyer' ? RouteNames.buyerHome : RouteNames.dashboard,
          (_) => false,
        );
      } on DioException catch (e) {
        if (!mounted) return;
        setState(() => _isSaving = false);
        final message = switch (e.type) {
          DioExceptionType.connectionTimeout ||
          DioExceptionType.connectionError =>
            'Cannot connect to the RoshanKhet server. Make sure the backend is running and try again.',
          DioExceptionType.receiveTimeout || DioExceptionType.sendTimeout =>
            'The server took too long to respond. Please try again.',
          _ => _apiErrorMessage(e),
        };
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(message)));
      }
    }
  }

  String _apiErrorMessage(DioException error) {
    final data = error.response?.data;
    if (data is Map) {
      final apiError = data['error'];
      if (apiError is Map && apiError['message'] != null) {
        return apiError['message'].toString();
      }
      final details = data.values
          .expand((value) => value is List ? value : [value])
          .join('\n');
      if (details.isNotEmpty) return details;
    }
    return 'Could not save your profile. Please try again.';
  }

  @override
  Widget build(BuildContext context) {
    final isFarmer = widget.role == 'farmer';
    final needsFullName = widget.fullName == null || widget.fullName!.isEmpty;
    final needsPhone =
        isFarmer && (widget.phone == null || widget.phone!.isEmpty);

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.background,
        title: const Text('Complete Your Profile'),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Center(
                  child: Stack(
                    children: [
                      const CircleAvatar(
                        radius: 48,
                        backgroundColor: AppColors.primaryLight,
                        child: Icon(
                          Icons.person,
                          size: 48,
                          color: AppColors.primary,
                        ),
                      ),
                      Positioned(
                        bottom: 0,
                        right: 0,
                        child: Container(
                          padding: const EdgeInsets.all(6),
                          decoration: const BoxDecoration(
                            color: AppColors.accent,
                            shape: BoxShape.circle,
                          ),
                          child: const Icon(
                            Icons.camera_alt,
                            size: 16,
                            color: Colors.white,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 28),

                // Sirf tab dikhega jab Login flow se aaya ho (fullName missing)
                if (needsFullName) ...[
                  _label('Full Name'),
                  TextFormField(
                    controller: _fullNameController,
                    maxLength: 150,
                    decoration: const InputDecoration(
                      hintText: 'Enter your full name',
                    ),
                    validator: (v) => InputValidators.requiredText(v, max: 150),
                  ),
                  const SizedBox(height: 16),
                ],

                // Sirf tab dikhega jab Login flow se aaya ho (phone missing)
                if (needsPhone) ...[
                  _label('Phone Number'),
                  TextFormField(
                    controller: _phoneNumberController,
                    maxLength: 25,
                    keyboardType: TextInputType.phone,
                    decoration: const InputDecoration(
                      hintText: '+92 3XX XXXXXXX',
                    ),
                    validator: (v) =>
                        InputValidators.phone(v, pakistaniMobileOnly: true),
                  ),
                  const SizedBox(height: 16),
                ],

                if (isFarmer) ...[
                  _label('Farm Name'),
                  TextFormField(
                    controller: _farmNameController,
                    maxLength: 150,
                    decoration: const InputDecoration(
                      hintText: 'e.g. Green Valley Farm',
                    ),
                    validator: (v) => InputValidators.requiredText(v, max: 150),
                  ),
                  const SizedBox(height: 16),
                ] else ...[
                  _label('Business Name'),
                  TextFormField(
                    controller: _businessNameController,
                    maxLength: 150,
                    decoration: const InputDecoration(
                      hintText: 'e.g. Ahmed Traders',
                    ),
                    validator: (v) => InputValidators.requiredText(v, max: 150),
                  ),
                  const SizedBox(height: 16),
                ],

                _label('Province'),
                DropdownButtonFormField<String>(
                  initialValue: _province,
                  items: _provinces
                      .map((p) => DropdownMenuItem(value: p, child: Text(p)))
                      .toList(),
                  onChanged: (v) => setState(() => _province = v),
                  decoration: const InputDecoration(
                    hintText: 'Select province',
                  ),
                  validator: (v) => v == null ? 'Required' : null,
                ),
                const SizedBox(height: 16),

                _label('City'),
                TextFormField(
                  controller: _cityController,
                  maxLength: 100,
                  decoration: const InputDecoration(hintText: 'e.g. Islamabad'),
                  validator: (v) => InputValidators.requiredText(v, max: 100),
                ),
                const SizedBox(height: 16),

                _label('District'),
                TextFormField(
                  controller: _districtController,
                  maxLength: 100,
                  decoration: const InputDecoration(hintText: 'e.g. Islamabad'),
                  validator: (v) => InputValidators.requiredText(v, max: 100),
                ),
                const SizedBox(height: 16),

                if (isFarmer) ...[
                  _label('Farm Size (acres)'),
                  TextFormField(
                    controller: _farmSizeController,
                    maxLength: 13,
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(hintText: 'e.g. 5'),
                    validator: (value) => value == null || value.trim().isEmpty
                        ? null
                        : InputValidators.decimal(value),
                  ),
                  const SizedBox(height: 16),
                  _label('Main Crops'),
                  TextFormField(
                    controller: _cropsController,
                    maxLength: 500,
                    decoration: const InputDecoration(
                      hintText: 'e.g. Wheat, Cotton',
                    ),
                  ),
                ] else ...[
                  _label('Contact Number'),
                  TextFormField(
                    controller: _contactController,
                    maxLength: 25,
                    keyboardType: TextInputType.phone,
                    decoration: const InputDecoration(
                      hintText: '+92 3XX XXXXXXX',
                    ),
                    validator: (v) =>
                        InputValidators.phone(v, pakistaniMobileOnly: true),
                  ),
                ],

                const SizedBox(height: 28),
                AppButton(
                  label: 'Save & Continue',
                  onPressed: _handleSave,
                  isLoading: _isSaving,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _label(String text) => Padding(
    padding: const EdgeInsets.only(bottom: 6),
    child: Text(
      text,
      style: const TextStyle(
        fontSize: 13,
        fontWeight: FontWeight.w600,
        color: AppColors.textPrimary,
      ),
    ),
  );
}
