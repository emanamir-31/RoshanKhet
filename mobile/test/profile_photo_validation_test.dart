import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:roshan_khet/Core/Network/ProfileService.dart';

void main() {
  test('accepts supported image signatures with matching extensions', () {
    expect(
      () => ProfileService.validatePhoto(
        Uint8List.fromList([0xff, 0xd8, 0xff]),
        'profile.jpg',
      ),
      returnsNormally,
    );
    expect(
      () => ProfileService.validatePhoto(
        Uint8List.fromList([0x89, 0x50, 0x4e, 0x47, 0x0d, 0x0a, 0x1a, 0x0a]),
        'profile.png',
      ),
      returnsNormally,
    );
    expect(
      () => ProfileService.validatePhoto(
        Uint8List.fromList([
          0x52, 0x49, 0x46, 0x46, 0, 0, 0, 0, 0x57, 0x45, 0x42, 0x50,
        ]),
        'profile.webp',
      ),
      returnsNormally,
    );
  });

  test('rejects mismatched and unsupported image types', () {
    expect(
      () => ProfileService.validatePhoto(
        Uint8List.fromList([0xff, 0xd8, 0xff]),
        'profile.png',
      ),
      throwsA(isA<ProfilePhotoException>()),
    );
    expect(
      () => ProfileService.validatePhoto(
        Uint8List.fromList([0xff, 0xd8, 0xff]),
        'profile.gif',
      ),
      throwsA(isA<ProfilePhotoException>()),
    );
  });

  test('rejects empty and oversized profile photos', () {
    expect(
      () => ProfileService.validatePhoto(Uint8List(0), 'profile.jpg'),
      throwsA(isA<ProfilePhotoException>()),
    );
    expect(
      () => ProfileService.validatePhoto(
        Uint8List(5 * 1024 * 1024 + 1),
        'profile.jpg',
      ),
      throwsA(isA<ProfilePhotoException>()),
    );
  });
}
