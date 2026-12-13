# Hatian

**Simple shared-expense tracking for friends, housemates, classmates, and families.**

[![Flutter](https://img.shields.io/badge/Flutter-3.x-02569B?logo=flutter&logoColor=white)](https://flutter.dev/)
[![Dart](https://img.shields.io/badge/Dart-3.13+-0175C2?logo=dart&logoColor=white)](https://dart.dev/)
[![Firebase](https://img.shields.io/badge/Firebase-Auth%20%2B%20Firestore-FFCA28?logo=firebase&logoColor=black)](https://firebase.google.com/)
[![Platform](https://img.shields.io/badge/Platform-Android%20%7C%20Web-2B6CB0)](https://github.com/ALfish152/Hatian)

Hatian lets people create private spending groups, add shared expenses, split costs equally or with custom amounts, and record repayments. It keeps monetary values in **integer centavos** and displays them in Philippine pesos (`₱`), avoiding floating-point rounding errors.

## Table of contents

- [What you can do](#what-you-can-do)
- [How it works](#how-it-works)
- [Screenshots](#screenshots)
- [Tech stack](#tech-stack)
- [Getting started](#getting-started)
- [Firebase setup](#firebase-setup)
- [Running the app](#running-the-app)
- [Testing and quality checks](#testing-and-quality-checks)
- [Project structure](#project-structure)
- [Firestore data model](#firestore-data-model)
- [Security and money handling](#security-and-money-handling)
- [Building an APK](#building-an-apk)
- [Troubleshooting](#troubleshooting)
- [Contributors](#contributors)
- [Contributing](#contributing)

## What you can do

### Accounts and profiles

- Register and sign in with email and password.
- Reset a forgotten password through Firebase.
- Use a live profile backed by `users/{uid}`.
- Store a short payment note, such as a GCash or Maya handle.
- Choose light or dark theme.

### Groups

- Create a group for roommates, a barkada, a family, or a class.
- Generate an easy-to-read six-character invite code.
- Join another person's group with an invite code.
- View every group you belong to.
- Copy an invite code directly from a group.
- See group members and their stored payment notes.

### Expenses and balances

- Add a named expense and choose who paid.
- Split an expense equally across selected members.
- Use custom split amounts when shares are not equal.
- Store totals and shares in centavos, with Philippine peso formatting.
- Open separate Expenses, Balances, and Members tabs.
- Simplify debts into repayment suggestions.
- Record a repayment method and optional reference note.
- Mark a payment as pending and allow the recipient to confirm it.
- Count only confirmed settlements toward balances.
- Browse expenses and repayments in an activity feed.

## How it works

1. **Create an account.** Firebase Authentication creates the account, and Hatian creates a matching Firestore profile.
2. **Create or join a group.** A creator receives a unique six-character invite code. Members join by entering that code.
3. **Add an expense.** Hatian records the payer, total, participants, and individual shares.
4. **Review balances.** The app calculates each member's net position:
   - positive: the member is owed money
   - negative: the member owes money
5. **Settle a debt.** The payer marks a repayment as pending. The recipient confirms it after receiving the payment.
6. **Watch balances update.** Only confirmed settlements change the displayed net balances.

Payment methods can include Cash, GCash, Maya, Bank Transfer, and any other method included in the app's settlement model.

## Screenshots

The project does not currently contain a dedicated screenshot asset or demo GIF. To preview the UI:

```powershell
flutter run --dart-define-from-file=firebase.env.json
```

## Tech stack

| Area | Technology |
| --- | --- |
| UI framework | [Flutter](https://flutter.dev/) |
| Language | [Dart](https://dart.dev/) |
| Authentication | [Firebase Authentication](https://firebase.google.com/docs/auth) |
| Database | [Cloud Firestore](https://firebase.google.com/docs/firestore) |
| Design | Material 3, light and dark themes |
| Target | Android first, with web support |
| Major packages | `firebase_core`, `firebase_auth`, `cloud_firestore`, `intl` |

The app deliberately avoids a backend service of its own: authentication and live Firestore streams are handled by Firebase.

## Getting started

### Prerequisites

- [Flutter SDK](https://docs.flutter.dev/get-started/install) with a working `flutter` command
- Dart SDK included with Flutter
- Android Studio or Android command-line tools for Android builds
- A Firebase project
- An Android device/emulator or Chrome for web development

### 1. Clone the repository

```powershell
git clone https://github.com/ALfish152/Hatian.git
cd Hatian
```

### 2. Install dependencies

```powershell
flutter pub get
```

### 3. Configure Firebase

Follow [Firebase setup](#firebase-setup), then run the app.

## Firebase setup

> Hatian needs a Firebase project. It will not silently fall back to fake authentication or local demo data when Firebase configuration is missing.

### Android configuration

1. Open the [Firebase Console](https://console.firebase.google.com/) and create or select a project.
2. Add an Android app with the package name:

   ```text
   com.hatian.hatian
   ```

3. Download `google-services.json`.
4. In **Authentication -> Sign-in method**, enable **Email/Password**.
5. Create a [Cloud Firestore](https://console.firebase.google.com/project/_/firestore) database in your preferred region.
6. Publish the rules from [`firestore.rules`](./firestore.rules).
7. Import the Android app configuration:

   ```powershell
   .\tool\configure_firebase.ps1 -GoogleServicesPath "C:\path\to\google-services.json"
   ```

   The importer:

   - verifies the Android package is `com.hatian.hatian`
   - creates `firebase.env.json` in the project root
   - refuses to overwrite existing configuration unless `-Force` is supplied
   - never prints the API key to the terminal

To replace an existing local configuration:

```powershell
.\tool\configure_firebase.ps1 -GoogleServicesPath "C:\path\to\google-services.json" -Force
```

The generated file has this shape:

```json
{
  "HATIAN_FIREBASE_API_KEY": "...",
  "HATIAN_FIREBASE_APP_ID": "...",
  "HATIAN_FIREBASE_MESSAGING_SENDER_ID": "...",
  "HATIAN_FIREBASE_PROJECT_ID": "...",
  "HATIAN_FIREBASE_AUTH_DOMAIN": "...",
  "HATIAN_FIREBASE_STORAGE_BUCKET": "..."
}
```

Keep `firebase.env.json` and `google-services.json` local. Both contain project configuration and are intended to be environment-specific. A Firebase web/API key identifies the Firebase project; it is not a service-account credential, but private service-account keys must never be placed in this app.

### Web configuration

For web, register a separate Firebase **Web app** and provide its configuration values in `firebase.env.json`. Firebase Auth domain configuration must also allow your local or deployed web hostname.

## Running the app

### Android

```powershell
flutter pub get
flutter run --dart-define-from-file=firebase.env.json
```

### Web

```powershell
flutter run -d chrome --dart-define-from-file=firebase.env.json
```

If Chrome cannot start or is not detected, first run:

```powershell
flutter devices
```

If the app reports missing Firebase configuration, confirm that `firebase.env.json` exists and that all required values are populated.

## Testing and quality checks

Run static analysis:

```powershell
flutter analyze
```

Run all tests:

```powershell
flutter test
```

Useful focused test commands:

```powershell
flutter test test/balance_calculator_test.dart
flutter test test/group_test.dart
flutter test test/widget_test.dart
```

The balance tests cover equal splitting, centavo remainders, net balances, and greedy debt simplification.

## Project structure

```text
lib/
|-- app.dart                 # App shell, theme state, and auth routing
|-- firebase_config.dart     # Dart-define Firebase configuration
|-- main.dart                # Firebase initialization and app startup
|-- models/                  # AppUser, Group, Expense, and Settlement models
|-- screens/                 # Authentication, home, groups, activity, and profile UI
|-- services/                # Auth, Firestore, expense, and settlement services
|-- utils/                   # Balance calculations and navigation helpers
|-- widgets/                 # Reusable cards, dialogs, badges, and branding
tool/
|-- configure_firebase.ps1   # Imports Android Firebase configuration
test/
|-- balance_calculator_test.dart
|-- group_test.dart
|-- widget_test.dart
android/                     # Android runner configuration
web/                         # Flutter web runner
firestore.rules              # Firestore authorization and data validation
```

## Firestore data model

### `users/{uid}`

```text
uid         string
name        string (2-80 characters)
email       string
paymentNote string (up to 120 characters)
```

Profiles may be read by signed-in users so members can display names and payment notes. Profile listing and deletion are blocked.

### `groups/{groupId}`

```text
id          string
name        string (2-40 characters)
inviteCode  string (6 letters/numbers)
memberIds   array<string>
createdBy   uid
createdAt   server timestamp
```

Invite codes exclude visually confusing characters such as `O/0` and `I/1`.

### `expenses/{expenseId}`

```text
id            string
groupId       string
title         string
totalCentavos integer
paidByUid     uid
splits        map<uid, centavos>
createdAt     server timestamp
```

### `settlements/{settlementId}`

```text
id             string
groupId        string
fromUid        uid
toUid          uid
amountCentavos integer
status         pending | settled
method         string
note           string
createdAt      server timestamp
```

Settlement confirmation is intended for the member receiving the payment. Pending records do not alter balances until confirmed.

## Security and money handling

- Email/password authentication is required for protected data.
- Firestore rules enforce profile ownership and group membership.
- Profile collection listing and profile deletion are disabled.
- Expense creation is restricted to group members.
- Settlements must be positive integer-centavo amounts.
- Only the intended recipient can confirm a pending settlement.
- No bank connection or real-money transfer is performed.
- Hatian can track and organize repayments, but it does not verify that a real transfer occurred.
- Currency uses integer centavos, not `double`, for totals, shares, and balance calculations.

The [Firestore rules](./firestore.rules) should be reviewed and tested whenever the data model changes.

## Building an APK

Debug or internal testing build:

```powershell
flutter build apk --debug --dart-define-from-file=firebase.env.json
```

Release build:

```powershell
flutter build apk --release --dart-define-from-file=firebase.env.json
```

The release APK will be written to:

```text
build\app\outputs\flutter-apk\app-release.apk
```

The current Android setup uses a debug signing configuration for development. Replace it with a private release keystore before publishing on Google Play.

## Troubleshooting

### Firebase setup error on launch

Confirm that `firebase.env.json` exists and contains values from a registered Firebase app. Re-run `configure_firebase.ps1` with the correct `google-services.json`.

### Android package mismatch

The Android app package must be `com.hatian.hatian`. Registering a new app under a different package will cause the importer to reject the file.

### Email/password sign-in unavailable

Open Firebase Console, then enable **Authentication -> Sign-in method -> Email/Password**.

### Firestore permission-denied errors

Verify that:

- the user is signed in;
- `firestore.rules` is published;
- the current user is in `memberIds`;
- profile and settlement fields match the documented data shape.

### Missing or slow balance updates

Check the network connection and confirm that settlements have status `settled`. Pending repayments are intentionally not included in the balance calculation.

### Dependency or SDK problems

```powershell
flutter doctor -v
flutter clean
flutter pub get
```

## Contributors

Hatian is developed and maintained by:

- [ALfish152](https://github.com/ALfish152)
- [Kenfrannn](https://github.com/Kenfrannn)
- [shany20](https://github.com/shany20)
- [LazyAustin525](https://github.com/LazyAustin525)

Contribution data is also available through the [GitHub contributors page](https://github.com/ALfish152/Hatian/graphs/contributors).

## Contributing

Contributions are welcome. Before submitting a change:

1. Create a feature branch from `main`.
2. Keep UI, models, services, and data rules consistent.
3. Store money as integer centavos.
4. Add or update focused tests for changed behavior.
5. Run `flutter analyze` and `flutter test`.
6. Open a pull request with a clear summary and testing steps.

For larger features, first open an issue describing the proposed behavior and Firestore data impact.
