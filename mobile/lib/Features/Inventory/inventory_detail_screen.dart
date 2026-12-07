import 'package:flutter/material.dart';

import '../../Core/Constants/AppColors.dart';
import '../../Core/Localization/app_language.dart';
import '../../Core/Localization/app_strings.dart';
import '../../Core/Localization/language_toggle_button.dart';
import '../../Core/Network/InventoryService.dart';
import '../../Core/Validation/input_validators.dart';
import '../../Core/Widgets/AppErrorState.dart';
import '../../Core/Widgets/AppLoader.dart';

class InventoryDetailScreen extends StatefulWidget {
  const InventoryDetailScreen({super.key, required this.itemId, this.service});
  final String itemId;
  final InventoryService? service;

  @override
  State<InventoryDetailScreen> createState() => _InventoryDetailScreenState();
}

class _InventoryDetailScreenState extends State<InventoryDetailScreen> {
  late final _service = widget.service ?? InventoryService();
  Map<String, dynamic>? _item;
  List<dynamic> _transactions = [];
  bool _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final results = await Future.wait<dynamic>([
        _service.getItem(widget.itemId),
        _service.getTransactions(widget.itemId),
      ]);
      if (!mounted) return;
      setState(() {
        _item = results[0] as Map<String, dynamic>;
        _transactions = results[1] as List<dynamic>;
        _loading = false;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _error = InputValidators.apiError(error);
      });
    }
  }

  Future<void> _openForm({bool? stockIn}) async {
    final saved = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (_) => _InventoryFormDialog(
        item: _item!,
        service: _service,
        stockIn: stockIn,
      ),
    );
    if (mounted && saved == true) await _load();
  }

  String _transactionLabel(String type) => switch (type) {
    'STOCK_IN' => context.l10n('Stock in', 'اسٹاک شامل'),
    'STOCK_OUT' => context.l10n('Stock out', 'اسٹاک نکالا'),
    'HARVEST' => context.l10n('Harvest', 'فصل کی کٹائی'),
    'SALE' => context.l10n('Sale', 'فروخت'),
    'ADJUSTMENT' => context.l10n('Adjustment', 'درستگی'),
    _ => type,
  };

  String _date(dynamic value) {
    final date = DateTime.tryParse(value?.toString() ?? '');
    if (date == null) return '';
    final local = date.toLocal();
    final labels = MaterialLocalizations.of(context);
    return '${labels.formatMediumDate(local)}, ${labels.formatTimeOfDay(TimeOfDay.fromDateTime(local))}';
  }

  @override
  Widget build(BuildContext context) {
    final item = _item;
    final quantity = num.tryParse(item?['quantity']?.toString() ?? '') ?? 0;
    final threshold = num.tryParse(
      item?['low_stock_threshold']?.toString() ?? '',
    );
    final low = threshold != null && quantity <= threshold;
    final unit = context.unitLabel(item?['unit']?.toString() ?? '');
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: Text(context.l10n('Item Details', 'اسٹاک کی تفصیل')),
        actions: const [
          Padding(
            padding: EdgeInsetsDirectional.only(end: 12),
            child: Center(child: LanguageToggleButton(compact: true)),
          ),
        ],
      ),
      body: _loading
          ? const AppLoader()
          : _error != null
          ? AppErrorState(message: _error!, onRetry: _load)
          : RefreshIndicator(
              onRefresh: _load,
              child: ListView(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.all(20),
                children: [
                  Text(
                    item!['name'].toString(),
                    style: Theme.of(context).textTheme.headlineSmall,
                  ),
                  Text(
                    AppStrings.category(
                      item['item_type'].toString(),
                      isUrdu: context.isUrdu,
                    ),
                  ),
                  const SizedBox(height: 16),
                  Text(
                    '${item['quantity']} $unit',
                    key: const Key('inventory-quantity'),
                    style: TextStyle(
                      fontSize: 28,
                      fontWeight: FontWeight.bold,
                      color: low ? AppColors.error : AppColors.primary,
                    ),
                  ),
                  if (low)
                    Text(
                      context.l10n('Low Stock', 'کم اسٹاک'),
                      style: const TextStyle(color: AppColors.error),
                    ),
                  const SizedBox(height: 12),
                  Text(
                    '${context.l10n('Low-stock threshold', 'کم اسٹاک کی حد')}: ${threshold == null ? context.l10n('Not set', 'مقرر نہیں') : '${item['low_stock_threshold']} $unit'}',
                  ),
                  Text(
                    '${context.l10n('Storage location', 'ذخیرہ کرنے کی جگہ')}: ${item['storage_location']?.toString().isNotEmpty == true ? item['storage_location'] : '—'}',
                  ),
                  const SizedBox(height: 20),
                  Wrap(
                    spacing: 10,
                    runSpacing: 10,
                    children: [
                      FilledButton.icon(
                        key: const Key('stock-in'),
                        onPressed: () => _openForm(stockIn: true),
                        icon: const Icon(Icons.add),
                        label: Text(
                          context.l10n('Stock In', 'اسٹاک شامل کریں'),
                        ),
                      ),
                      OutlinedButton.icon(
                        key: const Key('stock-out'),
                        onPressed: () => _openForm(stockIn: false),
                        icon: const Icon(Icons.remove),
                        label: Text(context.l10n('Stock Out', 'اسٹاک نکالیں')),
                      ),
                      TextButton.icon(
                        key: const Key('edit-inventory'),
                        onPressed: () => _openForm(),
                        icon: const Icon(Icons.edit_outlined),
                        label: Text(
                          context.l10n('Edit Details', 'تفصیلات بدلیں'),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 24),
                  Text(
                    context.l10n('Stock History', 'اسٹاک کی تاریخ'),
                    style: Theme.of(context).textTheme.titleLarge,
                  ),
                  const SizedBox(height: 8),
                  if (_transactions.isEmpty)
                    Text(
                      context.l10n(
                        'No stock movements yet',
                        'ابھی اسٹاک میں کوئی تبدیلی نہیں',
                      ),
                    ),
                  ..._transactions.map(
                    (entry) => Card(
                      child: ListTile(
                        title: Text(
                          '${_transactionLabel(entry['transaction_type'].toString())}: ${entry['quantity']} $unit',
                        ),
                        subtitle: Text(
                          [
                            '${entry['previous_quantity']} → ${entry['resulting_quantity']} $unit',
                            _date(entry['created_at']),
                            if (entry['reference']?.toString().isNotEmpty ==
                                true)
                              entry['reference'].toString(),
                            if (entry['notes']?.toString().isNotEmpty == true)
                              entry['notes'].toString(),
                          ].where((line) => line.isNotEmpty).join('\n'),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
    );
  }
}

class _InventoryFormDialog extends StatefulWidget {
  const _InventoryFormDialog({
    required this.item,
    required this.service,
    this.stockIn,
  });
  final Map<String, dynamic> item;
  final InventoryService service;
  final bool? stockIn;
  @override
  State<_InventoryFormDialog> createState() => _InventoryFormDialogState();
}

class _InventoryFormDialogState extends State<_InventoryFormDialog> {
  final _form = GlobalKey<FormState>();
  late final _name = TextEditingController(
    text: widget.item['name']?.toString(),
  );
  late final _threshold = TextEditingController(
    text: widget.item['low_stock_threshold']?.toString() ?? '',
  );
  late final _location = TextEditingController(
    text: widget.item['storage_location']?.toString(),
  );
  final _quantity = TextEditingController();
  final _reference = TextEditingController();
  final _notes = TextEditingController();
  bool _saving = false;
  String? _error;
  bool get _editing => widget.stockIn == null;

  String? _decimal(String? raw, {bool optional = false}) {
    final text = raw?.trim() ?? '';
    if (optional && text.isEmpty) return null;
    final value = num.tryParse(text);
    if (!RegExp(r'^\d+(\.\d{1,2})?$').hasMatch(text) ||
        value == null ||
        !value.isFinite ||
        value > 999999999999.99 ||
        value < 0 ||
        (!optional && value == 0)) {
      return context.l10n(
        'Enter a valid ${optional ? 'non-negative' : 'positive'} amount (up to 2 decimals).',
        'درست مقدار درج کریں (زیادہ سے زیادہ دو اعشاری ہندسے)',
      );
    }
    if (!_editing &&
        widget.stockIn == false &&
        value > (num.tryParse(widget.item['quantity'].toString()) ?? 0)) {
      return context.l10n(
        'Quantity exceeds available stock.',
        'مقدار دستیاب اسٹاک سے زیادہ ہے',
      );
    }
    return null;
  }

  Future<void> _save() async {
    if (_saving || !_form.currentState!.validate()) return;
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      final id = widget.item['public_id'].toString();
      if (_editing) {
        await widget.service.updateItem(id, {
          'name': _name.text.trim(),
          'storage_location': _location.text.trim(),
          'low_stock_threshold': _threshold.text.trim().isEmpty
              ? null
              : _threshold.text.trim(),
        });
      } else {
        await widget.service.changeStock(
          id,
          stockIn: widget.stockIn!,
          quantity: _quantity.text.trim(),
          reference: _reference.text.trim(),
          notes: _notes.text.trim(),
        );
      }
      if (mounted) Navigator.of(context).pop(true);
    } catch (error) {
      if (mounted) {
        setState(() {
          _saving = false;
          _error = InputValidators.apiError(error);
        });
      }
    }
  }

  @override
  void dispose() {
    for (final controller in [
      _name,
      _threshold,
      _location,
      _quantity,
      _reference,
      _notes,
    ]) {
      controller.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => PopScope(
    canPop: !_saving,
    child: AlertDialog(
      title: Text(
        _editing
            ? context.l10n('Edit Details', 'تفصیلات بدلیں')
            : widget.stockIn!
            ? context.l10n('Stock In', 'اسٹاک شامل کریں')
            : context.l10n('Stock Out', 'اسٹاک نکالیں'),
      ),
      content: SizedBox(
        width: 400,
        child: SingleChildScrollView(
          child: Form(
            key: _form,
            autovalidateMode: AutovalidateMode.onUserInteraction,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (_editing) ...[
                  TextFormField(
                    controller: _name,
                    enabled: !_saving,
                    maxLength: 150,
                    decoration: InputDecoration(
                      labelText: context.l10n('Item Name', 'چیز کا نام'),
                    ),
                    validator: (value) =>
                        InputValidators.requiredText(value, max: 150),
                  ),
                  TextFormField(
                    key: const Key('inventory-threshold'),
                    controller: _threshold,
                    enabled: !_saving,
                    keyboardType: const TextInputType.numberWithOptions(
                      decimal: true,
                    ),
                    decoration: InputDecoration(
                      labelText: context.l10n(
                        'Low-stock threshold (optional)',
                        'کم اسٹاک کی حد (اختیاری)',
                      ),
                    ),
                    validator: (value) => _decimal(value, optional: true),
                  ),
                  TextFormField(
                    controller: _location,
                    enabled: !_saving,
                    maxLength: 200,
                    decoration: InputDecoration(
                      labelText: context.l10n(
                        'Storage location',
                        'ذخیرہ کرنے کی جگہ',
                      ),
                    ),
                  ),
                ] else ...[
                  Text(
                    '${context.l10n('Available', 'دستیاب')}: ${widget.item['quantity']} ${context.unitLabel(widget.item['unit'])}',
                  ),
                  TextFormField(
                    key: const Key('stock-quantity'),
                    controller: _quantity,
                    enabled: !_saving,
                    keyboardType: const TextInputType.numberWithOptions(
                      decimal: true,
                    ),
                    decoration: InputDecoration(
                      labelText: context.l10n('Quantity', 'مقدار'),
                    ),
                    validator: (value) => _decimal(value),
                  ),
                  TextFormField(
                    controller: _reference,
                    enabled: !_saving,
                    maxLength: 150,
                    decoration: InputDecoration(
                      labelText: context.l10n(
                        'Reference (optional)',
                        'حوالہ (اختیاری)',
                      ),
                    ),
                  ),
                  TextFormField(
                    controller: _notes,
                    enabled: !_saving,
                    maxLength: 1000,
                    maxLines: 2,
                    decoration: InputDecoration(
                      labelText: context.l10n(
                        'Notes (optional)',
                        'نوٹس (اختیاری)',
                      ),
                    ),
                  ),
                ],
                if (_error != null)
                  Padding(
                    padding: const EdgeInsets.only(top: 12),
                    child: Text(
                      _error!,
                      style: const TextStyle(color: AppColors.error),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: _saving ? null : () => Navigator.of(context).pop(false),
          child: Text(context.l10n('Cancel', 'منسوخ')),
        ),
        FilledButton(
          key: const Key('save-inventory-change'),
          onPressed: _saving ? null : _save,
          child: Text(
            _saving
                ? context.l10n('Saving…', 'محفوظ ہو رہا ہے…')
                : context.l10n('Save', 'محفوظ کریں'),
          ),
        ),
      ],
    ),
  );
}
