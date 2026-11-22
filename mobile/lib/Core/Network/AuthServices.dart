import 'package:firebase_auth/firebase_auth.dart';
import 'package:google_sign_in/google_sign_in.dart';
import '../Config/auth_environment.dart';
import 'DeviceTokenService.dart';
import 'ApiClient.dart';
import '../../Features/Buyer/CartStore.dart';
import '../Validation/input_validators.dart';

class AuthService {
  final FirebaseAuth _auth = FirebaseAuth.instance;

  final GoogleSignIn _googleSignIn = GoogleSignIn(
    serverClientId: '312187950549-689c60gobl37fd9puumgchv15kr665c4.apps.googleusercontent.com',
  );

  Future<User?> register({required String email, required String password}) async {
    AuthEnvironment.ensureAuthOperationAllowed();
    final credential = await _auth.createUserWithEmailAndPassword(
      email: InputValidators.normalizeEmail(email),
      password: password,
    );
    return credential.user;
  }

  Future<User?> login({required String email, required String password}) async {
    AuthEnvironment.ensureAuthOperationAllowed();
    final credential = await _auth.signInWithEmailAndPassword(
      email: InputValidators.normalizeEmail(email),
      password: password,
    );
    return credential.user;
  }

  Future<User?> signInWithGoogle() async {
    AuthEnvironment.ensureAuthOperationAllowed();
    try {
      final GoogleSignInAccount? googleUser = await _googleSignIn.signIn();
      if (googleUser == null) return null;

      final GoogleSignInAuthentication googleAuth = await googleUser.authentication;

      final credential = GoogleAuthProvider.credential(
        accessToken: googleAuth.accessToken,
        idToken: googleAuth.idToken,
      );

      final userCredential = await _auth.signInWithCredential(credential);
      return userCredential.user;
    } catch (e) {
      rethrow;
    }
  }

  Future<String?> getIdToken() async {
    final user = _auth.currentUser;
    if (user == null) return null;
    return await user.getIdToken();
  }

  Future<void> logout() async {
    // Optional integrations must not prevent Firebase logout.
    try {
      await PushTokenService().deactivateCurrentToken().timeout(const Duration(seconds: 5));
    } catch (_) { /* Best-effort push cleanup. */ }
    await _auth.signOut();
    ApiClient().clearSession();
    CartStore.instance.clear();
    try {
      await _googleSignIn.signOut().timeout(const Duration(seconds: 5));
    } catch (_) { /* Google may be unavailable on this platform. */ }
  }

  User? get currentUser => _auth.currentUser;
}
