import 'package:flutter/material.dart';
import '../../Core/Constants/AppColors.dart';
import '../../Core/Localization/app_language.dart';
import '../../Core/Localization/app_strings.dart';
import '../../Core/Localization/language_toggle_button.dart';
import '../../Core/Widgets/AppButton.dart';
import '../../Core/Routing/RouteNames.dart';
import '../../Core/Network/ProfileService.dart';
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
      var roleToContinue = _role!;
      if (!_profileSaved) {
        final savedProfile = await ProfileService().onboard(
          fullName: _name.text.trim(), role: _role!,
          phone: InputValidators.normalizePakistaniMobile(_phone.text)!,
          city: _city.text.trim(), district: _district.text,
          province: _province.text, country: 'Pakistan',
          farmName: _farmName.text,
          farmSize: _farmSize.text,
        );
        _profileSaved = true;
        final savedRole = (savedProfile['role'] as String?)?.toLowerCase();
        if (savedRole != null && savedRole.isNotEmpty) {
          roleToContinue = savedRole;
          if (roleToContinue != _role) {
            if (roleToContinue == 'farmer' || roleToContinue == 'buyer') {
              setState(() => _role = roleToContinue);
            }
            await showDialog<void>(
              context: context,
              builder: (context) => AlertDialog(
                title: Text(context.l10n('Using your existing account role', 'آپ کے موجودہ اکاؤنٹ کا کردار استعمال ہو رہا ہے')),
                content: Text(
                  context.l10n(
                    'This account is registered as ${roleToContinue[0].toUpperCase()}${roleToContinue.substring(1)}. Your existing role is kept, so we’ll continue to the matching home screen.',
                    'یہ اکاؤنٹ بطور ${AppStrings.role(roleToContinue, isUrdu: true)} رجسٹرڈ ہے۔ آپ کا موجودہ کردار برقرار رکھا گیا ہے، اس لیے ہم متعلقہ ہوم اسکرین پر جائیں گے۔',
                  ),
                ),
                actions: [
                  TextButton(
                    onPressed: () => Navigator.of(context).pop(),
                    child: Text(context.l10n('Continue', 'جاری رکھیں')),
                  ),
                ],
              ),
            );
          }
        }
      }
      // Registration may have run before Django onboarding existed; retry now.
      try {
        await PushTokenService().syncToken().timeout(const Duration(seconds: 5));
      } catch (_) { /* Optional notification setup must not block onboarding. */ }
      if (!mounted) return;
      Navigator.of(context).pushNamedAndRemoveUntil(
        roleToContinue == 'buyer' ? RouteNames.buyerHome : RouteNames.dashboard, (_) => false,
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
    appBar: AppBar(
      backgroundColor: AppColors.background,
      title: Text(context.l10n('Complete Your Profile', 'اپنی پروفائل مکمل کریں')),
      actions: const [
        Padding(
          padding: EdgeInsetsDirectional.only(end: 12),
          child: Center(child: LanguageToggleButton(compact: true)),
        ),
      ],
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
              Center(child: Stack(children: [
                const CircleAvatar(
                  radius: 48, backgroundColor: AppColors.primaryLight,
                  child: Icon(Icons.person, size: 48, color: AppColors.primary),
                ),
                Positioned(bottom: 0, right: 0, child: Tooltip(
                  message: context.l10n('Profile photos are not available yet', 'پروفائل تصاویر ابھی دستیاب نہیں ہیں'),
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
                decoration: InputDecoration(labelText: context.l10n('Role', 'کردار')),
                items: [
                  DropdownMenuItem(value: 'farmer', child: Text(context.l10n('Farmer', 'کسان'))),
                  DropdownMenuItem(value: 'buyer', child: Text(context.l10n('Buyer', 'خریدار'))),
                ],
                validator: (value) => value == null ? context.l10n('Select your role', 'اپنا کردار منتخب کریں') : null,
                onChanged: _isSaving || _profileSaved ? null : (value) => setState(() => _role = value),
              ),
              const SizedBox(height: 16),
              if (widget.fullName == null || InputValidators.fullName(widget.fullName) != null) ...[
                TextFormField(
                  controller: _name, enabled: !_isSaving && !_profileSaved, maxLength: 50,
                  inputFormatters: [InputValidators.fullNameInputFormatter],
                  textInputAction: TextInputAction.next,
                  textCapitalization: TextCapitalization.words,
                  decoration: InputDecoration(labelText: context.l10n('Full Name', 'پورا نام')),
                  validator: InputValidators.fullName,
                ),
                const SizedBox(height: 16),
              ],
              if (widget.phone == null || InputValidators.phone(widget.phone) != null) ...[
                TextFormField(
                  controller: _phone, enabled: !_isSaving && !_profileSaved, maxLength: 25,
                  keyboardType: TextInputType.phone, textInputAction: TextInputAction.next,
                  decoration: InputDecoration(labelText: context.l10n('Phone Number', 'فون نمبر'), hintText: '03XXXXXXXXX'),
                  validator: InputValidators.phone,
                ),
                const SizedBox(height: 16),
              ],
              if (_role == 'farmer') ...[
                TextFormField(
                  controller: _farmName, enabled: !_isSaving, maxLength: 150,
                  textInputAction: TextInputAction.next,
                  decoration: InputDecoration(labelText: context.l10n('Farm Name (optional)', 'فارم کا نام (اختیاری)')),
                  validator: (value) => _farmSize.text.trim().isNotEmpty
                      ? InputValidators.requiredText(value, max: 150)
                      : InputValidators.optionalText(value, max: 150),
                ),
                const SizedBox(height: 16),
              ] else if (_role == 'buyer') ...[
                TextField(
                  enabled: false,
                  decoration: InputDecoration(
                    labelText: context.l10n('Business Name', 'کاروبار کا نام'),
                    hintText: context.l10n('Not available yet', 'ابھی دستیاب نہیں'),
                  ),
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
                  decoration: InputDecoration(labelText: context.l10n('Farm Size (acres, optional)', 'فارم کا رقبہ (ایکڑ، اختیاری)')),
                  validator: (value) => (value?.trim().isEmpty ?? true) && _farmName.text.trim().isEmpty
                      ? null : InputValidators.decimal(value, max: 1000000),
                ),
                const SizedBox(height: 16),
                TextField(
                  enabled: false,
                  decoration: InputDecoration(
                    labelText: context.l10n('Main Crops', 'اہم فصلیں'),
                    hintText: context.l10n('Not available yet', 'ابھی دستیاب نہیں'),
                  ),
                ),
              ],
              const SizedBox(height: 28),
              AppButton(label: context.l10n('Save & Continue', 'محفوظ کریں اور جاری رکھیں'), onPressed: _handleSave, isLoading: _isSaving),
            ],
          ),
        ),
      ),
    ),
  );
}
