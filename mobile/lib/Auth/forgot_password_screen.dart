import 'package:firebase_auth/firebase_auth.dart';
import '../Core/Localization/app_language.dart';
import '../Core/Localization/language_toggle_button.dart';
import '../Core/Validation/input_validators.dart';
import '../Core/Config/auth_environment.dart';
import 'package:flutter/material.dart';

import '../Core/Constants/AppColors.dart';
import '../Core/Widgets/AppButton.dart';

class ForgotPasswordScreen extends StatefulWidget {
  const ForgotPasswordScreen({super.key, this.sendReset});
  final Future<void> Function(String email)? sendReset;
  @override
  State<ForgotPasswordScreen> createState() => _ForgotPasswordScreenState();
}

class _ForgotPasswordScreenState extends State<ForgotPasswordScreen> {
  final _formKey = GlobalKey<FormState>();
  final _controller = TextEditingController();
  bool _loading = false;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_loading || !_formKey.currentState!.validate()) return;
    setState(() => _loading = true);
    try {
      final email = InputValidators.normalizeEmail(_controller.text);
      if (widget.sendReset != null) {
        await widget.sendReset!(email);
      } else {
        AuthEnvironment.ensureAuthOperationAllowed();
        await FirebaseAuth.instance.sendPasswordResetEmail(email: email);
      }
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            context.l10n(
              'If this email is registered, a password reset link has been sent.',
              'اگر یہ ای میل رجسٹرڈ ہے تو پاس ورڈ ری سیٹ لنک بھیج دیا گیا ہے۔',
            ),
          ),
        ),
      );
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              context.l10n(
                'Could not send reset email. Please try again.',
                'ری سیٹ ای میل نہیں بھیجی جا سکی۔ براہ کرم دوبارہ کوشش کریں۔',
              ),
            ),
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      leading: const BackButton(),
      actions: const [
        Padding(
          padding: EdgeInsetsDirectional.only(end: 12),
          child: Center(child: LanguageToggleButton(compact: true)),
        ),
      ],
    ),
    body: SafeArea(
      child: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 520),
            child: Form(
              key: _formKey,
              autovalidateMode: AutovalidateMode.onUserInteraction,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const CircleAvatar(
                    radius: 40,
                    backgroundColor: AppColors.primaryLight,
                    child: Icon(
                      Icons.lock_reset,
                      size: 38,
                      color: AppColors.primary,
                    ),
                  ),
                  const SizedBox(height: 24),
                  Text(
                    context.l10n('Reset your password', 'اپنا پاس ورڈ ری سیٹ کریں'),
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      fontSize: 28,
                      fontWeight: FontWeight.w700,
                      color: AppColors.primary,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    context.l10n(
                      'Enter your email to receive a password reset link.',
                      'پاس ورڈ ری سیٹ لنک حاصل کرنے کے لیے اپنا ای میل درج کریں۔',
                    ),
                    textAlign: TextAlign.center,
                    style: const TextStyle(color: AppColors.textSecondary),
                  ),
                  const SizedBox(height: 28),
                  TextFormField(
                    controller: _controller,
                    textInputAction: TextInputAction.done,
                    keyboardType: TextInputType.emailAddress,
                    maxLength: 254,
                    decoration: InputDecoration(
                      labelText: context.l10n('Email', 'ای میل'),
                      prefixIcon: const Icon(Icons.person_outline),
                    ),
                    validator: InputValidators.email,
                  ),
                  const SizedBox(height: 20),
                  AppButton(
                    label: context.l10n('Send Reset Email', 'ری سیٹ ای میل بھیجیں'),
                    onPressed: _submit,
                    isLoading: _loading,
                    trailingIcon: Icons.arrow_forward,
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    ),
  );
}
