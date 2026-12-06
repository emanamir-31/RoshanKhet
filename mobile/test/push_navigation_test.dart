import 'package:flutter_test/flutter_test.dart';
import 'package:roshan_khet/Core/Notifications/push_navigation.dart';

void main() {
  late String? uid;
  late int opened;
  late PushNavigation navigation;
  setUp(() {
    uid = 'farmer';
    opened = 0;
    navigation = PushNavigation(
      currentUid: () => uid,
      openInbox: () => opened++,
    );
  });

  test('cold-start tap waits for authentication and profile restoration', () {
    uid = null;
    navigation.receiveTap({'recipient_uid': 'farmer'});
    navigation.setReady(true);
    expect(opened, 0);
    uid = 'farmer';
    navigation.setReady(true);
    expect(opened, 1);
    navigation.setReady(true);
    expect(opened, 1);
  });
  test('another account cannot display or open an old notification', () {
    navigation.setReady(true);
    expect(navigation.canDisplay({'recipient_uid': 'buyer'}), isFalse);
    navigation.receiveTap({'recipient_uid': 'buyer'});
    expect(opened, 0);
  });
  test('signed-out users cannot display notifications', () {
    navigation.setReady(true);
    uid = null;
    expect(navigation.canDisplay({}), isFalse);
  });
  test('logout clears pending taps across account changes', () {
    navigation.receiveTap({'recipient_uid': 'farmer'});
    navigation.signedOut();
    uid = 'buyer';
    navigation.setReady(true);
    expect(opened, 0);
  });
  test('foreground display waits for a ready signed-in screen', () {
    expect(navigation.canDisplay({'recipient_uid': 'farmer'}), isFalse);
    navigation.setReady(true);
    expect(navigation.canDisplay({'recipient_uid': 'farmer'}), isTrue);
    navigation.receiveTap({
      'recipient_uid': 'farmer',
      'route': 'https://untrusted.example',
    });
    expect(
      opened,
      1,
    ); // Payloads can only open the existing notification inbox.
  });
}
