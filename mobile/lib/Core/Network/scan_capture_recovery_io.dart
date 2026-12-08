import 'dart:convert';
import 'dart:io';

File get _intent => File(
  '${Directory.systemTemp.path}/roshan-khet-pending-disease-capture.json',
);

Future<void> rememberScanCapture(String source, String uid) async {
  await _intent.writeAsString(
    jsonEncode({
      'source': source,
      'uid': uid,
      'time': DateTime.now().millisecondsSinceEpoch,
    }),
    flush: true,
  );
}

Future<String?> pendingScanCapture(String uid) async {
  try {
    if (!await _intent.exists()) return null;
    final data = jsonDecode(await _intent.readAsString());
    final age = DateTime.now().millisecondsSinceEpoch - (data['time'] as int);
    if (data['uid'] == uid &&
        age >= 0 &&
        age <= const Duration(minutes: 30).inMilliseconds &&
        ['CAMERA', 'GALLERY'].contains(data['source'])) {
      return data['source'] as String;
    }
  } on Object {
    // Missing, expired or corrupt recovery metadata must not block a new scan.
  }
  await clearScanCapture();
  return null;
}

Future<void> clearScanCapture() async {
  try {
    if (await _intent.exists()) await _intent.delete();
  } on FileSystemException {
    // Android may have already cleared its temporary cache.
  }
}
