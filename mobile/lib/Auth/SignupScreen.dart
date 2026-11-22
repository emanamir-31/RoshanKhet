import '../Core/Validation/input_validators.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';

import '../Core/Constants/AppColors.dart';
import '../Core/Widgets/AppButton.dart';
import '../Core/Network/AuthServices.dart';
import '../Core/Network/ApiClient.dart';
import 'package:firebase_auth/firebase_auth.dart';

import 'Screens/ProfileCompletionScreen.dart';

class RegisterScreen extends StatefulWidget {
  const RegisterScreen({super.key});

  @override
  State<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends State<RegisterScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _phoneController = TextEditingController();
  final _passwordController = TextEditingController();
  final _confirmPasswordController = TextEditingController();
  final _emailController = TextEditingController();
  String _role = 'farmer';
  bool _agreed = false;
  bool _obscurePassword = true;
  bool _isLoading = false;
  bool _termsError = false;
  String? _emailAuthError;
  String? _passwordAuthError;

  @override
  void dispose() {
    _nameController.dispose();
    _phoneController.dispose();
    _passwordController.dispose();
    _confirmPasswordController.dispose();
    _emailController.dispose();
    super.dispose();
  }

  void _handleRegister() async {
    if (_isLoading) return;
    setState(() {
      _emailAuthError = null;
      _passwordAuthError = null;
    });
    if (!_agreed) {
      setState(() => _termsError = true);
      return;
    }
    if (_formKey.currentState!.validate()) {
      setState(() => _isLoading = true);
      bool serverAvailable;
      try {
        serverAvailable = await ApiClient().isServerAvailable();
      } catch (_) {
        serverAvailable = false;
      }
      if (!serverAvailable) {
        if (!mounted) return;
        setState(() => _isLoading = false);
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
              'Server is unavailable. Registration is disabled until the backend is running.',
            ),
          ),
        );
        return;
      }
      try {
        await AuthService().register(
          email: _emailController.text.trim().toLowerCase(),
          password: _passwordController.text,
        );
        if (!mounted) return;
        setState(() => _isLoading = false);
        Navigator.of(context).pushReplacement(
          MaterialPageRoute(
            builder: (_) => ProfileCompletionScreen(
              role: _role,
              fullName: _nameController.text.trim(),
              phone: InputValidators.normalizePakistaniMobile(
                _phoneController.text,
              )!,
            ),
          ),
        );
      } on FirebaseAuthException catch (e) {
        if (!mounted) return;
        setState(() => _isLoading = false);
        final message = InputValidators.firebaseError(e.code);
        if (e.code == 'email-already-in-use') {
          setState(() => _emailAuthError = 'This email is already registered.');
          return;
        }
        if (e.code == 'weak-password') {
          setState(() => _passwordAuthError = 'Choose a stronger password.');
          return;
        }
        if (e.code == 'invalid-email') {
          setState(() => _emailAuthError = 'Enter a valid email address.');
          return;
        }
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(message)));
      } catch (_) {
        if (!mounted) return;
        setState(() => _isLoading = false);
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Registration failed. Please try again.'),
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, constraints) => SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 32),
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 640),
                child: Form(
                  key: _formKey,
                  autovalidateMode: AutovalidateMode.onUserInteraction,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      const _BrandHeader(),
                      const SizedBox(height: 16),
                      const _SignupHero(),
                      const SizedBox(height: 32),
                      const Text(
                        'ARE YOU A...',
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                          color: AppColors.textSecondary,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Row(
                        children: [
                          Expanded(
                            child: _RoleCard(
                              label: 'Farmer',
                              icon: Icons.psychology_alt_outlined,
                              selected: _role == 'farmer',
                              onTap: () => setState(() => _role = 'farmer'),
                            ),
                          ),
                          const SizedBox(width: 16),
                          Expanded(
                            child: _RoleCard(
                              label: 'Buyer',
                              icon: Icons.storefront_outlined,
                              selected: _role == 'buyer',
                              onTap: () => setState(() => _role = 'buyer'),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 32),
                      const _FieldLabel('Full Name'),
                      const SizedBox(height: 4),
                      TextFormField(
                        controller: _nameController,
                        textInputAction: TextInputAction.next,
                        maxLength: 50,
                        decoration: const InputDecoration(
                          hintText: 'Enter your full name',
                          prefixIcon: Icon(Icons.person_outline),
                        ),
                        validator: (v) =>
                            InputValidators.fullName(v),
                      ),
                      const SizedBox(height: 16),
                      const _FieldLabel('Phone Number'),
                      const SizedBox(height: 4),
                      TextFormField(
                        controller: _phoneController,
                        textInputAction: TextInputAction.next,
                        maxLength: 25,
                        keyboardType: TextInputType.phone,
                        decoration: const InputDecoration(
                          hintText: '+92 3XX XXXXXXX',
                          prefixIcon: Icon(Icons.call_outlined),
                        ),
                        validator: (value) => InputValidators.phone(
                          value,
                          pakistaniMobileOnly: true,
                        ),
                      ),
                      const SizedBox(height: 16),
                      // Code mein Phone Number ke neche ya jagah par Email Field add karein:
                      const _FieldLabel('Email Address'),
                      const SizedBox(height: 4),
                      TextFormField(
                        controller: _emailController,
                        textInputAction: TextInputAction.next,
                        maxLength: 254,
                        keyboardType: TextInputType.emailAddress,
                        decoration: const InputDecoration(
                          hintText: 'example@gmail.com',
                          prefixIcon: Icon(Icons.email_outlined),
                        ),
                        validator: (value) =>
                            InputValidators.email(value) ?? _emailAuthError,
                        onChanged: (_) {
                          if (_emailAuthError != null) {
                            setState(() => _emailAuthError = null);
                          }
                        },
                      ),
                      const SizedBox(height: 16),
                      const _FieldLabel('Password'),
                      const SizedBox(height: 4),
                      TextFormField(
                        controller: _passwordController,
                        textInputAction: TextInputAction.next,
                        obscureText: _obscurePassword,
                        decoration: InputDecoration(
                          hintText: 'Create a strong password',
                          prefixIcon: const Icon(Icons.lock_outline),
                          suffixIcon: IconButton(
                            tooltip: _obscurePassword
                                ? 'Show password'
                                : 'Hide password',
                            onPressed: () => setState(
                              () => _obscurePassword = !_obscurePassword,
                            ),
                            icon: Icon(
                              _obscurePassword
                                  ? Icons.visibility_outlined
                                  : Icons.visibility_off_outlined,
                            ),
                          ),
                        ),
                        validator: (value) =>
                            _passwordAuthError ??
                            InputValidators.password(value),
                        onChanged: (_) {
                          if (_passwordAuthError != null) {
                            setState(() => _passwordAuthError = null);
                          }
                        },
                      ),
                      const SizedBox(height: 16),
                      TextFormField(
                        controller: _confirmPasswordController,
                        obscureText: _obscurePassword,
                        textInputAction: TextInputAction.done,
                        decoration: InputDecoration(
                          labelText: 'Confirm Password',
                          suffixIcon: IconButton(
                            tooltip: _obscurePassword ? 'Show password' : 'Hide password',
                            onPressed: () => setState(() => _obscurePassword = !_obscurePassword),
                            icon: Icon(_obscurePassword ? Icons.visibility_outlined : Icons.visibility_off_outlined),
                          ),
                        ),
                        validator: (value) => InputValidators.confirmPassword(value, _passwordController.text),
                      ),
                      const SizedBox(height: 16),
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          SizedBox(
                            width: 24,
                            height: 24,
                            child: Checkbox(
                              value: _agreed,
                              onChanged: (value) => setState(() {
                                _agreed = value ?? false;
                                _termsError = false;
                              }),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(4),
                              ),
                              side: const BorderSide(color: AppColors.border),
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: RichText(
                              text: TextSpan(
                                style: const TextStyle(
                                  fontSize: 12,
                                  height: 1.35,
                                  color: AppColors.textSecondary,
                                ),
                                children: [
                                  const TextSpan(text: 'I agree to the '),
                                  TextSpan(
                                    text: 'Terms of Service',
                                    style: _linkStyle,
                                    recognizer: TapGestureRecognizer()
                                      ..onTap = () => ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('This document is not available yet. Please contact support@roshankhet.pk.'))),
                                  ),
                                  const TextSpan(text: ' and '),
                                  TextSpan(
                                    text: 'Privacy Policy',
                                    style: _linkStyle,
                                    recognizer: TapGestureRecognizer()
                                      ..onTap = () => ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('This document is not available yet. Please contact support@roshankhet.pk.'))),
                                  ),
                                  const TextSpan(text: ' of Roshan Khet.'),
                                ],
                              ),
                            ),
                          ),
                        ],
                      ),
                      if (_termsError)
                        Padding(
                          padding: const EdgeInsets.only(top: 6, left: 36),
                          child: Semantics(
                            liveRegion: true,
                            child: Text(
                              'Please agree to the Terms of Service and Privacy Policy to continue.',
                              style: TextStyle(
                                color: AppColors.error,
                                fontSize: 12,
                              ),
                            ),
                          ),
                        ),
                      const SizedBox(height: 24),
                      AppButton(
                        label: 'Create Account',
                        onPressed: _handleRegister,
                        isLoading: _isLoading,
                        trailingIcon: Icons.arrow_forward,
                      ),
                      const SizedBox(height: 32),
                      Wrap(
                        alignment: WrapAlignment.center,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: [
                          const Text(
                            'Already have an account? ',
                            style: TextStyle(
                              fontSize: 16,
                              color: AppColors.textSecondary,
                            ),
                          ),
                          TextButton(
                            onPressed: () => Navigator.of(context).pop(),
                            style: TextButton.styleFrom(
                              foregroundColor: AppColors.primary,
                              padding: const EdgeInsets.symmetric(
                                horizontal: 2,
                              ),
                            ),
                            child: const Text(
                              'Login Screen',
                              style: TextStyle(fontWeight: FontWeight.w700),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

const _linkStyle = TextStyle(
  color: AppColors.primary,
  fontWeight: FontWeight.w600,
  decoration: TextDecoration.underline,
  decorationColor: AppColors.primary,
);

class _BrandHeader extends StatelessWidget {
  const _BrandHeader();

  @override
  Widget build(BuildContext context) => const SizedBox(
    height: 64,
    child: Row(
      children: [
        Icon(Icons.agriculture, color: AppColors.primary, size: 32),
        SizedBox(width: 8),
        Expanded(
          child: Text(
            'Roshan Khet',
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 28,
              height: 36 / 28,
              fontWeight: FontWeight.w700,
              color: AppColors.primary,
            ),
          ),
        ),
      ],
    ),
  );
}

class _SignupHero extends StatelessWidget {
  const _SignupHero();

  @override
  Widget build(BuildContext context) => Container(
    height: 192,
    decoration: BoxDecoration(
      borderRadius: BorderRadius.circular(12),
      image: const DecorationImage(
        image: AssetImage('assets/images/signup-hero.jpg'),
        fit: BoxFit.cover,
      ),
      boxShadow: const [
        BoxShadow(
          color: Color(0x241B4332),
          blurRadius: 18,
          offset: Offset(0, 8),
        ),
      ],
    ),
    clipBehavior: Clip.antiAlias,
    child: Container(
      padding: const EdgeInsets.all(16),
      alignment: Alignment.bottomLeft,
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Colors.transparent, Color(0x99012D1D)],
        ),
      ),
      child: const Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Join the Community',
            style: TextStyle(
              color: Colors.white,
              fontSize: 24,
              height: 32 / 24,
              fontWeight: FontWeight.w600,
            ),
          ),
          Text(
            'Your partner in modern farming',
            style: TextStyle(
              color: AppColors.primaryLight,
              fontSize: 14,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    ),
  );
}

class _FieldLabel extends StatelessWidget {
  const _FieldLabel(this.label);
  final String label;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(left: 4),
    child: Text(
      label,
      style: const TextStyle(
        fontSize: 14,
        fontWeight: FontWeight.w600,
        color: AppColors.textPrimary,
      ),
    ),
  );
}

class _RoleCard extends StatelessWidget {
  const _RoleCard({
    required this.label,
    required this.icon,
    required this.selected,
    required this.onTap,
  });
  final String label;
  final IconData icon;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    selected: selected,
    label: '$label role',
    child: Material(
      color: selected ? AppColors.primaryLight : AppColors.surface,
      borderRadius: BorderRadius.circular(12),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          height: 104,
          decoration: BoxDecoration(
            border: Border.all(
              color: selected ? AppColors.primaryContainer : AppColors.border,
              width: 2,
            ),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Stack(
            children: [
              Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(icon, size: 36, color: AppColors.primary),
                    const SizedBox(height: 8),
                    Text(
                      label,
                      style: const TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
              if (selected)
                const Positioned(
                  top: 8,
                  right: 8,
                  child: Icon(
                    Icons.check_circle,
                    size: 20,
                    color: AppColors.primary,
                  ),
                ),
            ],
          ),
        ),
      ),
    ),
  );
}
