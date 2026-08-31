import 'package:flutter/material.dart';
import 'package:dio/dio.dart';
import '../../Core/Constants/AppColors.dart';
import '../../Core/Widgets/AppButton.dart';
import '../../Core/Network/FeedbackService.dart';

class SubmitFeedbackScreen extends StatefulWidget {
  const SubmitFeedbackScreen({super.key});

  @override
  State<SubmitFeedbackScreen> createState() => _SubmitFeedbackScreenState();
}

class _SubmitFeedbackScreenState extends State<SubmitFeedbackScreen> {
  String _category = 'SUGGESTION';
  final _subjectController = TextEditingController();
  final _messageController = TextEditingController();
  bool _isSaving = false;

  final _categories = const {
    'COMPLAINT': 'Complaint',
    'SUGGESTION': 'Suggestion',
    'OTHER': 'Other',
  };

  Future<void> _submit() async {
    if (_subjectController.text.isEmpty || _messageController.text.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Subject aur message zaroori hain')),
      );
      return;
    }
    setState(() => _isSaving = true);
    try {
      await FeedbackService().submitFeedback(
        category: _category,
        subject: _subjectController.text,
        message: _messageController.text,
      );
      if (!mounted) return;
      setState(() => _isSaving = false);
      showDialog(
        context: context,
        builder: (_) => AlertDialog(
          title: const Text('Thank You'),
          content: const Text('Your feedback has been submitted successfully.'),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.pop(context);
                Navigator.pop(context);
              },
              child: const Text('OK'),
            ),
          ],
        ),
      );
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
      appBar: AppBar(backgroundColor: AppColors.background, title: const Text('Submit Feedback')),
      body: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Text('Category', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8, runSpacing: 8,
              children: _categories.entries.map((e) {
                final selected = e.key == _category;
                return ChoiceChip(
                  label: Text(e.value, style: const TextStyle(fontSize: 12)),
                  selected: selected,
                  onSelected: (_) => setState(() => _category = e.key),
                  selectedColor: AppColors.primary,
                  labelStyle: TextStyle(color: selected ? Colors.white : AppColors.textPrimary),
                );
              }).toList(),
            ),
            const SizedBox(height: 20),
            const Text('Subject', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
            const SizedBox(height: 8),
            TextField(
              controller: _subjectController,
              decoration: const InputDecoration(hintText: 'Brief summary'),
            ),
            const SizedBox(height: 16),
            const Text('Message', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
            const SizedBox(height: 8),
            TextField(
              controller: _messageController,
              maxLines: 6,
              decoration: const InputDecoration(hintText: 'Describe your feedback...'),
            ),
            const SizedBox(height: 24),
            AppButton(label: 'Submit', isLoading: _isSaving, onPressed: _submit),
          ],
        ),
      ),
    );
  }
}