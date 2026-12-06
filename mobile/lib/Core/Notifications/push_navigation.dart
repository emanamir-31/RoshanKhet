/// Defers cold-start taps until authentication/profile restoration has finished.
/// Notification data never selects arbitrary routes or bypasses sign-in.
class PushNavigation {
  PushNavigation({required this.currentUid, required this.openInbox});
  final String? Function() currentUid;
  final void Function() openInbox;
  bool _ready = false;
  Map<String, dynamic>? _pending;

  bool canDisplay(Map<String, dynamic> data) {
    final uid = currentUid();
    final recipient = data['recipient_uid']?.toString() ?? '';
    return _ready && uid != null && (recipient.isEmpty || recipient == uid);
  }

  void receiveTap(Map<String, dynamic> data) {
    _pending = Map<String, dynamic>.from(data);
    _flush();
  }

  void setReady(bool ready) {
    _ready = ready;
    _flush();
  }

  void signedOut() {
    _pending = null;
    _ready = false;
  }

  void _flush() {
    if (!_ready || _pending == null || currentUid() == null) return;
    final data = _pending!;
    _pending = null;
    if (canDisplay(data)) openInbox();
  }
}
