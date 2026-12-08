import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';

import '../models/settlement.dart';
import '../models/expense.dart';
import '../utils/balance_calculator.dart';
import 'app_failure.dart';

class ExpenseService {
  ExpenseService({FirebaseFirestore? firestore})
      : _firestore = firestore ?? FirebaseFirestore.instance;

  final FirebaseFirestore _firestore;

  static const _writeTimeout = Duration(seconds: 15);

  CollectionReference get _expenses => _firestore.collection('expenses');

  CollectionReference get _settlements => _firestore.collection('settlements');

  Expense _expenseFromDoc(DocumentSnapshot doc) {
    final raw = doc.data();
    if (raw is! Map) {
      throw const FormatException('The saved expense is empty.');
    }
    final data = Map<String, dynamic>.from(raw);
    final created = data['createdAt'];
    return Expense.fromMap(
      doc.id,
      data,
      createdAt: created is Timestamp ? created.toDate() : null,
    );
  }

  /// Streams all expenses for [groupId], sorted newest first on device
  /// (no composite Firestore index needed).
  Stream<List<Expense>> watchGroupExpenses(String groupId) {
    return _expenses.where('groupId', isEqualTo: groupId).snapshots().map((
        snapshot,) {
      final items = snapshot.docs.map(_expenseFromDoc).toList();
      items.sort((a, b) {
        final left = a.createdAt ?? DateTime.now();
        final right = b.createdAt ?? DateTime.now();
        return right.compareTo(left);
      });
      return items;
    });
  }

  /// Streams confirmed ('settled') repayments for [groupId] so balances stay accurate.
  Stream<List<SettledPayment>> watchSettledPayments(String groupId) {
    return _settlements.where('groupId', isEqualTo: groupId).snapshots().map((
        snapshot,) {
      final settled = <SettledPayment>[];
      for (final doc in snapshot.docs) {
        final raw = doc.data();
        if (raw is! Map) continue;
        final data = Map<String, dynamic>.from(raw);
        if (data['status'] != 'settled') continue;
        final fromUid = data['fromUid'];
        final toUid = data['toUid'];
        final amount = data['amountCentavos'];
        if (fromUid is String && toUid is String && amount is int) {
          settled.add(
            SettledPayment(
              fromUid: fromUid,
              toUid: toUid,
              amountCentavos: amount,
            ),
          );
        }
      }
      return settled;
    });
  }

  /// Saves a new expense to Firestore.
  Future<void> addExpense({
    required String groupId,
    required String title,
    required int totalCentavos,
    required String paidByUid,
    required Map<String, int> splits,
  }) async {
    final cleanTitle = title.trim();
    if (cleanTitle.isEmpty) {
      throw const AppFailure('Please enter an expense title.');
    }
    if (totalCentavos <= 0) {
      throw const AppFailure('Amount must be greater than ₱0.00.');
    }
    if (splits.isEmpty) {
      throw const AppFailure('Select at least one member to split with.');
    }
    var splitSum = 0;
    for (final value in splits.values) {
      splitSum += value;
    }
    if (splitSum != totalCentavos) {
      throw const AppFailure('Split amounts must equal the total expense.');
    }

    try {
      final ref = _expenses.doc();
      await ref
          .set({
        'id': ref.id,
        'groupId': groupId,
        'title': cleanTitle,
        'totalCentavos': totalCentavos,
        'paidByUid': paidByUid,
        'splits': splits,
        'createdAt': FieldValue.serverTimestamp(),
      })
          .timeout(_writeTimeout);
    } on TimeoutException {
      throw const AppFailure(
        'Saving took too long. Check your connection and try again.',
      );
    } on FirebaseException catch (error) {
      throw AppFailure(
        error.code == 'permission-denied'
            ? 'You are not allowed to add expenses here. Check Firestore rules.'
            : 'Could not save expense (${error.code}). Please try again.',
      );
    }
  }
  Stream<List<Settlement>> watchSettlements(String groupId) {
    return _settlements.where('groupId', isEqualTo: groupId).snapshots().map((
        snapshot,
        ) {
      final items = <Settlement>[];
      for (final doc in snapshot.docs) {
        final raw = doc.data();
        if (raw is! Map) continue;
        final data = Map<String, dynamic>.from(raw);
        final created = data['createdAt'];
        try {
          items.add(
            Settlement.fromMap(
              doc.id,
              data,
              createdAt: created is Timestamp ? created.toDate() : null,
            ),
          );
        } on FormatException {
          continue;
        }
      }
      items.sort((a, b) {
        final left = a.createdAt ?? DateTime.now();
        final right = b.createdAt ?? DateTime.now();
        return right.compareTo(left);
      });
      return items;
    });
  }

  Future<void> createSettlement({
    required String groupId,
    required String fromUid,
    required String toUid,
    required int amountCentavos,
    required String method,
    String note = '',
  }) async {
    if (amountCentavos <= 0) {
      throw const AppFailure('Amount must be greater than ₱0.00.');
    }
    if (fromUid == toUid) {
      throw const AppFailure('You cannot pay yourself.');
    }
    if (!Settlement.methods.contains(method)) {
      throw const AppFailure('Please choose a payment method.');
    }
    try {
      final ref = _settlements.doc();
      await ref
          .set({
        'id': ref.id,
        'groupId': groupId,
        'fromUid': fromUid,
        'toUid': toUid,
        'amountCentavos': amountCentavos,
        'status': Settlement.statusPending,
        'method': method,
        'note': note.trim(),
        'createdAt': FieldValue.serverTimestamp(),
      })
          .timeout(_writeTimeout);
    } on TimeoutException {
      throw const AppFailure(
        'Saving took too long. Check your connection and try again.',
      );
    } on FirebaseException catch (error) {
      throw AppFailure(
        error.code == 'permission-denied'
            ? 'You are not allowed to record this payment. Check Firestore rules.'
            : 'Could not record payment (${error.code}). Please try again.',
      );
    }
  }

  Future<void> confirmSettlement(String settlementId) async {
    try {
      await _settlements
          .doc(settlementId)
          .update({'status': Settlement.statusSettled})
          .timeout(_writeTimeout);
    } on TimeoutException {
      throw const AppFailure(
        'Confirming took too long. Check your connection and try again.',
      );
    } on FirebaseException catch (error) {
      throw AppFailure(
        error.code == 'permission-denied'
            ? 'Only the person who was paid can confirm this payment.'
            : 'Could not confirm payment (${error.code}). Please try again.',
      );
    }
  }
}
