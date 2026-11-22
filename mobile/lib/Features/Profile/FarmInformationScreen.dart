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
        title: const Text('Farm Information'),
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
    return ListView(
      children: [
        ..._farms.map(
          (f) => Card(
            child: ListTile(
              title: Text(f['name'] ?? ''),
              subtitle: Text(
                '${f['area']} ${f['area_unit']} · ${f['city']}, ${f['province']}',
              ),
            ),
          ),
        ),
        const SizedBox(height: 16),
        AppButton(
          label: 'Add Another Farm',
          isOutlined: true,
          onPressed: () => setState(() => _showForm = true),
        ),
      ],
    );
  }

  Widget _buildForm() {
    return Form(
      key: _formKey,
      autovalidateMode: AutovalidateMode.onUserInteraction,
      child: ListView(
        children: [
          _field('Farm Name', _nameController),
          _field(
            'Area',
            _areaController,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
          ),
          const Text(
            'Area Unit',
            style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
          ),
          const SizedBox(height: 6),
          DropdownButtonFormField<String>(
            initialValue: _areaUnit,
            items: const [
              DropdownMenuItem(value: 'ACRE', child: Text('Acre')),
              DropdownMenuItem(value: 'HECTARE', child: Text('Hectare')),
              DropdownMenuItem(value: 'KANAL', child: Text('Kanal')),
            ],
            onChanged: (v) => setState(() => _areaUnit = v!),
          ),
          const SizedBox(height: 16),
          PakistanLocationFields(province: _provinceController, district: _districtController, city: _cityController, enabled: !_isSaving),
          const SizedBox(height: 20),
          AppButton(
            label: 'Save Farm',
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
