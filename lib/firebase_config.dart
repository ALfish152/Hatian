import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';

class FirebaseConfig {
  static const _apiKey = String.fromEnvironment('HATIAN_FIREBASE_API_KEY');
  static const _appId = String.fromEnvironment('HATIAN_FIREBASE_APP_ID');
  static const _messagingSenderId = String.fromEnvironment(
    'HATIAN_FIREBASE_MESSAGING_SENDER_ID',
  );
  static const _projectId = String.fromEnvironment(
    'HATIAN_FIREBASE_PROJECT_ID',
  );
  static const _authDomain = String.fromEnvironment(
    'HATIAN_FIREBASE_AUTH_DOMAIN',
  );
  static const _storageBucket = String.fromEnvironment(
    'HATIAN_FIREBASE_STORAGE_BUCKET',
  );

  static FirebaseOptions get currentPlatform {
    final requiredValues = <String, String>{
      'API key': _apiKey,
      'App ID': _appId,
      'Messaging sender ID': _messagingSenderId,
      'Project ID': _projectId,
      if (kIsWeb) 'Auth domain': _authDomain,
    };
    final missing = requiredValues.entries
        .where((entry) => entry.value.trim().isEmpty)
        .map((entry) => entry.key)
        .toList();
    if (missing.isNotEmpty) {
      throw StateError(
        'Firebase is not configured. Missing ${missing.join(', ')} in firebase.env.json.',
      );
    }

    return FirebaseOptions(
      apiKey: _apiKey,
      appId: _appId,
      messagingSenderId: _messagingSenderId,
      projectId: _projectId,
      authDomain: kIsWeb ? _authDomain : null,
      storageBucket: _storageBucket.isEmpty ? null : _storageBucket,
    );
  }
}
