import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart';
import '../../Core/Network/disease_image_preparation.dart';
import '../../Core/Network/DiseaseService.dart';
import '../../Core/Network/scan_capture_recovery.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../../Core/Constants/AppColors.dart';
import '../../Core/Localization/app_language.dart';
import '../../Core/Localization/language_toggle_button.dart';
import '../../Core/Widgets/AppButton.dart';
import 'ImagePreviewScreen.dart';
import 'package:image_picker/image_picker.dart';
import 'DiagnosisHistoryScreen.dart';

class ScanIntroScreen extends StatefulWidget {
  const ScanIntroScreen({
    super.key,
    this.pickPhoto,
    this.preparePhoto,
    this.service,
    this.recoverPhoto,
  });
  final Future<XFile?> Function(ImageSource)? pickPhoto;
  final Future<PreparedDiseaseImage> Function(Uint8List)? preparePhoto;
  final DiseaseService? service;
  final Future<({XFile photo, ImageSource source})?> Function()? recoverPhoto;

  @override
  State<ScanIntroScreen> createState() => _ScanIntroScreenState();
}

class _ScanIntroScreenState extends State<ScanIntroScreen> {
  bool _picking = false;
  bool get _nativeAndroid =>
      !kIsWeb &&
      defaultTargetPlatform == TargetPlatform.android &&
      widget.pickPhoto == null;

  @override
  void initState() {
    super.initState();
    if (_nativeAndroid || widget.recoverPhoto != null) {
      _picking = true;
      WidgetsBinding.instance.addPostFrameCallback((_) => _recoverCapture());
    }
  }

  Future<void> _recoverCapture() async {
    if (!mounted) return;
    try {
      ({XFile photo, ImageSource source})? recovered;
      if (widget.recoverPhoto != null) {
        recovered = await widget.recoverPhoto!();
      } else {
        final uid = FirebaseAuth.instance.currentUser?.uid;
        final source = uid == null ? null : await pendingScanCapture(uid);
        if (source == null) return;
        final lost = await ImagePicker().retrieveLostData();
        if (lost.exception != null) throw lost.exception!;
        if (lost.files?.isNotEmpty == true) {
          recovered = (
            photo: lost.files!.first,
            source: source == 'CAMERA'
                ? ImageSource.camera
                : ImageSource.gallery,
          );
        }
      }
      if (recovered != null && mounted) {
        await _openPreview(recovered.photo, recovered.source);
      }
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
              'The interrupted camera photo could not be recovered. Please take another photo.',
            ),
          ),
        );
      }
    } finally {
      if (_nativeAndroid) await clearScanCapture();
      if (mounted) setState(() => _picking = false);
    }
  }

  Future<void> _openPreview(XFile picked, ImageSource source) async {
    final original = await picked.readAsBytes();
    final prepared = widget.preparePhoto != null
        ? await widget.preparePhoto!(original)
        : await compute(prepareDiseaseImage, original);
    if (!mounted) return;
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => ImagePreviewScreen(
          imagePath: picked.path,
          imageBytes: prepared.bytes,
          imageName: prepared.name,
          service: widget.service,
          captureSource: source == ImageSource.camera ? 'CAMERA' : 'GALLERY',
        ),
      ),
    );
  }

  Future<void> _pickImage(BuildContext context, ImageSource source) async {
    if (_picking) return;
    setState(() => _picking = true);
    try {
      final picker = ImagePicker();
      if (_nativeAndroid) {
        final uid = FirebaseAuth.instance.currentUser?.uid;
        if (uid != null) {
          await rememberScanCapture(
            source == ImageSource.camera ? 'CAMERA' : 'GALLERY',
            uid,
          );
        }
      }
      final picked = widget.pickPhoto != null
          ? await widget.pickPhoto!(source)
          : await picker.pickImage(
              source: source,
              preferredCameraDevice: CameraDevice.rear,
              requestFullMetadata: false,
            );
      if (picked == null) return;
      await _openPreview(picked, source);
    } catch (error) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              error is FormatException
                  ? error.message
                  : context.l10n(
                      'Could not open camera or gallery. Check permissions and retry.',
                      'کیمرہ یا گیلری نہیں کھل سکی۔ اجازتیں چیک کریں اور دوبارہ کوشش کریں۔',
                    ),
            ),
          ),
        );
      }
    } finally {
      if (_nativeAndroid) await clearScanCapture();
      if (mounted) setState(() => _picking = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.background,
        title: Text(context.l10n('Disease Scan', 'بیماری کی تشخیص')),
        actions: [
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 12),
            child: LanguageToggleButton(compact: true),
          ),
          IconButton(
            tooltip: context.l10n('Diagnosis history', 'تشخیص کی تاریخ'),
            icon: const Icon(Icons.history),
            onPressed: () => Navigator.of(context).push(
              MaterialPageRoute(builder: (_) => const DiagnosisHistoryScreen()),
            ),
          ),
        ],
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          physics: const BouncingScrollPhysics(),
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const SizedBox(height: 12),
                Center(
                  child: Container(
                    width: 140,
                    height: 140,
                    decoration: BoxDecoration(
                      color: AppColors.primaryLight,
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(
                      Icons.eco,
                      size: 64,
                      color: AppColors.primary,
                    ),
                  ),
                ),
                const SizedBox(height: 24),
                Text(
                  context.l10n(
                    'Scan Your Wheat Plant',
                    'اپنے گندم کے پودے کی جانچ کریں',
                  ),
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                    color: AppColors.textPrimary,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  context.l10n(
                    'Take or upload a clear photo of the affected leaf to detect possible diseases.',
                    'ممکنہ بیماریوں کی شناخت کے لیے متاثرہ پتے کی صاف تصویر لیں یا اپ لوڈ کریں۔',
                  ),
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    fontSize: 13,
                    color: AppColors.textSecondary,
                  ),
                ),
                const SizedBox(height: 24),

                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: AppColors.surface,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: AppColors.border),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        context.l10n(
                          'Photo Guidelines',
                          'تصویر لینے کی ہدایات',
                        ),
                        style: const TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 13,
                          color: AppColors.textPrimary,
                        ),
                      ),
                      const SizedBox(height: 10),
                      _GuidelineRow(
                        text: context.l10n(
                          'Use daylight for best results',
                          'بہترین نتائج کے لیے دن کی روشنی استعمال کریں',
                        ),
                      ),
                      _GuidelineRow(
                        text: context.l10n(
                          'Keep the leaf in focus',
                          'پتے کو فوکس میں رکھیں',
                        ),
                      ),
                      _GuidelineRow(
                        text: context.l10n(
                          'Avoid blurry photos',
                          'دھندلی تصاویر سے گریز کریں',
                        ),
                      ),
                      _GuidelineRow(
                        text: context.l10n(
                          'Include the affected leaf, stem and wheat head when possible',
                          'ممکن ہو تو متاثرہ پتا، تنا اور گندم کی بالی شامل کریں',
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 28),

                AppButton(
                  label: context.l10n('Take Photo', 'تصویر لیں'),
                  isLoading: _picking,
                  onPressed: _picking
                      ? null
                      : () => _pickImage(context, ImageSource.camera),
                ),
                const SizedBox(height: 12),
                AppButton(
                  label: context.l10n(
                    'Upload from Gallery',
                    'گیلری سے اپ لوڈ کریں',
                  ),
                  isOutlined: true,
                  onPressed: _picking
                      ? null
                      : () => _pickImage(context, ImageSource.gallery),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _GuidelineRow extends StatelessWidget {
  final String text;
  const _GuidelineRow({required this.text});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        children: [
          const Icon(Icons.check_circle, size: 16, color: AppColors.success),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              text,
              style: const TextStyle(
                fontSize: 12,
                color: AppColors.textSecondary,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
