import '../../Core/Localization/app_language.dart';
import '../../Core/Localization/app_strings.dart';
import '../../Core/Validation/input_validators.dart';
import 'package:flutter/material.dart';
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
    _qtyController.dispose();
    _unitController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.background,
        title: Text(context.l10n('Add Inventory Item', 'اسٹاک میں چیز شامل کریں')),
      ),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Form(
            key: _formKey,
            autovalidateMode: AutovalidateMode.onUserInteraction,
            child: ListView(
              children: [
                Text(context.l10n('Category', 'زمرہ'), style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
                const SizedBox(height: 8),
                DropdownButtonFormField<String>(
                  initialValue: _itemType,
                  items: _types.keys
                      .map(
                        (key) => DropdownMenuItem(
                          value: key,
                          child: Text(AppStrings.category(key, isUrdu: context.isUrdu)),
                        ),
                      )
                      .toList(),
                  onChanged: (v) => setState(() => _itemType = v!),
                ),
                const SizedBox(height: 16),
                Text(context.l10n('Item Name', 'چیز کا نام'), style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
                const SizedBox(height: 8),
                TextFormField(
                  controller: _nameController,
                  maxLength: 150,
                  decoration: InputDecoration(
                    hintText: context.l10n('e.g. Wheat Seeds', 'مثلاً گندم کے بیج'),
                  ),
                  validator: (v) => InputValidators.requiredText(v, max: 150),
                ),
                const SizedBox(height: 16),
                Text(context.l10n('Quantity', 'مقدار'), style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
                const SizedBox(height: 8),
                TextFormField(
                  controller: _qtyController,
                  maxLength: 20,
                  keyboardType: const TextInputType.numberWithOptions(decimal: true),
                  decoration: InputDecoration(
                    hintText: context.l10n('e.g. 100', 'مثلاً 100'),
                  ),
                  validator: (v) => InputValidators.decimal(v, max: 100000000),
                ),
                const SizedBox(height: 16),
                Text(context.l10n('Unit', 'اکائی'), style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
                const SizedBox(height: 8),
                TextFormField(
                  controller: _unitController,
                  maxLength: 30,
                  decoration: InputDecoration(
                    hintText: context.l10n('e.g. kg, bags', 'مثلاً کلوگرام، بوری'),
                  ),
                  validator: (v) => InputValidators.requiredText(v, max: 30),
                ),
                const SizedBox(height: 28),
                AppButton(
                  label: context.l10n('Save Item', 'محفوظ کریں'),
                  isLoading: _isSaving,
                  onPressed: _submit,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}