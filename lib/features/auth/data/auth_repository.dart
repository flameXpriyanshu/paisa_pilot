import 'package:equatable/equatable.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:google_sign_in/google_sign_in.dart';

/// The signed-in user, as the app needs it. Firebase owns user accounts;
/// the server only ever sees the `uid` inside the ID token.
class AppUser extends Equatable {
  const AppUser({required this.uid, this.email, this.displayName});

  final String uid;
  final String? email;
  final String? displayName;

  /// "Priya" from "Priya Sharma", or "priya" from "priya@example.com".
  String get firstName {
    final name = displayName?.trim();
    if (name != null && name.isNotEmpty) {
      return name.split(RegExp(r'\s+')).first;
    }
    final mail = email;
    if (mail != null && mail.contains('@')) return mail.split('@').first;
    return 'there';
  }

  @override
  List<Object?> get props => [uid, email, displayName];
}

/// Thrown when the user closes the Google account picker. Not an error.
class AuthCancelledException implements Exception {
  const AuthCancelledException();
}

/// Everything the app needs from sign-in. AuthCubit depends on this
/// interface, so tests can replace it with a mock.
abstract interface class AuthRepository {
  /// Emits the current user right away, then on every sign-in or sign-out.
  Stream<AppUser?> authStateChanges();

  Future<void> initialize();
  Future<void> signInWithGoogle();
  Future<void> signInWithEmail(String email, String password);
  Future<void> createAccount(String email, String password);
  Future<void> signOut();

  /// The Firebase ID token the server verifies. Null when signed out.
  Future<String?> idToken({bool forceRefresh = false});
}

/// [AuthRepository] backed by Firebase Auth and Google Sign-In.
class FirebaseAuthRepository implements AuthRepository {
  FirebaseAuthRepository({
    FirebaseAuth? auth,
    GoogleSignIn? googleSignIn,
    String? googleServerClientId,
  }) : _auth = auth ?? FirebaseAuth.instance,
       _google = googleSignIn ?? GoogleSignIn.instance,
       _serverClientId = googleServerClientId;

  final FirebaseAuth _auth;
  final GoogleSignIn _google;
  final String? _serverClientId;

  @override
  Future<void> initialize() => _google.initialize(
    serverClientId: (_serverClientId?.isEmpty ?? true) ? null : _serverClientId,
  );

  @override
  Stream<AppUser?> authStateChanges() => _auth.authStateChanges().map(
    (user) => user == null
        ? null
        : AppUser(
            uid: user.uid,
            email: user.email,
            displayName: user.displayName,
          ),
  );

  @override
  Future<void> signInWithGoogle() async {
    final GoogleSignInAccount account;
    try {
      account = await _google.authenticate();
    } on GoogleSignInException catch (e) {
      if (e.code == GoogleSignInExceptionCode.canceled) {
        throw const AuthCancelledException();
      }
      rethrow;
    }
    // Trade Google's ID token for a Firebase session.
    final credential = GoogleAuthProvider.credential(
      idToken: account.authentication.idToken,
    );
    await _auth.signInWithCredential(credential);
  }

  @override
  Future<void> signInWithEmail(String email, String password) =>
      _auth.signInWithEmailAndPassword(email: email, password: password);

  @override
  Future<void> createAccount(String email, String password) =>
      _auth.createUserWithEmailAndPassword(email: email, password: password);

  @override
  Future<void> signOut() async {
    try {
      await _google.signOut();
    } catch (_) {
      // Not signed in with Google; nothing to do.
    }
    await _auth.signOut();
  }

  @override
  Future<String?> idToken({bool forceRefresh = false}) async =>
      _auth.currentUser?.getIdToken(forceRefresh);
}
