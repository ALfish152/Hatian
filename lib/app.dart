import 'package:flutter/material.dart';

import 'models/app_user.dart';
import 'screens/auth_screen.dart';
import 'screens/main_shell.dart';
import 'services/auth_service.dart';
import 'services/firestore_service.dart';
import 'theme/app_theme.dart';
import 'widgets/hatian_mark.dart';

class HatianApp extends StatelessWidget {
  const HatianApp({
    super.key,
    this.authService,
    this.firestoreService,
    this.groupService,
  });

  final AuthService? authService;
  final ProfileService? firestoreService;
  final GroupService? groupService;

  @override
  Widget build(BuildContext context) {
    final auth = authService ?? FirebaseAuthService();
    final profiles = firestoreService ?? FirestoreService();
    return ValueListenableBuilder<ThemeMode>(
      valueListenable: themeModeNotifier,
      builder: (context, mode, _) => MaterialApp(
        title: 'Hatian',
        debugShowCheckedModeBanner: false,
        theme: AppTheme.light,
        darkTheme: AppTheme.dark,
        themeMode: mode,
        home: StreamBuilder<AppUser?>(
          stream: auth.authStateChanges,
          builder: (context, snapshot) {
            if (snapshot.hasError) {
              return _AuthStreamError(error: snapshot.error.toString());
            }
            if (snapshot.connectionState == ConnectionState.waiting) {
              return const _LaunchScreen();
            }
            final user = snapshot.data;
            if (user == null) return AuthScreen(authService: auth);
            return MainShell(
              user: user,
              authService: auth,
              profileService: profiles,
              groupService: groupService ?? _defaultGroupService(profiles),
            );
          },
        ),
      ),
    );
  }
}

GroupService _defaultGroupService(ProfileService profiles) {
  if (profiles is GroupService) return profiles as GroupService;
  return FirestoreService();
}

class _LaunchScreen extends StatelessWidget {
  const _LaunchScreen();

  @override
  Widget build(BuildContext context) {
    return const Scaffold(
      body: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            HatianMark(size: 56),
            SizedBox(height: 20),
            SizedBox.square(
              dimension: 22,
              child: CircularProgressIndicator(strokeWidth: 2),
            ),
          ],
        ),
      ),
    );
  }
}

class _AuthStreamError extends StatelessWidget {
  const _AuthStreamError({required this.error});

  final String error;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Text('Could not check your sign-in status.\n$error'),
        ),
      ),
    );
  }
}