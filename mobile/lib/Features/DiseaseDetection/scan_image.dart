import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

/// Uses the selected bytes on every platform, including browser blob uploads.
class ScanImage extends StatelessWidget {
  const ScanImage({
    super.key,
    required this.imagePath,
    this.bytes,
    this.height,
    this.width,
    this.fit = BoxFit.cover,
  });

  final String imagePath;
  final Uint8List? bytes;
  final double? height;
  final double? width;
  final BoxFit fit;

  @override
  Widget build(BuildContext context) {
    final uri = Uri.tryParse(imagePath);
    if (bytes == null &&
        uri != null &&
        (uri.scheme == 'https' || uri.scheme == 'http')) {
      return Image.network(
        imagePath,
        height: height,
        width: width,
        fit: fit,
        webHtmlElementStrategy: WebHtmlElementStrategy.fallback,
        errorBuilder: (_, _, _) => const Icon(Icons.broken_image_outlined),
      );
    }
    Widget render(Uint8List data) => Image.memory(
      data,
      height: height,
      width: width,
      fit: fit,
      errorBuilder: (_, _, _) => const Text('Image preview unavailable'),
    );

    if (bytes != null) return render(bytes!);
    return FutureBuilder<Uint8List>(
      future: XFile(imagePath).readAsBytes(),
      builder: (context, snapshot) {
        if (snapshot.hasError) return const Text('Image preview unavailable');
        if (snapshot.hasData) return render(snapshot.data!);
        return SizedBox(
          height: height,
          width: width,
          child: const Center(child: CircularProgressIndicator()),
        );
      },
    );
  }
}
