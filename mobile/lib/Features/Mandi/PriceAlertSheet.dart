import 'package:flutter/material.dart';

import '../../Core/Constants/AppColors.dart';
import '../../Core/Localization/app_language.dart';
import '../../Core/Localization/app_strings.dart';
import '../../Core/Network/MandiService.dart';
import '../../Core/Validation/input_validators.dart';
import '../../Core/Widgets/AppButton.dart';

class PriceAlertSheet extends StatefulWidget {
  const PriceAlertSheet({super.key, this.service});

  final MandiService? service;

  @override
  State<PriceAlertSheet> createState() => _PriceAlertSheetState();
}

class _PriceAlertSheetState extends State<PriceAlertSheet> {
  final _formKey = GlobalKey<FormState>();
  final _thresholdController = TextEditingController();
  List<Map<String, dynamic>> _commodities = [];
  List<Map<String, dynamic>> _markets = [];
  String? _commodity;
  String? _market;
  bool _loading = true;
  bool _submitting = false;
  String? _error;

  MandiService get _service => widget.service ?? MandiService();

  @override
  void initState() {
    super.initState();
    _loadOptions();
  }

  Future<void> _loadOptions() async {
    try {
      final values = await Future.wait([
        _service.getCommodities(),
        _service.getMarkets(),
      ]);
      if (!mounted) return;
      setState(() {
        _commodities = values[0];
        _markets = values[1];
        _commodity = _commodities.isEmpty
            ? null
            : _commodities.first['public_id']?.toString();
        _market = _markets.isEmpty
            ? null
            : _markets.first['public_id']?.toString();
        _loading = false;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _error = InputValidators.apiError(error);
        _loading = false;
      });
    }
  }

  Future<void> _submit() async {
    if (_submitting || !_formKey.currentState!.validate()) return;
    final selected = _markets.cast<Map<String, dynamic>?>().firstWhere(
      (item) => item?['public_id']?.toString() == _market,
      orElse: () => null,
    );
    if (_commodity == null || selected == null) return;
    setState(() {
      _submitting = true;
      _error = null;
    });
    try {
      await _service.createPriceWatch(
        commodity: _commodity!,
        city: selected['city']?.toString() ?? '',
        district: selected['district']?.toString() ?? '',
        percentageThreshold: _thresholdController.text.trim(),
      );
      if (!mounted) return;
      Navigator.of(context).pop(true);
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _error = InputValidators.apiError(error);
        _submitting = false;
      });
    }
  }

  @override
  void dispose() {
    _thresholdController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => SingleChildScrollView(child: Container(
    padding: EdgeInsets.only(
      left: 20,
      right: 20,
      top: 20,
      bottom: MediaQuery.of(context).viewInsets.bottom + 20,
    ),
    decoration: const BoxDecoration(
      color: AppColors.surface,
      borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
    ),
    child: Form(
      key: _formKey,
      autovalidateMode: AutovalidateMode.onUserInteraction,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            context.l10n('Set Price Alert', 'قیمت کا الرٹ مقرر کریں'),
            style: const TextStyle(fontSize: 17, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 20),
          if (_loading)
            const Center(child: CircularProgressIndicator())
          else ...[
            DropdownButtonFormField<String>(
              initialValue: _commodity,
              decoration: InputDecoration(labelText: context.l10n('Commodity', 'جنس / فصل')),
              items: _commodities
                  .map(
                    (item) => DropdownMenuItem(
                      value: item['public_id']?.toString(),
                      child: Text(
                        item['name'] == null
                            ? context.l10n('Commodity', 'جنس')
                            : AppStrings.commodity(item['name'].toString(), isUrdu: context.isUrdu),
                      ),
                    ),
                  )
                  .toList(),
              validator: (value) =>
                  value == null ? context.l10n('Select a commodity.', 'جنس منتخب کریں۔') : null,
              onChanged: _submitting
                  ? null
                  : (value) => setState(() => _commodity = value),
            ),
            const SizedBox(height: 14),
            DropdownButtonFormField<String>(
              initialValue: _market,
              decoration: InputDecoration(labelText: context.l10n('Market', 'منڈی')),
              items: _markets
                  .map(
                    (item) => DropdownMenuItem(
                      value: item['public_id']?.toString(),
                      child: Text('${item['name']} - ${item['city']}'),
                    ),
                  )
                  .toList(),
              validator: (value) => value == null ? context.l10n('Select a market.', 'منڈی منتخب کریں۔') : null,
              onChanged: _submitting
                  ? null
                  : (value) => setState(() => _market = value),
            ),
            const SizedBox(height: 14),
            TextFormField(
              controller: _thresholdController,
              keyboardType: const TextInputType.numberWithOptions(
                decimal: true,
              ),
              decoration: InputDecoration(
                labelText: context.l10n(
                  'Notify when price changes by (%)',
                  'قیمت میں (%) تبدیلی پر اطلاع دیں',
                ),
              ),
              enabled: !_submitting,
              validator: (value) {
                final formatError = InputValidators.decimal(value, max: 100);
                if (formatError != null) return formatError;
                if (double.parse(value!.trim()) > 100) {
                  return context.l10n(
                    'Percentage threshold cannot exceed 100.',
                    'فیصد کی حد 100 سے زیادہ نہیں ہو سکتی۔',
                  );
                }
                return null;
              },
            ),
          ],
          if (_error != null) ...[
            const SizedBox(height: 12),
            Text(_error!, style: const TextStyle(color: AppColors.error)),
            if (_commodities.isEmpty || _markets.isEmpty)
              TextButton(
                onPressed: _loading
                    ? null
                    : () {
                        setState(() {
                          _loading = true;
                          _error = null;
                        });
                        _loadOptions();
                      },
                child: Text(context.l10n('Retry', 'دوبارہ کوشش کریں')),
              ),
          ],
          const SizedBox(height: 20),
          AppButton(
            label: _submitting
                ? context.l10n('Saving...', 'محفوظ ہو رہا ہے...')
                : context.l10n('Set Alert', 'الرٹ لگائیں'),
            onPressed: _loading || _submitting ? null : _submit,
          ),
        ],
      ),
    ),
  ));
}
