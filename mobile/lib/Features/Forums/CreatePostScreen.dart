import 'package:flutter/material.dart';
import '../../Core/Localization/app_language.dart';
import '../../Core/Validation/input_validators.dart';
import '../../Core/Constants/AppColors.dart';
import '../../Core/Widgets/AppButton.dart';
import '../../Core/Network/CommunityService.dart';

class CreatePostScreen extends StatefulWidget {
  const CreatePostScreen({super.key});

  @override
  State<CreatePostScreen> createState() => _CreatePostScreenState();
}

class _CreatePostScreenState extends State<CreatePostScreen> {
  final _formKey = GlobalKey<FormState>();
  final _titleController = TextEditingController();
  final _contentController = TextEditingController();
  bool _isSaving = false;

  Future<void> _submit() async {
    if (_isSaving) return;
    if (!_formKey.currentState!.validate()) return;
    setState(() => _isSaving = true);
    try {
      await CommunityService().createPost(
        title: _titleController.text.trim(),
        content: _contentController.text.trim(),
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
    _titleController.dispose();
    _contentController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.background,
        title: Text(context.l10n('New Post', 'نئی پوسٹ')),
      ),
      body: Padding(
        padding: const EdgeInsets.all(20),
        child: Form(
          key: _formKey,
          autovalidateMode: AutovalidateMode.onUserInteraction,
          child: ListView(
          children: [
            TextFormField(
              controller: _titleController,
              textInputAction: TextInputAction.next,
              validator: (value) => InputValidators.requiredText(value, min: 3, max: 180),
              maxLength: 180,
              decoration: InputDecoration(
                hintText: context.l10n('Title', 'عنوان'),
                filled: true,
                fillColor: AppColors.surface,
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(14)),
              ),
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _contentController,
              validator: (value) => InputValidators.requiredText(value, min: 3, max: 5000),
              maxLength: 5000,
              maxLines: 6,
              decoration: InputDecoration(
                hintText: context.l10n("What's on your mind?", 'آپ کیا شیئر کرنا چاہتے ہیں؟'),
                filled: true,
                fillColor: AppColors.surface,
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(14)),
              ),
            ),
            const SizedBox(height: 20),
            AppButton(label: context.l10n('Post', 'پوسٹ کریں'), isLoading: _isSaving, onPressed: _submit),
          ],
          ),
        ),
      ),
    );
  }
}