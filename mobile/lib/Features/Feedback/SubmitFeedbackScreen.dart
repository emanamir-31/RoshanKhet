import 'package:flutter/material.dart';
import '../../Core/Localization/app_language.dart';
import '../../Core/Validation/input_validators.dart';
import '../../Core/Constants/AppColors.dart';
import '../../Core/Widgets/AppButton.dart';
import '../../Core/Network/FeedbackService.dart';

class SubmitFeedbackScreen extends StatefulWidget {
  const SubmitFeedbackScreen({super.key});

  @override
  State<SubmitFeedbackScreen> createState() => _SubmitFeedbackScreenState();
}

class _SubmitFeedbackScreenState extends State<SubmitFeedbackScreen> {
  final _formKey = GlobalKey<FormState>();
  String _category = 'SUGGESTION';
  final _subjectController = TextEditingController();
  final _messageController = TextEditingController();
  bool _isSaving = false;
  bool _submitted = false;

  final _categories = const {
    'COMPLAINT': 'Complaint',
    'SUGGESTION': 'Suggestion',
    'OTHER': 'Other',
  };

  Future<void> _submit() async {
    if (_isSaving || _submitted) return;
    if (!_formKey.currentState!.validate()) return;
    setState(() => _isSaving = true);
    try {
      await FeedbackService().submitFeedback(
        category: _category,
        subject: _subjectController.text.trim(),
        message: _messageController.text.trim(),
      );
      if (!mounted) return;
      setState(() { _isSaving = false; _submitted = true; });
      showDialog(
        context: context,
        barrierDismissible: false,
        builder: (_) => AlertDialog(
          title: Text(context.l10n('Thank You', 'شکریہ')),
          content: Text(
            context.l10n(
              'Your feedback has been submitted successfully.',
              'آپ کی رائے کامیابی سے جمع ہو گئی ہے۔',
            ),
          ),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.pop(context);
                Navigator.pop(context);
              },
              child: Text(context.l10n('OK', 'ٹھیک ہے')),
            ),
          ],
        ),
      );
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
    _subjectController.dispose();
    _messageController.dispose();
    super.dispose();
  }

  String _categoryLabel(BuildContext context, String key) {
    switch (key) {
      case 'COMPLAINT':
        return context.l10n('Complaint', 'شکایت');
      case 'SUGGESTION':
        return context.l10n('Suggestion', 'تجویز');
      case 'OTHER':
        return context.l10n('Other', 'دیگر');
      default:
        return _categories[key] ?? key;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.background,
        title: Text(context.l10n('Submit Feedback', 'رائے جمع کروائیں')),
      ),
      body: Padding(
        padding: const EdgeInsets.all(20),
        child: Form(
          key: _formKey,
          autovalidateMode: AutovalidateMode.onUserInteraction,
          child: ListView(
          children: [
            Text(context.l10n('Category', 'زمرہ'), style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8, runSpacing: 8,
              children: _categories.keys.map((key) {
                final selected = key == _category;
                return ChoiceChip(
                  label: Text(_categoryLabel(context, key), style: const TextStyle(fontSize: 12)),
                  selected: selected,
                  onSelected: (_) => setState(() => _category = key),
                  selectedColor: AppColors.primary,
                  labelStyle: TextStyle(color: selected ? Colors.white : AppColors.textPrimary),
                );
              }).toList(),
            ),
            const SizedBox(height: 20),
            Text(context.l10n('Subject', 'موضوع'), style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
            const SizedBox(height: 8),
            TextFormField(
              controller: _subjectController,
              textInputAction: TextInputAction.next,
              validator: (value) => InputValidators.requiredText(value, min: 3, max: 180),
              maxLength: 180,
              decoration: InputDecoration(
                hintText: context.l10n('Brief summary', 'مختصر خلاصہ'),
              ),
            ),
            const SizedBox(height: 16),
            Text(context.l10n('Message', 'پیغام'), style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
            const SizedBox(height: 8),
            TextFormField(
              controller: _messageController,
              validator: (value) => InputValidators.requiredText(value, min: 3, max: 5000),
              maxLength: 5000,
              maxLines: 6,
              decoration: InputDecoration(
                hintText: context.l10n('Describe your feedback...', 'اپنی رائے تحریر کریں...'),
              ),
            ),
            const SizedBox(height: 24),
            AppButton(label: context.l10n('Submit', 'جمع کروائیں'), isLoading: _isSaving, onPressed: _submitted ? null : _submit),
          ],
          ),
        ),
      ),
    );
  }
}