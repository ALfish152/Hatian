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

## Contributors

Hatian is developed and maintained by:

- [ALfish152](https://github.com/ALfish152)
- [Kenfrannn](https://github.com/Kenfrannn)
- [shany20](https://github.com/shany20)
- [LazyAustin525](https://github.com/LazyAustin525)
