import 'dart:typed_data';
import 'package:crypto/crypto.dart';
import 'package:image/image.dart' as img;

class PreparedDiseaseImage {
  const PreparedDiseaseImage(this.bytes, this.name);
  final Uint8List bytes;
  final String name;
}

/// The same pixel/orientation/encoding path is used after both native pickers.
/// Run in an isolate so a full-size camera photo does not freeze the UI.
PreparedDiseaseImage prepareDiseaseImage(Uint8List input) {
  if (input.isEmpty) {
    throw const FormatException('The selected photo is empty.');
  }
  final decoded = img.decodeImage(input);
  if (decoded == null) {
    throw const FormatException(
      'This photo could not be decoded. Choose a JPEG, PNG or WebP photo.',
    );
  }
  var upright = img.bakeOrientation(decoded);
  upright.exif = img.ExifData();
  if (upright.width < 8 || upright.height < 8) {
    throw const FormatException('The photo is too small to analyze.');
  }
  const maxSide = 1600;
  if (upright.width > maxSide || upright.height > maxSide) {
    upright = upright.width >= upright.height
        ? img.copyResize(
            upright,
            width: maxSide,
            interpolation: img.Interpolation.average,
          )
        : img.copyResize(
            upright,
            height: maxSide,
            interpolation: img.Interpolation.average,
          );
  }
  final bytes = img.encodeJpg(upright, quality: 90);
  if (bytes.length > 5 * 1024 * 1024) {
    throw const FormatException(
      'The prepared photo exceeds the 5 MB upload limit.',
    );
  }
  return PreparedDiseaseImage(
    bytes,
    'scan-${sha256.convert(bytes).toString().substring(0, 16)}.jpg',
  );
}
