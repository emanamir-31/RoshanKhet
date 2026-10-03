import '../../Core/Validation/input_validators.dart';
import 'package:flutter/material.dart';
import 'package:dio/dio.dart';
import '../../Core/Constants/AppColors.dart';
import '../../Core/Widgets/AppButton.dart';
import '../../Core/Network/InventoryService.dart';

class AddInventoryScreen extends StatefulWidget {
  const AddInventoryScreen({super.key});

  @override
  State<AddInventoryScreen> createState() => _AddInventoryScreenState();
}

class _AddInventoryScreenState extends State<AddInventoryScreen> {
  final _formKey = GlobalKey<FormState>();
  String _itemType = 'SEED';
  final _nameController = TextEditingController();
  final _qtyController = TextEditingController();
  final _unitController = TextEditingController();
  bool _isSaving = false;

  final _types = const {
    'SEED': 'Seeds',
    'FERTILIZER': 'Fertilizers',
    'HARVESTED_WHEAT': 'Harvested Wheat',
    'OTHER': 'Other Supplies',
  };

  Future<void> _submit() async {
    if (_isSaving || !_formKey.currentState!.validate()) return;
    setState(() => _isSaving = true);
    try {
      await InventoryService().addItem(
        itemType: _itemType,
        name: _nameController.text.trim(),
        initialQuantity: _qtyController.text.trim(),
        unit: _unitController.text.trim(),
      );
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
    _qtyController.dispose();
    _unitController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(backgroundColor: AppColors.background, title: const Text('Add Inventory Item')),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const Text('Category', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
                const SizedBox(height: 8),
                DropdownButtonFormField<String>(
                  initialValue: _itemType,
                  items: _types.entries.map((e) => DropdownMenuItem(value: e.key, child: Text(e.value))).toList(),
                  onChanged: (v) => setState(() => _itemType = v!),
                ),
                const SizedBox(height: 16),
                const Text('Item Name', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
                const SizedBox(height: 8),
                TextFormField(
                  controller: _nameController,
                  maxLength: 150,
                  decoration: const InputDecoration(hintText: 'e.g. Wheat Seeds'),
                  validator: (v) => InputValidators.requiredText(v, max: 150),
                ),
                const SizedBox(height: 16),
                const Text('Quantity', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
                const SizedBox(height: 8),
                TextFormField(
                  controller: _qtyController,
                  maxLength: 20,
                  keyboardType: const TextInputType.numberWithOptions(decimal: true),
                  decoration: const InputDecoration(hintText: 'e.g. 100'),
                  validator: (v) => InputValidators.decimal(v, allowZero: true, wholeDigits: 12),
                ),
                const SizedBox(height: 16),
                const Text('Unit', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
                const SizedBox(height: 8),
                TextFormField(
                  controller: _unitController,
                  maxLength: 30,
                  decoration: const InputDecoration(hintText: 'e.g. kg, bags'),
                  validator: (v) => InputValidators.requiredText(v, max: 30),
                ),
                const SizedBox(height: 28),
                AppButton(label: 'Save Item', isLoading: _isSaving, onPressed: _submit),
              ],
            ),
          ),
        ),
      ),
    );
  }
}