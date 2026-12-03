import 'package:firebase_auth/firebase_auth.dart';

import '../models/app_user.dart';
import 'app_failure.dart';
import 'firestore_service.dart';

abstract interface class AuthService {
  Stream<AppUser?> get authStateChanges;
  Future<void> signIn({required String email, required String password});
  Future<void> register({
    required String name,
    required String email,
    required String password,
  });
  Future<void> sendPasswordReset(String email);
  Future<void> signOut();
}

class FirebaseAuthService implements AuthService {
  FirebaseAuthService({FirebaseAuth? auth, ProfileService? firestoreService})
    : _auth = auth ?? FirebaseAuth.instance,
      _firestore = firestoreService ?? FirestoreService();

  final FirebaseAuth _auth;
  final ProfileService _firestore;

  @override
  Stream<AppUser?> get authStateChanges => _auth.userChanges().map((user) {
    if (user == null) return null;
    return AppUser(
      uid: user.uid,
      email: user.email ?? '',
      name: user.displayName ?? '',
    );
  });

  @override
  Future<void> signIn({required String email, required String password}) async {
    try {
      await _auth.signInWithEmailAndPassword(
        email: email.trim().toLowerCase(),
        password: password,
      );
    } on FirebaseAuthException catch (error) {
      throw AppFailure(_authMessage(error.code));
    }
  }

  @override
  Future<void> register({
    required String name,
    required String email,
    required String password,
  }) async {
    UserCredential credential;
    try {
      credential = await _auth.createUserWithEmailAndPassword(
        email: email.trim().toLowerCase(),
        password: password,
      );
      final createdUser = credential.user;
      if (createdUser == null) {
        throw const AppFailure(
          'Account creation did not return a user. Please try again.',
        );
      }
      await createdUser.updateDisplayName(name.trim());
      await createdUser.reload();
    } on FirebaseAuthException catch (error) {
      throw AppFailure(_authMessage(error.code));
    }

    final user = _auth.currentUser;
    if (user == null) {
      throw const AppFailure(
        'Account created, but the signed-in user could not be loaded. Sign in again.',
      );
    }
    final userEmail = user.email;
    if (userEmail == null) {
      throw const AppFailure(
        'Your account has no email address. Contact support before continuing.',
      );
    }
    try {
      await _firestore.createProfile(
        UserProfile(
          uid: user.uid,
          name: name.trim(),
          email: userEmail,
          paymentNote: '',
        ),
      );
    } on AppFailure {
      rethrow;
    } on FirebaseException catch (error) {
      throw AppFailure(_firestoreMessage(error.code));
    }
  }

  @override
  Future<void> sendPasswordReset(String email) async {
    try {
      await _auth.sendPasswordResetEmail(email: email.trim().toLowerCase());
    } on FirebaseAuthException catch (error) {
      throw AppFailure(_authMessage(error.code));
    }
  }

  @override
  Future<void> signOut() async {
    try {
      await _auth.signOut();
    } on FirebaseAuthException catch (error) {
      throw AppFailure(_authMessage(error.code));
    }
  }

  String _authMessage(String code) => switch (code) {
    'email-already-in-use' =>
      'An account already uses this email. Try signing in instead.',
    'invalid-email' => 'Enter a valid email address.',
    'invalid-credential' ||
    'wrong-password' ||
    'user-not-found' => 'Email or password is incorrect.',
    'weak-password' => 'Choose a stronger password with at least 8 characters.',
    'user-disabled' => 'This account has been disabled. Contact support.',
    'too-many-requests' => 'Too many attempts. Wait a little and try again.',
    'network-request-failed' =>
      'No connection. Check your internet and try again.',
    'operation-not-allowed' =>
      'Email and password sign-in is disabled in Firebase Authentication.',
    _ => 'Authentication failed ($code). Please try again.',
  };

  String _firestoreMessage(String code) => switch (code) {
    'permission-denied' =>
      'Your profile could not be saved. Check the Firestore security rules.',
    'unavailable' => 'Firestore is temporarily unavailable. Check your connection and try again.',
    _ =>
      'Your account was created, but profile setup failed ($code). Sign in again to retry.',
  };
}
