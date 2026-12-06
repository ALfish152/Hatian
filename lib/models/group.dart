import 'dart:math';

/// Length of every invite code (shared contract: 6 uppercase alphanumerics).
const int inviteCodeLength = 6;

// Skips look-alike characters (O/0, I/1) so codes are easy to read aloud.
const String _inviteAlphabet = 'ABCDEFGHJKLMNPQRSTUVWXYZ23456789';

/// Creates a random 6-character invite code such as `K7M2QX`.
String generateInviteCode([Random? random]) {
  final rng = random ?? Random.secure();
  return List.generate(
    inviteCodeLength,
    (_) => _inviteAlphabet[rng.nextInt(_inviteAlphabet.length)],
  ).join();
}

/// Trims, removes spaces, and uppercases what the person typed.
String normalizeInviteCode(String raw) =>
    raw.replaceAll(RegExp(r'\s'), '').toUpperCase();

bool isValidInviteCode(String code) => RegExp(r'^[A-Z0-9]{6}$').hasMatch(code);

/// A document in the `groups` collection.
class Group {
  const Group({
    required this.id,
    required this.name,
    required this.inviteCode,
    required this.memberIds,
    required this.createdBy,
    this.createdAt,
  });

  final String id;
  final String name;
  final String inviteCode;
  final List<String> memberIds;
  final String createdBy;

  /// Null while a freshly created group is waiting for the server timestamp.
  final DateTime? createdAt;

  factory Group.fromMap(
    String id,
    Map<String, dynamic> data, {
    DateTime? createdAt,
  }) {
    final name = data['name'];
    final inviteCode = data['inviteCode'];
    final memberIds = data['memberIds'];
    final createdBy = data['createdBy'];
    if (name is! String ||
        inviteCode is! String ||
        createdBy is! String ||
        memberIds is! List ||
        memberIds.any((member) => member is! String)) {
      throw const FormatException(
        'The saved group has invalid or missing fields.',
      );
    }
    return Group(
      id: id,
      name: name,
      inviteCode: inviteCode,
      memberIds: List<String>.unmodifiable(memberIds.cast<String>()),
      createdBy: createdBy,
      createdAt: createdAt,
    );
  }

  bool hasMember(String uid) => memberIds.contains(uid);

  Group withMember(String uid) => Group(
    id: id,
    name: name,
    inviteCode: inviteCode,
    memberIds: List<String>.unmodifiable([...memberIds, uid]),
    createdBy: createdBy,
    createdAt: createdAt,
  );
}
