import 'dart:async';

import 'package:flutter/material.dart';

import '../../Core/Constants/AppColors.dart';
import '../../Core/Widgets/prototype_widgets.dart';

enum _ScanState { ready, validating, scanning, result }

class ScanScreen extends StatefulWidget {
  const ScanScreen({super.key});
  @override
  State<ScanScreen> createState() => _ScanScreenState();
}

class _ScanScreenState extends State<ScanScreen> {
  _ScanState _state = _ScanState.ready;
  bool _flashOn = false;
  Timer? _timer;

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  void _startScan() {
    setState(() => _state = _ScanState.validating);
    _timer = Timer(const Duration(milliseconds: 700), () {
      if (!mounted) {
        return;
      }
      setState(() => _state = _ScanState.scanning);
      _timer = Timer(const Duration(seconds: 2), () {
        if (mounted) setState(() => _state = _ScanState.result);
      });
    });
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: ScreenHeader(
      title: 'Scan Crop',
      actions: [
        IconButton(
          tooltip: 'Toggle flash',
          onPressed: () => setState(() => _flashOn = !_flashOn),
          icon: Icon(
            _flashOn ? Icons.flash_on : Icons.flash_off,
            color: _flashOn ? AppColors.accentDark : null,
          ),
        ),
      ],
    ),
    body: AnimatedSwitcher(
      duration: const Duration(milliseconds: 300),
      child: _content(context),
    ),
  );

  Widget _content(BuildContext context) {
    if (_state == _ScanState.result) {
      return _ResultView(
        onScanAgain: () => setState(() => _state = _ScanState.ready),
      );
    }
    return ListView(
      key: ValueKey(_state),
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 28),
      children: [
        AspectRatio(
          aspectRatio: 3 / 4,
          child: Container(
            constraints: const BoxConstraints(maxHeight: 520),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(12),
              gradient: const LinearGradient(
                colors: [Color(0xFF6A8E54), Color(0xFF274E3D)],
              ),
              border: Border.all(color: AppColors.border, width: 2),
            ),
            child: Stack(
              children: [
                Positioned.fill(
                  child: Image.asset(
                    'assets/images/scan-wheat-leaf.jpg',
                    fit: BoxFit.cover,
                  ),
                ),
                ..._corners,
                if (_state == _ScanState.scanning) const _ScanLine(),
                Positioned(
                  left: 24,
                  right: 24,
                  bottom: 28,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 10,
                    ),
                    decoration: BoxDecoration(
                      color: AppColors.primary.withValues(alpha: .82),
                      borderRadius: BorderRadius.circular(30),
                    ),
                    child: Text(
                      _state == _ScanState.validating
                          ? 'Checking image quality…'
                          : _state == _ScanState.scanning
                          ? 'AI analysis in progress…'
                          : 'Focus on leaf surface',
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 20),
        Text(
          _state == _ScanState.ready
              ? 'Place the wheat leaf within the frame for scanning'
              : 'Please keep the image steady',
          textAlign: TextAlign.center,
          style: const TextStyle(
            fontSize: 20,
            fontWeight: FontWeight.w700,
            color: AppColors.primary,
          ),
        ),
        const SizedBox(height: 8),
        const Text(
          'The prototype simulates detection of Rust, Smut, or Blight.',
          textAlign: TextAlign.center,
          style: TextStyle(color: AppColors.textSecondary),
        ),
        const SizedBox(height: 24),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceAround,
          children: [
            _RoundAction(
              icon: Icons.photo_library_outlined,
              label: 'Gallery',
              onTap: _state == _ScanState.ready ? _startScan : null,
            ),
            SizedBox(
              width: 76,
              height: 76,
              child: FilledButton(
                onPressed: _state == _ScanState.ready ? _startScan : null,
                style: FilledButton.styleFrom(
                  shape: const CircleBorder(),
                  padding: EdgeInsets.zero,
                  backgroundColor: AppColors.primaryContainer,
                  side: const BorderSide(color: Colors.white, width: 5),
                ),
                child: _state == _ScanState.ready
                    ? const Icon(Icons.center_focus_strong, size: 34)
                    : const SizedBox(
                        width: 28,
                        height: 28,
                        child: CircularProgressIndicator(
                          strokeWidth: 3,
                          color: Colors.white,
                        ),
                      ),
              ),
            ),
            _RoundAction(
              icon: Icons.help_center_outlined,
              label: 'Guide',
              onTap: () => showDialog<void>(
                context: context,
                builder: (_) => const AlertDialog(
                  title: Text('Scanning guide'),
                  content: Text(
                    'Use natural light, keep one leaf in frame, and avoid blur or heavy shadows.',
                  ),
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }

  static const _corners = [
    Positioned(top: 20, left: 20, child: _Corner(turns: 0)),
    Positioned(top: 20, right: 20, child: _Corner(turns: 1)),
    Positioned(bottom: 20, right: 20, child: _Corner(turns: 2)),
    Positioned(bottom: 20, left: 20, child: _Corner(turns: 3)),
  ];
}

class _Corner extends StatelessWidget {
  const _Corner({required this.turns});
  final int turns;
  @override
  Widget build(BuildContext context) => RotatedBox(
    quarterTurns: turns,
    child: Container(
      width: 40,
      height: 40,
      decoration: const BoxDecoration(
        border: Border(
          top: BorderSide(color: AppColors.primaryLight, width: 4),
          left: BorderSide(color: AppColors.primaryLight, width: 4),
        ),
      ),
    ),
  );
}

class _ScanLine extends StatelessWidget {
  const _ScanLine();
  @override
  Widget build(BuildContext context) => Center(
    child: Container(
      margin: const EdgeInsets.symmetric(horizontal: 20),
      height: 2,
      color: AppColors.primaryLight,
    ),
  );
}

class _RoundAction extends StatelessWidget {
  const _RoundAction({
    required this.icon,
    required this.label,
    required this.onTap,
  });
  final IconData icon;
  final String label;
  final VoidCallback? onTap;
  @override
  Widget build(BuildContext context) => InkWell(
    onTap: onTap,
    borderRadius: BorderRadius.circular(40),
    child: Padding(
      padding: const EdgeInsets.all(6),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          CircleAvatar(
            radius: 24,
            backgroundColor: AppColors.surfaceHigh,
            child: Icon(icon, color: AppColors.primary),
          ),
          const SizedBox(height: 5),
          Text(
            label,
            style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
          ),
        ],
      ),
    ),
  );
}

class _ResultView extends StatelessWidget {
  const _ResultView({required this.onScanAgain});
  final VoidCallback onScanAgain;
  @override
  Widget build(BuildContext context) => ListView(
    padding: const EdgeInsets.all(16),
    children: [
      Container(
        height: 180,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(12),
          image: const DecorationImage(
            image: AssetImage('assets/images/scan-wheat-leaf.jpg'),
            fit: BoxFit.cover,
          ),
        ),
      ),
      const SizedBox(height: 16),
      const PrototypeNotice(
        message: 'Image quality: Good • Leaf is clear and well lit',
        icon: Icons.check_circle_outline,
      ),
      const SizedBox(height: 16),
      const TonalCard(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Yellow Rust',
              style: TextStyle(
                fontSize: 26,
                fontWeight: FontWeight.w700,
                color: AppColors.primary,
              ),
            ),
            SizedBox(height: 4),
            Text(
              '92% confidence • Moderate severity',
              style: TextStyle(
                color: AppColors.error,
                fontWeight: FontWeight.w600,
              ),
            ),
            Divider(height: 28),
            Text('Symptoms', style: TextStyle(fontWeight: FontWeight.w700)),
            SizedBox(height: 6),
            Text(
              'Yellow-orange stripes along the leaf veins with early powdery pustules.',
            ),
            SizedBox(height: 18),
            Text(
              'Recommended treatment',
              style: TextStyle(fontWeight: FontWeight.w700),
            ),
            SizedBox(height: 6),
            Text(
              'Isolate affected plants, avoid overhead irrigation, and consult a local agronomist before applying an approved fungicide.',
            ),
          ],
        ),
      ),
      const SizedBox(height: 16),
      FilledButton.icon(
        onPressed: onScanAgain,
        icon: const Icon(Icons.refresh),
        label: const Text('Scan Another Leaf'),
      ),
      const SizedBox(height: 8),
      OutlinedButton.icon(
        onPressed: () => ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Mock report saved to history')),
        ),
        icon: const Icon(Icons.bookmark_add_outlined),
        label: const Text('Save Report'),
      ),
    ],
  );
}
