import 'dart:typed_data';
import 'package:flutter/material.dart';
import '../Constants/AppColors.dart';

class ProfileAvatar extends StatelessWidget {
  const ProfileAvatar({super.key, this.imageUrl, this.bytes, this.size = 88});
  final String? imageUrl;
  final Uint8List? bytes;
  final double size;

  Widget _placeholder() => ColoredBox(
    color: AppColors.primaryLight,
    child: Center(
      child: Icon(Icons.person, size: size / 2, color: AppColors.primary),
    ),
  );

  @override
  Widget build(BuildContext context) {
    final url = imageUrl?.trim() ?? '';
    final Widget image;
    if (bytes != null) {
      image = Image.memory(
        bytes!,
        fit: BoxFit.cover,
        errorBuilder: (_, _, _) => _placeholder(),
      );
    } else if (url.isNotEmpty) {
      image = Image.network(
        url,
        webHtmlElementStrategy: WebHtmlElementStrategy.fallback,
        fit: BoxFit.cover,
        errorBuilder: (_, _, _) => _placeholder(),
      );
    } else {
      image = _placeholder();
    }
    return ClipOval(
      child: SizedBox.square(dimension: size, child: image),
    );
  }
}
