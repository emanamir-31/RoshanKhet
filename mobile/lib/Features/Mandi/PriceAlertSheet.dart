import 'package:flutter/material.dart';
import '../../Core/Constants/AppColors.dart';
import '../../Core/Widgets/AppButton.dart';

class PriceAlertSheet extends StatefulWidget {
  const PriceAlertSheet({super.key});

  @override
  State<PriceAlertSheet> createState() => _PriceAlertSheetState();
}

class _PriceAlertSheetState extends State<PriceAlertSheet> {
  String _crop = 'Wheat';
  String _city = 'Islamabad';
  bool _notifyAbove = true;
  final _priceController = TextEditingController();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.only(
        left: 20, right: 20, top: 20,
        bottom: MediaQuery.of(context).viewInsets.bottom + 20,
      ),
      decoration: const BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Center(
            child: Container(
              width: 40, height: 4,
              decoration: BoxDecoration(color: AppColors.border, borderRadius: BorderRadius.circular(4)),
            ),
          ),
          const SizedBox(height: 16),
          const Text('Set Price Alert', style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold)),
          const SizedBox(height: 20),

          DropdownButtonFormField<String>(
            initialValue: _crop,
            decoration: const InputDecoration(labelText: 'Crop'),
            items: ['Wheat', 'Cotton', 'Rice'].map((c) => DropdownMenuItem(value: c, child: Text(c))).toList(),
            onChanged: (v) => setState(() => _crop = v!),
          ),
          const SizedBox(height: 14),
          DropdownButtonFormField<String>(
            initialValue: _city,
            decoration: const InputDecoration(labelText: 'City'),
            items: ['Islamabad', 'Rawalpindi', 'Lahore', 'Faisalabad']
                .map((c) => DropdownMenuItem(value: c, child: Text(c)))
                .toList(),
            onChanged: (v) => setState(() => _city = v!),
          ),
          const SizedBox(height: 14),
          TextField(
            controller: _priceController,
            keyboardType: TextInputType.number,
            decoration: const InputDecoration(labelText: 'Target Price (PKR)'),
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              Expanded(
                child: ChoiceChip(
                  label: const Text('Notify Above'),
                  selected: _notifyAbove,
                  onSelected: (_) => setState(() => _notifyAbove = true),
                  selectedColor: AppColors.primary,
                  labelStyle: TextStyle(color: _notifyAbove ? Colors.white : AppColors.textPrimary),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: ChoiceChip(
                  label: const Text('Notify Below'),
                  selected: !_notifyAbove,
                  onSelected: (_) => setState(() => _notifyAbove = false),
                  selectedColor: AppColors.primary,
                  labelStyle: TextStyle(color: !_notifyAbove ? Colors.white : AppColors.textPrimary),
                ),
              ),
            ],
          ),
          const SizedBox(height: 20),
          AppButton(label: 'Set Alert', onPressed: () => Navigator.of(context).pop()),
        ],
      ),
    );
  }
}