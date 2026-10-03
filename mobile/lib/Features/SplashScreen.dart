import 'package:flutter/material.dart';
import '../Core/Constants/AppColors.dart';
import '../Core/Network/ApiClient.dart';
import '../Core/Routing/RouteNames.dart';

class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key, this.serverCheck});
  final Future<bool> Function()? serverCheck;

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
    final available = await (widget.serverCheck?.call() ?? ApiClient().isServerAvailable());
    if (!mounted) return;
    if (available) {
      Navigator.of(context).pushReplacementNamed(RouteNames.language);
      return;
    }
    setState(() {
      _checking = false;
      _serverUnavailable = true;
    });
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
            const Text(
              'Roshan Khet',
              style: TextStyle(
                color: Color(0xFF0F2E22),
                fontSize: 28,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 28),
            if (_checking)
              const CircularProgressIndicator(color: AppColors.primary)
            else if (_serverUnavailable) ...[
              const Padding(
                padding: EdgeInsets.symmetric(horizontal: 32),
                child: Text(
                  'The RoshanKhet server is unavailable. Start the backend and try again.',
                  textAlign: TextAlign.center,
                  style: TextStyle(color: AppColors.textSecondary),
                ),
              ),
              const SizedBox(height: 16),
              FilledButton.icon(
                onPressed: _checkServer,
                icon: const Icon(Icons.refresh),
                label: const Text('Retry connection'),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
