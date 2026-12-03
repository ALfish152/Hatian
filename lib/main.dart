import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'app.dart';
import 'firebase_config.dart';
import 'theme/app_theme.dart';
import 'widgets/hatian_mark.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  try {
    await Firebase.initializeApp(options: FirebaseConfig.currentPlatform);
    runApp(const HatianApp());
  } on StateError catch (error) {
    runApp(FirebaseSetupApp(message: error.message));
  } on FirebaseException catch (error) {
    runApp(
      FirebaseSetupApp(
        message: 'Firebase setup failed: ${error.message ?? error.code}',
      ),
    );
  } on PlatformException catch (error) {
    runApp(
      FirebaseSetupApp(
        message: 'Firebase setup failed: ${error.message ?? error.code}',
      ),
    );
  }
}

class FirebaseSetupApp extends StatelessWidget {
  const FirebaseSetupApp({required this.message, super.key});

  final String message;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Hatian setup',
      theme: AppTheme.light,
      home: Scaffold(
        body: SafeArea(
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 520),
              child: Padding(
                padding: const EdgeInsets.all(28),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const HatianMark(size: 56),
                    const SizedBox(height: 28),
                    Text(
                      'One quick setup step',
                      style: Theme.of(context).textTheme.headlineSmall,
                    ),
                    const SizedBox(height: 12),
                    Text(message, style: Theme.of(context).textTheme.bodyLarge),
                    const SizedBox(height: 16),
                    const Text(
                      'Add your Firebase app configuration to firebase.env.json, then restart Hatian. See README.md for the exact steps.',
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
