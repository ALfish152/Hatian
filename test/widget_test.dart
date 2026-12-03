import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hatian/app.dart';
import 'package:hatian/models/app_user.dart';
import 'package:hatian/screens/auth_screen.dart';
import 'package:hatian/screens/profile_screen.dart';
import 'package:hatian/services/app_failure.dart';
import 'package:hatian/services/auth_service.dart';
import 'package:hatian/services/firestore_service.dart';

void main() {
  testWidgets('signed-out app opens the branded sign-in screen', (
    tester,
  ) async {
    await tester.pumpWidget(
      HatianApp(
        authService: FakeAuthService(),
        firestoreService: FakeProfileService(null),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('hatian'), findsOneWidget);
    expect(find.text('Sign in'), findsNWidgets(2));
    expect(find.text('Forgot password?'), findsOneWidget);
  });

  test('profile serialization matches the shared user document contract', () {
    const profile = UserProfile(
      uid: 'user-123',
      name: 'Alex Rivera',
      email: 'alex@example.com',
      paymentNote: 'GCash 09171234567',
    );

    expect(profile.toMap(), {
      'uid': 'user-123',
      'name': 'Alex Rivera',
      'email': 'alex@example.com',
      'paymentNote': 'GCash 09171234567',
    });
  });

  group('AuthScreen', () {
    testWidgets('blocks registration with mismatched passwords', (
      tester,
    ) async {
      final auth = FakeAuthService();
      await tester.pumpWidget(MaterialApp(home: AuthScreen(authService: auth)));

      await tester.tap(find.text('Create account').first);
      await tester.pumpAndSettle();
      await tester.enterText(find.byKey(const Key('auth.name')), 'Alex Rivera');
      await tester.enterText(
        find.byKey(const Key('auth.email')),
        'alex@example.com',
      );
      await tester.enterText(
        find.byKey(const Key('auth.password')),
        'password123',
      );
      await tester.enterText(
        find.byKey(const Key('auth.confirmPassword')),
        'password456',
      );
      await tester.ensureVisible(find.byKey(const Key('auth.submit')));
      await tester.tap(find.byKey(const Key('auth.submit')));
      await tester.pumpAndSettle();

      expect(find.text('Passwords do not match.'), findsOneWidget);
      expect(auth.registerCalls, 0);
    });

    testWidgets('submits a valid registration to the auth service', (
      tester,
    ) async {
      final auth = FakeAuthService();
      await tester.pumpWidget(MaterialApp(home: AuthScreen(authService: auth)));

      await tester.tap(find.text('Create account').first);
      await tester.pumpAndSettle();
      await tester.enterText(find.byKey(const Key('auth.name')), 'Alex Rivera');
      await tester.enterText(
        find.byKey(const Key('auth.email')),
        'alex@example.com',
      );
      await tester.enterText(
        find.byKey(const Key('auth.password')),
        'password123',
      );
      await tester.enterText(
        find.byKey(const Key('auth.confirmPassword')),
        'password123',
      );
      await tester.ensureVisible(find.byKey(const Key('auth.submit')));
      await tester.tap(find.byKey(const Key('auth.submit')));
      await tester.pumpAndSettle();

      expect(auth.registerCalls, 1);
      expect(auth.registeredEmail, 'alex@example.com');
      expect(auth.registeredName, 'Alex Rivera');
    });

    testWidgets('shows sign-in failures and can request a password reset', (
      tester,
    ) async {
      final auth = FakeAuthService()
        ..signInFailure = const AppFailure('Email or password is incorrect.');
      await tester.pumpWidget(MaterialApp(home: AuthScreen(authService: auth)));

      await tester.enterText(
        find.byKey(const Key('auth.email')),
        'alex@example.com',
      );
      await tester.enterText(
        find.byKey(const Key('auth.password')),
        'password123',
      );
      await tester.ensureVisible(find.byKey(const Key('auth.submit')));
      await tester.tap(find.byKey(const Key('auth.submit')));
      await tester.pumpAndSettle();

      expect(find.text('Email or password is incorrect.'), findsOneWidget);
      expect(auth.signInCalls, 1);
      await tester.ensureVisible(find.text('Forgot password?'));
      await tester.tap(find.text('Forgot password?'));
      await tester.pumpAndSettle();

      expect(auth.resetEmails, ['alex@example.com']);
      expect(
        find.text('Password reset link sent. Check your inbox.'),
        findsOneWidget,
      );
    });
  });

  testWidgets('profile saves an edited payment note', (tester) async {
    final user = const AppUser(
      uid: 'user-123',
      email: 'alex@example.com',
      name: 'Alex Rivera',
    );
    final auth = FakeAuthService();
    final profiles = FakeProfileService(
      const UserProfile(
        uid: 'user-123',
        name: 'Alex Rivera',
        email: 'alex@example.com',
        paymentNote: '',
      ),
    );
    await tester.pumpWidget(
      MaterialApp(
        home: ProfileScreen(
          user: user,
          authService: auth,
          firestoreService: profiles,
        ),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const Key('profile.editPaymentNote')));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.byKey(const Key('profile.paymentNoteInput')),
      'GCash · 0917 123 4567',
    );
    await tester.tap(find.byKey(const Key('profile.savePaymentNote')));
    await tester.pumpAndSettle();

    expect(profiles.savedPaymentNote, 'GCash · 0917 123 4567');
    expect(find.text('Payment details updated.'), findsOneWidget);
  });
}

class FakeAuthService implements AuthService {
  int registerCalls = 0;
  int signInCalls = 0;
  String? registeredName;
  String? registeredEmail;
  AppFailure? signInFailure;
  final List<String> resetEmails = [];

  @override
  Stream<AppUser?> get authStateChanges => Stream.value(null);

  @override
  Future<void> register({
    required String name,
    required String email,
    required String password,
  }) async {
    registerCalls++;
    registeredName = name;
    registeredEmail = email;
  }

  @override
  Future<void> sendPasswordReset(String email) async {
    resetEmails.add(email);
  }

  @override
  Future<void> signIn({required String email, required String password}) async {
    signInCalls++;
    final failure = signInFailure;
    if (failure != null) throw failure;
  }

  @override
  Future<void> signOut() async {}
}

class FakeProfileService implements ProfileService {
  FakeProfileService(this.profile);

  final UserProfile? profile;
  String? savedPaymentNote;

  @override
  Future<void> createProfile(UserProfile profile) async {}

  @override
  Future<void> updatePaymentNote({
    required UserProfile profile,
    required String paymentNote,
  }) async {
    savedPaymentNote = paymentNote;
  }

  @override
  Stream<UserProfile?> watchProfile(String uid) => Stream.value(profile);
}
