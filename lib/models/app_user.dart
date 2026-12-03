class AppUser {
  const AppUser({required this.uid, required this.email, required this.name});

  final String uid;
  final String email;
  final String name;
}

class UserProfile {
  const UserProfile({
    required this.uid,
    required this.name,
    required this.email,
    required this.paymentNote,
  });

  final String uid;
  final String name;
  final String email;
  final String paymentNote;

  factory UserProfile.fromMap(Map<String, dynamic> data) {
    final uid = data['uid'];
    final name = data['name'];
    final email = data['email'];
    final paymentNote = data['paymentNote'];
    if (uid is! String ||
        name is! String ||
        email is! String ||
        paymentNote is! String) {
      throw const FormatException(
        'The saved profile has invalid or missing fields.',
      );
    }
    return UserProfile(
      uid: uid,
      name: name,
      email: email,
      paymentNote: paymentNote,
    );
  }

  UserProfile copyWith({String? paymentNote}) => UserProfile(
    uid: uid,
    name: name,
    email: email,
    paymentNote: paymentNote ?? this.paymentNote,
  );

  Map<String, String> toMap() => {
    'uid': uid,
    'name': name,
    'email': email,
    'paymentNote': paymentNote,
  };
}
