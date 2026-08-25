import 'package:flutter/material.dart';
import '../../Core/Constants/AppColors.dart';
import '../../Core/Widgets/AppButton.dart';
import '../../Core/Routing/RouteNames.dart';


class ProfileCompletionScreen extends StatefulWidget {
  final String role; // 'farmer' or 'buyer'
  const ProfileCompletionScreen({super.key, required this.role});

  @override
  State<ProfileCompletionScreen> createState() =>
      _ProfileCompletionScreenState();
}

class _ProfileCompletionScreenState extends State<ProfileCompletionScreen> {
  final _formKey = GlobalKey<FormState>();
  bool _isSaving = false;

  // Farmer fields
  final _farmNameController = TextEditingController();
  final _farmSizeController = TextEditingController();
  final _cropsController = TextEditingController();

  // Buyer fields
  final _businessNameController = TextEditingController();
  final _contactController = TextEditingController();

  String? _province;

  final _provinces = const ['Punjab', 'Sindh', 'KPK', 'Balochistan'];

  void _handleSave() {
    if (_formKey.currentState!.validate()) {
      setState(() => _isSaving = true);
      // TODO: Django REST profile-completion endpoint
      Future.delayed(const Duration(seconds: 1), () {
        if (!mounted) return;
        setState(() => _isSaving = false);
        Navigator.of(context).pushNamedAndRemoveUntil(
          widget.role == 'buyer' ? RouteNames.buyerHome : RouteNames.dashboard,
              (_) => false,
        );
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final isFarmer = widget.role == 'farmer';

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

                if (isFarmer) ...[
                  _label('Farm Name'),
                  TextFormField(
                    controller: _farmNameController,
                    decoration: const InputDecoration(
                      hintText: 'e.g. Green Valley Farm',
                    ),
                    validator: (v) =>
                        (v == null || v.isEmpty) ? 'Required' : null,
                  ),
                  const SizedBox(height: 16),
                ] else ...[
                  _label('Business Name'),
                  TextFormField(
                    controller: _businessNameController,
                    decoration: const InputDecoration(
                      hintText: 'e.g. Ahmed Traders',
                    ),
                    validator: (v) =>
                        (v == null || v.isEmpty) ? 'Required' : null,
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
                  decoration: const InputDecoration(hintText: 'e.g. Islamabad'),
                  validator: (v) =>
                      (v == null || v.isEmpty) ? 'Required' : null,
                ),
                const SizedBox(height: 16),

                if (isFarmer) ...[
                  _label('Farm Size (acres)'),
                  TextFormField(
                    controller: _farmSizeController,
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(hintText: 'e.g. 5'),
                  ),
                  const SizedBox(height: 16),
                  _label('Main Crops'),
                  TextFormField(
                    controller: _cropsController,
                    decoration: const InputDecoration(
                      hintText: 'e.g. Wheat, Cotton',
                    ),
                  ),
                ] else ...[
                  _label('Contact Number'),
                  TextFormField(
                    controller: _contactController,
                    keyboardType: TextInputType.phone,
                    decoration: const InputDecoration(
                      hintText: '+92 3XX XXXXXXX',
                    ),
                    validator: (v) =>
                        (v == null || v.isEmpty) ? 'Required' : null,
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
