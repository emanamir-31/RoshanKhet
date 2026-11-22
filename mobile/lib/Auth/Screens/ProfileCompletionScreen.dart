import 'package:flutter/material.dart';
import '../../Core/Constants/AppColors.dart';
import '../../Core/Widgets/AppButton.dart';
import '../../Core/Routing/RouteNames.dart';
import '../../Core/Network/ProfileService.dart';
import '../../Core/Network/FarmService.dart';
import '../../Core/Network/DeviceTokenService.dart';
import '../../Core/Validation/input_validators.dart';
import '../../Core/Widgets/pakistan_location_fields.dart';

class ProfileCompletionScreen extends StatefulWidget {
  final String role;
  final String? fullName;
  final String? phone;
  const ProfileCompletionScreen({super.key, required this.role, this.fullName, this.phone});
  @override
  State<ProfileCompletionScreen> createState() => _ProfileCompletionScreenState();
}

class _ProfileCompletionScreenState extends State<ProfileCompletionScreen> {
  final _formKey = GlobalKey<FormState>();
  late final _name = TextEditingController(text: widget.fullName ?? '');
  late final _phone = TextEditingController(text: widget.phone ?? '');
  final _province = TextEditingController();
  final _district = TextEditingController();
  final _city = TextEditingController();
  final _farmName = TextEditingController();
  final _farmSize = TextEditingController();
  late String? _role = ['farmer', 'buyer'].contains(widget.role.toLowerCase())
      ? widget.role.toLowerCase() : null;
  bool _isSaving = false;
  bool _profileSaved = false;
  bool _farmSaved = false;

  @override
  void dispose() {
    for (final controller in [_name, _phone, _province, _district, _city, _farmName, _farmSize]) {
      controller.dispose();
    }
    super.dispose();
  }

  Future<void> _handleSave() async {
    if (_isSaving || !_formKey.currentState!.validate()) return;
    setState(() => _isSaving = true);
    try {
      if (!_profileSaved) {
        await ProfileService().onboard(
          fullName: _name.text.trim(), role: _role!,
          phone: InputValidators.normalizePakistaniMobile(_phone.text)!,
          city: _city.text.trim(), district: _district.text,
          province: _province.text, country: 'Pakistan',
        );
        _profileSaved = true;
      }
      if (_role == 'farmer' && _farmSize.text.trim().isNotEmpty && !_farmSaved) {
        await FarmService().createFarm(
          name: _farmName.text.trim(), area: _farmSize.text.trim(), areaUnit: 'ACRE',
          city: _city.text.trim(), district: _district.text, province: _province.text,
        );
        _farmSaved = true;
      }
      // Registration may have run before Django onboarding existed; retry now.
      try {
        await PushTokenService().syncToken().timeout(const Duration(seconds: 5));
      } catch (_) { /* Optional notification setup must not block onboarding. */ }
      if (!mounted) return;
      Navigator.of(context).pushNamedAndRemoveUntil(
        _role == 'buyer' ? RouteNames.buyerHome : RouteNames.dashboard, (_) => false,
      );
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(InputValidators.apiError(error))));
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: AppColors.background,
    appBar: AppBar(backgroundColor: AppColors.background, title: const Text('Complete Your Profile')),
    body: SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Form(
          key: _formKey,
          autovalidateMode: AutovalidateMode.onUserInteraction,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Center(child: Stack(children: [
                const CircleAvatar(
                  radius: 48, backgroundColor: AppColors.primaryLight,
                  child: Icon(Icons.person, size: 48, color: AppColors.primary),
                ),
                Positioned(bottom: 0, right: 0, child: Tooltip(
                  message: 'Profile photos are not available yet',
                  child: Container(
                    padding: const EdgeInsets.all(6),
                    decoration: const BoxDecoration(color: AppColors.accent, shape: BoxShape.circle),
                    child: const Icon(Icons.camera_alt, size: 16, color: Colors.white),
                  ),
                )),
              ])),
              const SizedBox(height: 28),
              DropdownButtonFormField<String>(
                initialValue: _role,
                decoration: const InputDecoration(labelText: 'Role'),
                items: const [
                  DropdownMenuItem(value: 'farmer', child: Text('Farmer')),
                  DropdownMenuItem(value: 'buyer', child: Text('Buyer')),
                ],
                validator: (value) => value == null ? 'Select your role' : null,
                onChanged: _isSaving || _profileSaved ? null : (value) => setState(() => _role = value),
              ),
              const SizedBox(height: 16),
              if (widget.fullName == null || InputValidators.fullName(widget.fullName) != null) ...[
                TextFormField(
                  controller: _name, enabled: !_isSaving && !_profileSaved, maxLength: 50,
                  textInputAction: TextInputAction.next,
                  textCapitalization: TextCapitalization.words,
                  decoration: const InputDecoration(labelText: 'Full Name'),
                  validator: InputValidators.fullName,
                ),
                const SizedBox(height: 16),
              ],
              if (widget.phone == null || InputValidators.phone(widget.phone) != null) ...[
                TextFormField(
                  controller: _phone, enabled: !_isSaving && !_profileSaved, maxLength: 13,
                  keyboardType: TextInputType.phone, textInputAction: TextInputAction.next,
                  decoration: const InputDecoration(labelText: 'Phone Number', hintText: '03XXXXXXXXX'),
                  validator: InputValidators.phone,
                ),
                const SizedBox(height: 16),
              ],
              if (_role == 'farmer') ...[
                TextFormField(
                  controller: _farmName, enabled: !_isSaving, maxLength: 150,
                  textInputAction: TextInputAction.next,
                  decoration: const InputDecoration(labelText: 'Farm Name (optional)'),
                  validator: (value) => _farmSize.text.trim().isNotEmpty
                      ? InputValidators.requiredText(value, max: 150)
                      : InputValidators.optionalText(value, max: 150),
                ),
                const SizedBox(height: 16),
              ] else if (_role == 'buyer') ...[
                const TextField(
                  enabled: false,
                  decoration: InputDecoration(labelText: 'Business Name', hintText: 'Not available yet'),
                ),
                const SizedBox(height: 16),
              ],
              PakistanLocationFields(
                province: _province, district: _district, city: _city,
                enabled: !_isSaving && !_profileSaved,
              ),
              if (_role == 'farmer') ...[
                TextFormField(
                  controller: _farmSize, enabled: !_isSaving, maxLength: 10,
                  keyboardType: const TextInputType.numberWithOptions(decimal: true),
                  textInputAction: TextInputAction.done,
                  decoration: const InputDecoration(labelText: 'Farm Size (acres, optional)'),
                  validator: (value) => (value?.trim().isEmpty ?? true) && _farmName.text.trim().isEmpty
                      ? null : InputValidators.decimal(value, max: 1000000),
                ),
                const SizedBox(height: 16),
                const TextField(
                  enabled: false,
                  decoration: InputDecoration(labelText: 'Main Crops', hintText: 'Not available yet'),
                ),
              ],
              const SizedBox(height: 28),
              AppButton(label: 'Save & Continue', onPressed: _handleSave, isLoading: _isSaving),
            ],
          ),
        ),
      ),
    ),
  );
}
