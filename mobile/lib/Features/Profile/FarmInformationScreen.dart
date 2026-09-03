import 'package:flutter/material.dart';
import 'package:dio/dio.dart';
import '../../Core/Constants/AppColors.dart';
import '../../Core/Widgets/AppButton.dart';
import '../../Core/Widgets/AppLoader.dart';
import '../../Core/Widgets/AppEmptyState.dart';
import '../../Core/Network/FarmService.dart';

class FarmInformationScreen extends StatefulWidget {
  const FarmInformationScreen({super.key});

  @override
  State<FarmInformationScreen> createState() => _FarmInformationScreenState();
}

class _FarmInformationScreenState extends State<FarmInformationScreen> {
  List<dynamic> _farms = [];
  bool _isLoading = true;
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
    try {
      final data = await FarmService().getFarms();
      setState(() { _farms = data; _isLoading = false; _showForm = data.isEmpty; });
    } catch (e) {
      setState(() => _isLoading = false);
    }
  }

  Future<void> _submit() async {
    setState(() => _isSaving = true);
    try {
      await FarmService().createFarm(
        name: _nameController.text,
        area: _areaController.text,
        areaUnit: _areaUnit,
        city: _cityController.text,
        district: _districtController.text,
        province: _provinceController.text,
      );
      if (!mounted) return;
      _load();
      setState(() { _isSaving = false; _showForm = false; });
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
      appBar: AppBar(backgroundColor: AppColors.background, title: const Text('Farm Information')),
      body: _isLoading
          ? const AppLoader()
          : Padding(
        padding: const EdgeInsets.all(20),
        child: _showForm ? _buildForm() : _buildList(),
      ),
    );
  }

  Widget _buildList() {
    return ListView(
      children: [
        ..._farms.map((f) => Card(
          child: ListTile(
            title: Text(f['name'] ?? ''),
            subtitle: Text('${f['area']} ${f['area_unit']} · ${f['city']}, ${f['province']}'),
          ),
        )),
        const SizedBox(height: 16),
        AppButton(label: 'Add Another Farm', isOutlined: true, onPressed: () => setState(() => _showForm = true)),
      ],
    );
  }

  Widget _buildForm() {
    return ListView(
      children: [
        _field('Farm Name', _nameController),
        _field('Area', _areaController, keyboardType: TextInputType.number),
        const Text('Area Unit', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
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
        _field('City', _cityController),
        _field('District', _districtController),
        _field('Province', _provinceController),
        const SizedBox(height: 20),
        AppButton(label: 'Save Farm', isLoading: _isSaving, onPressed: _submit),
      ],
    );
  }

  Widget _field(String label, TextEditingController controller, {TextInputType? keyboardType}) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
          const SizedBox(height: 6),
          TextField(controller: controller, keyboardType: keyboardType),
        ],
      ),
    );
  }
}