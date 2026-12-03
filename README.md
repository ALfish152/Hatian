# Hatian

Hatian is a Flutter app for friends, roommates, classmates, and families to record shared expenses, see who owes whom, and keep track of repayments. It is designed for PHP and local payment methods without connecting to a bank.

## Current sprint status

**Member 1 — Auth & UI Lead:** email/password registration and sign-in, password reset, a live user profile, and editable payment notes/handles are implemented. The profile uses the shared Firestore contract at `users/{uid}`.

The other team-owned files are present as implementation placeholders only; their features have not been built in this Member 1 scope.

## Stack

- Flutter and Dart; Android is the sprint target.
- Firebase Authentication (email/password) and Cloud Firestore.
- Material 3. Dependencies are limited to `firebase_core`, `firebase_auth`, `cloud_firestore`, and `intl` (plus Flutter's SDK and lint/test tooling).

## Firebase setup

The configured Firebase project is `hatian-385a5` on the Spark plan. Its Android app package is `com.hatian.hatian`, Email/Password sign-in is enabled, and Cloud Firestore is provisioned in `asia-southeast1` (Singapore) with the rules in `firestore.rules` published.

1. In [Firebase Console](https://console.firebase.google.com/), open project `hatian-385a5` or create a separate project on the free Spark plan. Add an **Android app** with package name `com.hatian.hatian`, then download its `google-services.json`.
2. From the project overview, open **Authentication → Sign-in method** and enable **Email/Password**.
3. Open **Firestore Database → Rules** and publish the contents of `firestore.rules`. These rules restrict profile access to the profile owner; coordinate a reviewed group-member access policy before other screens expose profile information.
4. From the project overview, open **Project settings → General → Your apps → Android app** and download `google-services.json`. Copy it to the project folder or keep its downloaded location, then run:

   ```powershell
   .\tool\configure_firebase.ps1 -GoogleServicesPath "C:\path\to\google-services.json"
   ```

   The importer checks that the JSON belongs to `com.hatian.hatian`, writes `firebase.env.json`, and does not print the API key. It refuses to overwrite an existing config unless you explicitly add `-Force`. Keep `google-services.json` and `firebase.env.json` local.
5. Build an installable release APK:

   ```powershell
   flutter pub get
   flutter build apk --release --dart-define-from-file=firebase.env.json
   ```

   The APK is `build\app\outputs\flutter-apk\app-release.apk`. The current Android release build uses the debug signing key for sprint testing; replace that signing configuration with your own private release keystore before publishing to an app store. For local development, use `flutter run --dart-define-from-file=firebase.env.json`.

Firebase client configuration is included in the app at build time; it is not a service-account credential. Never put service-account keys or private credentials in the app. The importer creates Android configuration; for a web preview, register a separate Web app and supply that Web app's ID and auth domain.

## Verify

```powershell
flutter analyze
flutter test
```

## Member 1 behavior and data contract

- Passwords must be at least 8 characters at registration and are confirmed before submission. Sign-in errors are shown in the UI; Firebase rate limiting remains enabled.
- Password reset sends a Firebase email link.
- A new account creates `users/{uid}` with exactly `uid`, `name`, `email`, and `paymentNote`. Profile changes update only `paymentNote`.
- Firebase rules reject reads of other users' profiles, profile listing, unauthenticated access, and client-side deletion.
- A Firebase configuration error is shown on screen with setup guidance; the app does not silently substitute local/demo authentication.

## Team file map

- Member 1: `lib/screens/auth_screen.dart`, `lib/screens/profile_screen.dart`, theme, app bootstrap, and user profile/auth services.
- Member 2 placeholder: `lib/screens/home_groups_screen.dart`, `lib/widgets/group_dialogs.dart`.
- Member 3 placeholder: `lib/screens/group_detail_screen.dart`, `lib/screens/add_expense_screen.dart`, `lib/utils/balance_calculator.dart`.
- Member 4 placeholder: `lib/screens/settle_up_dialog.dart`, `lib/widgets/settlement_list.dart`.

The shared contract and future sprint rules are in the Hatian Sprint MVP & Team Alignment Plan. Do not store money values as `double`; persist currency in integer centavos.
