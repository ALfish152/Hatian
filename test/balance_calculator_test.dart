import 'package:flutter_test/flutter_test.dart';
import 'package:hatian/models/expense.dart';
import 'package:hatian/utils/balance_calculator.dart';

void main() {
  group('BalanceCalculator', () {
    test('splits equal amounts with deterministic centavo remainder', () {
      final splits = BalanceCalculator.splitEqually(
        totalCentavos: 10000, // ₱100.00
        participantUids: ['ana', 'ben', 'cy'],
        payerUid: 'ben',
      );

      // Remainder 1 centavo goes to payer ('ben') first
      expect(splits['ben'], 3334);
      expect(splits['ana'], 3333);
      expect(splits['cy'], 3333);
      expect(splits.values.reduce((a, b) => a + b), 10000);
    });

    test('computes net balances and simplifies debts accurately', () {
      final expenses = [
        Expense(
          id: 'e1',
          groupId: 'g1',
          title: 'Groceries',
          totalCentavos: 90000,
          paidByUid: 'ana',
          splits: {'ana': 30000, 'ben': 30000, 'cy': 30000},
        ),
        Expense(
          id: 'e2',
          groupId: 'g1',
          title: 'Electric bill',
          totalCentavos: 150000,
          paidByUid: 'ben',
          splits: {'ana': 50000, 'ben': 50000, 'cy': 50000},
        ),
      ];

      final net = BalanceCalculator.computeNetBalances(
        memberUids: ['ana', 'ben', 'cy'],
        expenses: expenses,
      );

      expect(net['ana'], 10000); // +₱100.00
      expect(net['ben'], 70000); // +₱700.00
      expect(net['cy'], -80000); // -₱800.00

      final suggestions = BalanceCalculator.simplifyDebts(net);
      expect(suggestions.length, 2);
      expect(suggestions[0].fromUid, 'cy');
      expect(suggestions[0].toUid, 'ben');
      expect(suggestions[0].amountCentavos, 70000);
      expect(suggestions[1].fromUid, 'cy');
      expect(suggestions[1].toUid, 'ana');
      expect(suggestions[1].amountCentavos, 10000);
    });
  });
}