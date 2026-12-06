import 'package:flutter/material.dart';
import '../Localization/app_language.dart';
import '../Localization/app_strings.dart';
import '../data/pakistan_locations.dart';
import '../utils/validators.dart';

/// Shared pickers keep displayed and submitted location values in sync.
class PakistanLocationFields extends StatefulWidget {
  const PakistanLocationFields({
    super.key, required this.province, required this.district, required this.city,
    this.enabled = true,
  });
  final TextEditingController province;
  final TextEditingController district;
  final TextEditingController city;
  final bool enabled;

  @override
  State<PakistanLocationFields> createState() => _PakistanLocationFieldsState();
}

class _PakistanLocationFieldsState extends State<PakistanLocationFields> {
  @override
  void initState() {
    super.initState();
    widget.province.text = InputValidators.canonicalProvince(widget.province.text);
  }

  @override
  Widget build(BuildContext context) {
    final isUrdu = context.isUrdu;
    final province = pakistanLocations.containsKey(widget.province.text)
        ? widget.province.text : null;
    final districts = pakistanLocations[province] ?? <String>[];
    final district = districts.contains(widget.district.text) ? widget.district.text : null;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        DropdownButtonFormField<String>(
          key: ValueKey('province-$province'),
          initialValue: province,
          isExpanded: true,
          decoration: InputDecoration(
            labelText: context.l10n('Province / Territory', 'صوبہ / علاقہ'),
          ),
          items: pakistanLocations.keys.map((p) =>
              DropdownMenuItem(
                value: p,
                child: Text(AppStrings.province(p, isUrdu: isUrdu)),
              )).toList(),
          validator: InputValidators.province,
          onChanged: !widget.enabled ? null : (value) {
            setState(() {
              widget.province.text = value ?? '';
              widget.district.clear();
              widget.city.clear();
            });
          },
        ),
        const SizedBox(height: 16),
        DropdownButtonFormField<String>(
          key: ValueKey('district-$province-$district'),
          initialValue: district,
          isExpanded: true,
          decoration: InputDecoration(labelText: context.l10n('District', 'ضلع')),
          items: districts.map((d) =>
              DropdownMenuItem(value: d, child: Text(d))).toList(),
          validator: (value) => InputValidators.district(value, widget.province.text),
          onChanged: !widget.enabled || province == null ? null : (value) {
            setState(() {
              widget.district.text = value ?? '';
              widget.city.clear();
            });
          },
        ),
        const SizedBox(height: 16),
        TextFormField(
          controller: widget.city,
          enabled: widget.enabled,
          maxLength: 100,
          textCapitalization: TextCapitalization.words,
          textInputAction: TextInputAction.next,
          decoration: InputDecoration(labelText: context.l10n('City', 'شہر')),
          validator: InputValidators.city,
        ),
        const SizedBox(height: 16),
        Text(context.l10n('Country: Pakistan', 'ملک: پاکستان')),
        const SizedBox(height: 16),
      ],
    );
  }
}
