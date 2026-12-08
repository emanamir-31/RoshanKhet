import '../Core/Localization/app_language.dart';
import '../Core/Localization/language_toggle_button.dart';
import '../Core/Validation/input_validators.dart';
import 'package:flutter/material.dart';
import '../Core/Constants/AppColors.dart';
import '../Core/Widgets/AppButton.dart';
import '../Core/Routing/RouteNames.dart';
import '../Core/Network/AuthServices.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'Screens/ProfileCompletionScreen.dart';
import 'SignupScreen.dart';
import '../Core/Network/ProfileService.dart';
import '../Core/Network/ApiClient.dart';
import 'package:dio/dio.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _formKey = GlobalKey<FormState>();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  bool _obscurePassword = true;
  bool _isLoading = false;

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }


  Future<void> _routeByRole(Map<String, dynamic> profile) async {
    final role = (profile['role']?.toString() ?? '').toLowerCase();
    if (role != 'farmer' && role != 'buyer') {
      await _handleNotOnboarded();
      return;
    }
    if (!mounted) return;
    setState(() => _isLoading = false);
    Navigator.of(context).pushNamedAndRemoveUntil(
      role == 'buyer' ? RouteNames.buyerHome : RouteNames.dashboard,
          (_) => false,
    );
  }

  Future<void> _handleNotOnboarded() async {
    if (!mounted) return;
    setState(() => _isLoading = false);
    final role = await showDialog<String>(
      context: context,
      barrierDismissible: false,
      builder: (_) => AlertDialog(
        title: Text(context.l10n('Complete Your Profile', 'اپنی پروفائل مکمل کریں')),
        content: Text(
          context.l10n(
            'Your account exists, but your profile is incomplete. Please select your role:',
            'آپ کا اکاؤنٹ موجود ہے لیکن پروفائل نامکمل ہے۔ براہ کرم اپنا کردار منتخب کریں:',
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, 'farmer'),
            child: Text(context.l10n('I am a Farmer', 'میں کسان ہوں')),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, 'buyer'),
            child: Text(context.l10n('I am a Buyer', 'میں خریدار ہوں')),
          ),
        ],
      ),
    );
    if (role != null && mounted) {
      Navigator.of(context).push(
        MaterialPageRoute(builder: (_) => ProfileCompletionScreen(role: role)),
      );
    }
  }

  void _handleLogin() async {
    if (_isLoading) return;
    if (_formKey.currentState!.validate()) {
      setState(() => _isLoading = true);
      if (!await ApiClient().isServerAvailable()) {
        if (!mounted) return;
        setState(() => _isLoading = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              context.l10n(
                'Server is unavailable. Login is disabled until the backend is running.',
                'سرور دستیاب نہیں ہے۔ بیک اینڈ شروع ہونے تک لاگ ان معطل ہے۔',
              ),
            ),
          ),
        );
        return;
      }
      try {
        await AuthService().login(
          email: InputValidators.normalizeEmail(_emailController.text),
          password: _passwordController.text,
        );

        final profile = await ProfileService().getMe();
        await _routeByRole(profile);
      } on FirebaseAuthException catch (e) {
        if (!mounted) return;
        setState(() => _isLoading = false);
        final message = InputValidators.firebaseError(e.code);
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(message)));
      } on DioException catch (e) {
        final data = e.response?.data;
        final apiError = data is Map ? data['error'] : null;
        final errorCode = apiError is Map ? apiError['code'] : null;
        if (errorCode == 'firebase_user_not_onboarded') {
          await _handleNotOnboarded();
          return;
        }

        if (!mounted) return;
        setState(() => _isLoading = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              InputValidators.apiError(e),
            ),
          ),
        );
      } catch (_) {
        if (!mounted) return;
        setState(() => _isLoading = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              context.l10n(
                'Could not sign in. Please try again.',
                'سائن ان نہیں ہو سکا۔ براہ کرم دوبارہ کوشش کریں۔',
              ),
            ),
          ),
        );
      }
    }
  }

  Future<void> _handleGoogleSignIn() async {
    if (_isLoading) return;
    setState(() => _isLoading = true);
    if (!await ApiClient().isServerAvailable()) {
      if (!mounted) return;
      setState(() => _isLoading = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            context.l10n(
              'Server is unavailable. Login is disabled until the backend is running.',
              'سرور دستیاب نہیں ہے۔ بیک اینڈ شروع ہونے تک لاگ ان معطل ہے۔',
            ),
          ),
        ),
      );
      return;
    }
    try {
      final user = await AuthService().signInWithGoogle();
      if (user == null) {
        if (!mounted) return;
        setState(() => _isLoading = false);
        return;
      }
      if (InputValidators.email(user.email) != null) {
        await AuthService().logout();
        if (!mounted) return;
        setState(() => _isLoading = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(context.l10n(
            'Please use a Gmail account to sign in.',
            'براہ کرم سائن ان کے لیے جی میل اکاؤنٹ استعمال کریں۔',
          ))),
        );
        return;
      }

      try {
        final profile = await ProfileService().getMe();
        await _routeByRole(profile);
      } on DioException catch (e) {
        final data = e.response?.data;
        final apiError = data is Map ? data['error'] : null;
        final errorCode = apiError is Map ? apiError['code'] : null;
        if (errorCode == 'firebase_user_not_onboarded') {
          await _handleNotOnboarded();
          return;
        }

        if (!mounted) return;
        setState(() => _isLoading = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              InputValidators.apiError(e),
            ),
          ),
        );
      }
    } catch (e) {
      if (!mounted) return;
      setState(() => _isLoading = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            e is FirebaseAuthException
                ? InputValidators.firebaseError(e.code)
                : context.l10n(
                    'Google sign-in failed. Please try again.',
                    'گوگل سائن ان ناکام ہو گیا۔ براہ کرم دوبارہ کوشش کریں۔',
                  ),
          ),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, constraints) => SingleChildScrollView(
            child: Center(
              child: ConstrainedBox(
                constraints: BoxConstraints(
                  minHeight: constraints.maxHeight,
                  maxWidth: 560,
                ),
                child: Column(
                  children: [
                    const _LoginHero(),
                    Transform.translate(
                      offset: const Offset(0, -40),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 16),
                        child: _LoginCard(
                          formKey: _formKey,
                          emailController: _emailController,
                          passwordController: _passwordController,
                          obscurePassword: _obscurePassword,
                          isLoading: _isLoading,
                          onTogglePassword: () => setState(
                                () => _obscurePassword = !_obscurePassword,
                          ),
                          onLogin: _handleLogin,
                          onGoogleSignIn: _handleGoogleSignIn,
                        ),
                      ),
                    ),
                    Transform.translate(
                      offset: const Offset(0, -20),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(
                            Icons.verified_user_outlined,
                            size: 16,
                            color: AppColors.outline,
                          ),
                          const SizedBox(width: 8),
                          Flexible(
                            child: Text(
                              context.l10n(
                                'Secure 256-bit SSL encrypted connection',
                                'محفوظ 256 بٹ SSL خفیہ کردہ کنکشن',
                              ),
                              textAlign: TextAlign.center,
                              style: const TextStyle(
                                fontSize: 12,
                                color: AppColors.outline,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 8),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _LoginHero extends StatelessWidget {
  const _LoginHero();

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 309,
      width: double.infinity,
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0x0D1B4332), Color(0x00F9FAF6)],
        ),
      ),
      child: Stack(
        children: [
          PositionedDirectional(
            top: 8,
            end: 12,
            child: const LanguageToggleButton(compact: true),
          ),
          Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Container(
                  width: 80,
                  height: 80,
                  decoration: BoxDecoration(
                    color: AppColors.primaryContainer,
                    borderRadius: BorderRadius.circular(16),
                    boxShadow: const [
                      BoxShadow(
                        color: Color(0x1F1B4332),
                        blurRadius: 24,
                        offset: Offset(0, 8),
                      ),
                    ],
                  ),
                  child: const Icon(
                    Icons.agriculture,
                    size: 42,
                    color: Color(0xFF86AF99),
                  ),
                ),
                const SizedBox(height: 16),
                Text(
                  context.l10n('Roshan Khet', 'روشن کھیت'),
                  style: const TextStyle(
                    fontSize: 28,
                    height: 36 / 28,
                    fontWeight: FontWeight.w700,
                    color: AppColors.primary,
                  ),
                ),
                const SizedBox(height: 8),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 40),
                  child: Text(
                    context.l10n(
                      'Empowering farmers with modern digital stewardship.',
                      'جدید ڈیجیٹل رہنمائی کے ساتھ کسانوں کی خودمختاری۔',
                    ),
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      fontSize: 16,
                      height: 1.5,
                      color: AppColors.textSecondary,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _LoginCard extends StatelessWidget {
  const _LoginCard({
    required this.formKey,
    required this.emailController,
    required this.passwordController,
    required this.obscurePassword,
    required this.isLoading,
    required this.onTogglePassword,
    required this.onLogin,
    required this.onGoogleSignIn,
  });

  final GlobalKey<FormState> formKey;
  final TextEditingController emailController;
  final TextEditingController passwordController;
  final bool obscurePassword;
  final bool isLoading;
  final VoidCallback onTogglePassword;
  final VoidCallback onLogin;
  final VoidCallback onGoogleSignIn;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(32),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.border.withValues(alpha: .3)),
        boxShadow: const [
          BoxShadow(
            color: Color(0x0F1B4332),
            blurRadius: 32,
            offset: Offset(0, 12),
          ),
        ],
      ),
      child: Column(
        children: [
          Form(
            key: formKey,
      autovalidateMode: AutovalidateMode.onUserInteraction,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _FieldLabel(context.l10n('Email Address', 'ای میل ایڈریس')),
                const SizedBox(height: 8),
                TextFormField(
                  controller: emailController,
                  textInputAction: TextInputAction.next,
                  keyboardType: TextInputType.emailAddress,
                  maxLength: 41,
                  decoration: const InputDecoration(
                    hintText: 'example@gmail.com',
                    prefixIcon: Icon(Icons.person_outline),
                  ),
                  validator: InputValidators.email,
                ),
                const SizedBox(height: 16),
                _FieldLabel(context.l10n('Password', 'پاس ورڈ')),
                const SizedBox(height: 8),
                TextFormField(
                  controller: passwordController,
                  textInputAction: TextInputAction.done,
                  obscureText: obscurePassword,
                  decoration: InputDecoration(
                    hintText: '••••••••',
                    prefixIcon: const Icon(Icons.lock_outline),
                    suffixIcon: IconButton(
                      tooltip: obscurePassword
                          ? context.l10n('Show password', 'پاس ورڈ دکھائیں')
                          : context.l10n('Hide password', 'پاس ورڈ چھپائیں'),
                      onPressed: onTogglePassword,
                      icon: Icon(
                        obscurePassword
                            ? Icons.visibility_outlined
                            : Icons.visibility_off_outlined,
                      ),
                    ),
                  ),
                  validator: (value) =>
                      value == null || value.isEmpty
                          ? context.l10n('Required', 'لازمی ہے')
                          : null,
                ),
                Align(
                  alignment: AlignmentDirectional.centerEnd,
                  child: TextButton(
                    onPressed: () => Navigator.of(
                      context,
                    ).pushNamed(RouteNames.forgotPassword),
                    style: TextButton.styleFrom(
                      foregroundColor: AppColors.accentDark,
                      padding: const EdgeInsets.symmetric(vertical: 8),
                    ),
                    child: Text(
                      context.l10n('Forgot Password?', 'پاس ورڈ بھول گئے؟'),
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 8),
                AppButton(
                  label: context.l10n('Sign In', 'سائن ان کریں'),
                  onPressed: onLogin,
                  isLoading: isLoading,
                  trailingIcon: Icons.arrow_forward,
                ),
              ],
            ),
          ),
          const SizedBox(height: 32),
          Row(
            children: [
              const Expanded(child: Divider(color: AppColors.border)),
              Flexible(
                flex: 3,
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  child: Text(
                    context.l10n('OR CONTINUE WITH', 'یا اس کے ساتھ جاری رکھیں'),
                    textAlign: TextAlign.center,
                    style: const TextStyle(fontSize: 12, color: AppColors.outline),
                  ),
                ),
              ),
              const Expanded(child: Divider(color: AppColors.border)),
            ],
          ),
          const SizedBox(height: 32),
          Row(
            children: [
              Expanded(
                child: _SocialButton(
                  asset: 'assets/images/google-logo.png',
                  label: context.l10n('Google', 'گوگل'),
                  onPressed: isLoading ? null : onGoogleSignIn,
                ),
              ),
            ],
          ),
          const SizedBox(height: 32),
          Wrap(
            alignment: WrapAlignment.center,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Text(
                context.l10n("Don't have an account? ", 'اکاؤنٹ نہیں ہے؟ '),
                style: const TextStyle(fontSize: 16, color: AppColors.textSecondary),
              ),
              TextButton(
                onPressed: () => Navigator.of(context).push(
                  MaterialPageRoute(builder: (_) => const RegisterScreen()),
                ),
                style: TextButton.styleFrom(
                  foregroundColor: AppColors.accentDark,
                  padding: const EdgeInsets.symmetric(horizontal: 2),
                ),
                child: Text(
                  context.l10n('Register Now', 'ابھی رجسٹر کریں'),
                  style: const TextStyle(fontWeight: FontWeight.w600),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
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
        height: 20 / 14,
        fontWeight: FontWeight.w600,
        color: AppColors.textSecondary,
      ),
    ),
  );
}

class _SocialButton extends StatelessWidget {
  const _SocialButton({
    this.asset,
    required this.label,
    required this.onPressed,
  });
  final String? asset;
  final String label;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) => SizedBox(
    height: 50,
    child: OutlinedButton.icon(
      onPressed: onPressed,
      icon: asset != null
          ? Image.asset(asset!, width: 20, height: 20)
          : const Icon(Icons.login, color: AppColors.primary),
      label: Text(
        label,
        style: const TextStyle(
          color: AppColors.textPrimary,
          fontWeight: FontWeight.w600,
        ),
      ),
      style: OutlinedButton.styleFrom(
        backgroundColor: AppColors.surfaceLow,
        side: const BorderSide(color: AppColors.border),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
      ),
    ),
  );
}
