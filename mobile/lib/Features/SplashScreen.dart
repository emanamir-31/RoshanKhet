import 'package:flutter/material.dart';
import 'package:dio/dio.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../Core/Constants/AppColors.dart';
import '../Core/Localization/app_language.dart';
import '../Core/Network/ApiClient.dart';
import '../Core/Network/ProfileService.dart';
import '../Core/Routing/RouteNames.dart';

class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key, this.serverCheck, this.restoreRole});
  final Future<bool> Function()? serverCheck;
  final Future<String?> Function()? restoreRole;

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> {
  bool _checking = true;
  bool _serverUnavailable = false;

  @override
  void initState() {
    super.initState();
    _checkServer();
  }

  Future<void> _checkServer() async {
    setState(() {
      _checking = true;
      _serverUnavailable = false;
    });
    final available =
        await (widget.serverCheck?.call() ?? ApiClient().isServerAvailable());
    if (!mounted) return;
    if (available) {
      try {
        final role = widget.restoreRole != null
            ? await widget.restoreRole!()
            : await _restoreRole();
        if (!mounted) return;
        if (role == 'farmer' || role == 'buyer') {
          Navigator.of(context).pushReplacementNamed(
            role == 'buyer' ? RouteNames.buyerHome : RouteNames.dashboard,
          );
          return;
        }
      } on DioException catch (error) {
        if (error.response?.statusCode == 401 ||
            error.response?.statusCode == 403) {
          await FirebaseAuth.instance.signOut();
          if (!mounted) return;
          Navigator.of(context).pushReplacementNamed(RouteNames.login);
          return;
        }
        if (!mounted) return;
        setState(() {
          _checking = false;
          _serverUnavailable = true;
        });
        return;
      } catch (_) {
        if (!mounted) return;
        setState(() {
          _checking = false;
          _serverUnavailable = true;
        });
        return;
      }
      Navigator.of(context).pushReplacementNamed(RouteNames.language);
      return;
    }
    setState(() {
      _checking = false;
      _serverUnavailable = true;
    });
  }

  Future<String?> _restoreRole() async {
    final firebaseUser = await FirebaseAuth.instance.authStateChanges().first;
    if (firebaseUser == null) return null;
    final profile = await ProfileService().getMe();
    final role = (profile['role'] as String?)?.toLowerCase();
    return role == 'farmer' || role == 'buyer' ? role : null;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.primaryLight,
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            Image.asset(
              'assets/images/Logo.png',
              width: 150,
              height: 150,
              fit: BoxFit.cover,
            ),
            const SizedBox(height: 50),
            Text(
              context.l10n('Roshan Khet', 'روشن کھیت'),
              style: const TextStyle(
                color: Color(0xFF0F2E22),
                fontSize: 28,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 28),
            if (_checking)
              const CircularProgressIndicator(color: AppColors.primary)
            else if (_serverUnavailable) ...[
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 32),
                child: Text(
                  context.l10n(
                    'The RoshanKhet server is unavailable. Start the backend and try again.',
                    'روشن کھیت سرور دستیاب نہیں ہے۔ بیک اینڈ شروع کریں اور دوبارہ کوشش کریں۔',
                  ),
                  textAlign: TextAlign.center,
                  style: const TextStyle(color: AppColors.textSecondary),
                ),
              ),
              const SizedBox(height: 16),
              FilledButton.icon(
                onPressed: _checkServer,
                icon: const Icon(Icons.refresh),
                label: Text(context.l10n('Retry connection', 'دوبارہ رابطہ کریں')),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
