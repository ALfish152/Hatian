import 'package:cloud_firestore/cloud_firestore.dart';

import '../models/app_user.dart';
import 'app_failure.dart';

abstract interface class ProfileService {
  Stream<UserProfile?> watchProfile(String uid);
  Future<void> createProfile(UserProfile profile);
  Future<void> updatePaymentNote({
    required UserProfile profile,
    required String paymentNote,
  });
}

class FirestoreService implements ProfileService {
  FirestoreService({FirebaseFirestore? firestore})
    : _firestore = firestore ?? FirebaseFirestore.instance;

  final FirebaseFirestore _firestore;

  @override
  Stream<UserProfile?> watchProfile(String uid) {
    return _firestore.collection('users').doc(uid).snapshots().map((snapshot) {
      if (!snapshot.exists) return null;
      final data = snapshot.data();
      if (data == null) {
        throw const FormatException('The saved profile is empty.');
      }
      return UserProfile.fromMap(data);
    });
  }

  @override
  Future<void> createProfile(UserProfile profile) async {
    try {
      await _firestore
          .collection('users')
          .doc(profile.uid)
          .set(profile.toMap());
    } on FirebaseException catch (error) {
      throw AppFailure(_message(error.code));
    }
  }

  @override
  Future<void> updatePaymentNote({
    required UserProfile profile,
    required String paymentNote,
  }) async {
    try {
      await _firestore.collection('users').doc(profile.uid).update({
        'paymentNote': paymentNote.trim(),
      });
    } on FirebaseException catch (error) {
      throw AppFailure(_message(error.code));
    }
  }

  String _message(String code) => switch (code) {
    'permission-denied' =>
      'The profile could not be saved. Check your Firestore security rules.',
    'unavailable' => 'Firestore is temporarily unavailable. Check your connection and try again.',
    _ => 'The profile could not be saved ($code). Please try again.',
  };
}
