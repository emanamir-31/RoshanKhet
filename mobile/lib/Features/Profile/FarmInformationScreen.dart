import '../../Core/Localization/app_language.dart';
import '../../Core/Localization/app_strings.dart';
import '../../Core/Validation/input_validators.dart';
import '../../Core/Widgets/pakistan_location_fields.dart';
import 'package:flutter/material.dart';
import '../../Core/Constants/AppColors.dart';
import '../../Core/Widgets/AppButton.dart';
import '../../Core/Widgets/AppLoader.dart';
import '../../Core/Widgets/AppErrorState.dart';
import '../../Core/Network/FarmService.dart';

class FarmInformationScreen extends StatefulWidget {
  const FarmInformationScreen({super.key});

  @override
  State<FarmInformationScreen> createState() => _FarmInformationScreenState();
}

class _FarmInformationScreenState extends State<FarmInformationScreen> {
  final _formKey = GlobalKey<FormState>();
  List<dynamic> _farms = [];
  bool _isLoading = true;
  String? _loadError;
  bool _showForm = false;

  final _nameController = TextEditingController();
  final _areaController = TextEditingController();
  final _cityController = TextEditingController();
  final _districtController = TextEditingController();
  final _provinceController = TextEditingController();
  String _areaUnit = 'ACRE';
  bool _isSaving = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    if (!mounted) return;
    setState(() { _isLoading = true; _loadError = null; });
    try {
      final data = await FarmService().getFarms();
      if (!mounted) return;
      setState(() {
        _farms = data;
        _isLoading = false;
        _showForm = data.isEmpty;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() { _isLoading = false; _loadError = InputValidators.apiError(e); });
    }
  }

  Future<void> _submit() async {
    if (_isSaving) return;
    if (!_formKey.currentState!.validate()) return;
    setState(() => _isSaving = true);
    try {
      await FarmService().createFarm(
        name: _nameController.text.trim(),
        area: _areaController.text.trim(),
        areaUnit: _areaUnit,
        city: _cityController.text.trim(),
        district: _districtController.text.trim(),
        province: _provinceController.text.trim(),
      );
      if (!mounted) return;
      _load();
      setState(() {
        _isSaving = false;
        _showForm = false;
      });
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
    _areaController.dispose();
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
        title: Text(context.l10n('Farm Information', 'فارم کی معلومات')),
      ),
      body: _isLoading
          ? const AppLoader()
          : _loadError != null
          ? AppErrorState(message: _loadError!, onRetry: _load)
          : Padding(
              padding: const EdgeInsets.all(20),
              child: _showForm ? _buildForm() : _buildList(),
            ),
    );
  }

  Widget _buildList() {
    final isUrdu = context.isUrdu;
    return ListView(
      children: [
        ..._farms.map(
          (f) => Card(
            child: ListTile(
              title: Text(f['name'] ?? ''),
              subtitle: Text(
                '${f['area']} ${AppStrings.areaUnit(f['area_unit']?.toString() ?? '', isUrdu: isUrdu)} · ${f['city']}, ${AppStrings.province(f['province']?.toString() ?? '', isUrdu: isUrdu)}',
              ),
            ),
          ),
        ),
        const SizedBox(height: 16),
        AppButton(
          label: context.l10n('Add Another Farm', 'مزید فارم شامل کریں'),
          isOutlined: true,
          onPressed: () => setState(() => _showForm = true),
        ),
      ],
    );
  }

  Widget _buildForm() {
    final isUrdu = context.isUrdu;
    return Form(
      key: _formKey,
      autovalidateMode: AutovalidateMode.onUserInteraction,
      child: ListView(
        children: [
          _field(context.l10n('Farm Name', 'فارم کا نام'), _nameController),
          _field(
            context.l10n('Area', 'رقبہ'),
            _areaController,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
          ),
          Text(
            context.l10n('Area Unit', 'رقبے کی اکائی'),
            style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
          ),
          const SizedBox(height: 6),
          DropdownButtonFormField<String>(
            initialValue: _areaUnit,
            items: ['ACRE', 'HECTARE', 'KANAL']
                .map(
                  (u) => DropdownMenuItem(
                    value: u,
                    child: Text(AppStrings.areaUnit(u, isUrdu: isUrdu)),
                  ),
                )
                .toList(),
            onChanged: (v) => setState(() => _areaUnit = v!),
          ),
          const SizedBox(height: 16),
          PakistanLocationFields(province: _provinceController, district: _districtController, city: _cityController, enabled: !_isSaving),
          const SizedBox(height: 20),
          AppButton(
            label: context.l10n('Save Farm', 'فارم محفوظ کریں'),
            isLoading: _isSaving,
            onPressed: _submit,
          ),
        ],
      ),
    );
  }

  Widget _field(
    String label,
    TextEditingController controller, {
    TextInputType? keyboardType,
  }) {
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
            keyboardType: keyboardType,
            maxLength: controller == _areaController
                ? 13
                : (controller == _nameController ? 150 : 100),
            validator: controller == _areaController
                ? (value) => InputValidators.decimal(value, max: 1000000)
                : controller == _nameController ||
                      controller == _districtController ||
                      controller == _provinceController
                ? (value) => InputValidators.requiredText(
                    value,
                    max: controller == _nameController ? 150 : 100,
                  )
                : (value) => InputValidators.optionalText(value, max: 100),
          ),
        ],
      ),
    );
  }
}
