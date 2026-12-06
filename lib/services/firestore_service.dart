import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';

import '../models/app_user.dart';
import '../models/group.dart';
import 'app_failure.dart';

abstract interface class ProfileService {
  Stream<UserProfile?> watchProfile(String uid);
  Future<void> createProfile(UserProfile profile);
  Future<void> updatePaymentNote({
    required UserProfile profile,
    required String paymentNote,
  });
}

/// Group rooms: create, join by invite code, list, and member lookup.
abstract interface class GroupService {
  /// Groups the person belongs to, newest first.
  Stream<List<Group>> watchMyGroups(String uid);

  /// One group, live (null if it does not exist or access is denied).
  Stream<Group?> watchGroup(String groupId);

  /// Creates a group with a fresh invite code; [uid] becomes its first member.
  Future<Group> createGroup({required String name, required String uid});

  /// Adds [uid] to the group that owns [inviteCode].
  Future<Group> joinGroup({required String inviteCode, required String uid});

  /// Loads profiles for [memberIds]. Members without a readable profile are
  /// simply missing from the returned map (uid -> profile).
  Future<Map<String, UserProfile>> fetchMemberProfiles(List<String> memberIds);
}

class FirestoreService implements ProfileService, GroupService {
  FirestoreService({FirebaseFirestore? firestore})
    : _firestore = firestore ?? FirebaseFirestore.instance;

  final FirebaseFirestore _firestore;

  static const _writeTimeout = Duration(seconds: 15);

  // ---------------------------------------------------------------------------
  // users  (Member 1)
  // ---------------------------------------------------------------------------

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

  // ---------------------------------------------------------------------------
  // groups  (Member 2)
  // ---------------------------------------------------------------------------

  CollectionReference<Map<String, dynamic>> get _groups =>
      _firestore.collection('groups');

  Group _groupFromDoc(DocumentSnapshot<Map<String, dynamic>> doc) {
    final data = doc.data();
    if (data == null) {
      throw const FormatException('The saved group is empty.');
    }
    final created = data['createdAt'];
    return Group.fromMap(
      doc.id,
      data,
      createdAt: created is Timestamp ? created.toDate() : null,
    );
  }

  @override
  Stream<List<Group>> watchMyGroups(String uid) {
    // No orderBy on purpose: combining it with arrayContains needs a
    // composite index. The list is small, so we sort on the device instead.
    return _groups.where('memberIds', arrayContains: uid).snapshots().map((
      snapshot,
    ) {
      final groups = snapshot.docs.map(_groupFromDoc).toList();
      groups.sort((a, b) {
        // A null createdAt means the server timestamp has not arrived yet,
        // which only happens for a group created a moment ago -> newest.
        final left = a.createdAt ?? DateTime.now();
        final right = b.createdAt ?? DateTime.now();
        return right.compareTo(left);
      });
      return groups;
    });
  }

  @override
  Stream<Group?> watchGroup(String groupId) {
    return _groups
        .doc(groupId)
        .snapshots()
        .map((snapshot) => snapshot.exists ? _groupFromDoc(snapshot) : null);
  }

  Future<String> _newUniqueInviteCode() async {
    for (var attempt = 0; attempt < 5; attempt++) {
      final code = generateInviteCode();
      final existing = await _groups
          .where('inviteCode', isEqualTo: code)
          .limit(1)
          .get();
      if (existing.docs.isEmpty) return code;
    }
    throw const AppFailure('Could not create an invite code. Please try again.');
  }

  @override
  Future<Group> createGroup({required String name, required String uid}) async {
    final cleanName = name.trim();
    if (cleanName.length < 2 || cleanName.length > 40) {
      throw const AppFailure('Group names need 2 to 40 characters.');
    }
    try {
      final code = await _newUniqueInviteCode().timeout(_writeTimeout);
      final ref = _groups.doc();
      await ref
          .set({
            'id': ref.id,
            'name': cleanName,
            'inviteCode': code,
            'memberIds': [uid],
            'createdBy': uid,
            'createdAt': FieldValue.serverTimestamp(),
          })
          .timeout(_writeTimeout);
      return Group(
        id: ref.id,
        name: cleanName,
        inviteCode: code,
        memberIds: [uid],
        createdBy: uid,
        createdAt: DateTime.now(),
      );
    } on TimeoutException {
      throw const AppFailure(_slowMessage);
    } on FirebaseException catch (error) {
      throw AppFailure(_groupMessage(error.code));
    }
  }

  @override
  Future<Group> joinGroup({
    required String inviteCode,
    required String uid,
  }) async {
    final code = normalizeInviteCode(inviteCode);
    if (!isValidInviteCode(code)) {
      throw const AppFailure('Invite codes have 6 letters and numbers.');
    }
    try {
      final result = await _groups
          .where('inviteCode', isEqualTo: code)
          .limit(1)
          .get()
          .timeout(_writeTimeout);
      if (result.docs.isEmpty) {
        throw const AppFailure(
          'No group matches that code. Check it and try again.',
        );
      }
      final doc = result.docs.first;
      final group = _groupFromDoc(doc);
      if (group.hasMember(uid)) {
        throw AppFailure('You are already in ${group.name}.');
      }
      await doc.reference
          .update({
            'memberIds': FieldValue.arrayUnion([uid]),
          })
          .timeout(_writeTimeout);
      return group.withMember(uid);
    } on TimeoutException {
      throw const AppFailure(_slowMessage);
    } on FirebaseException catch (error) {
      throw AppFailure(_groupMessage(error.code));
    }
  }

  @override
  Future<Map<String, UserProfile>> fetchMemberProfiles(
    List<String> memberIds,
  ) async {
    try {
      // One `get` per member: the rules allow reading a single profile by id
      // but never listing the users collection.
      final profiles = await Future.wait(
        memberIds.map((uid) async {
          final snapshot = await _firestore.collection('users').doc(uid).get();
          final data = snapshot.data();
          if (data == null) return null;
          try {
            return UserProfile.fromMap(data);
          } on FormatException {
            return null;
          }
        }),
      );
      final result = <String, UserProfile>{};
      for (final profile in profiles) {
        if (profile != null) result[profile.uid] = profile;
      }
      return result;
    } on FirebaseException catch (error) {
      throw AppFailure(_groupMessage(error.code));
    }
  }

  static const _slowMessage =
      'This is taking too long. Check your connection and try again.';

  String _groupMessage(String code) => switch (code) {
    'permission-denied' =>
      'Hatian was not allowed to do that. Check the Firestore security rules.',
    'unavailable' => 'Firestore is temporarily unavailable. Check your connection and try again.',
    _ => 'Something went wrong with your groups ($code). Please try again.',
  };
}
