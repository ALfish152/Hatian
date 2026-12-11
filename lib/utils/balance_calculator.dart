import '../models/expense.dart';

class RepaymentSuggestion {
  const RepaymentSuggestion({
    required this.fromUid,
    required this.toUid,
    required this.amountCentavos,
  });

  final String fromUid;
  final String toUid;
  final int amountCentavos;
}

class SettledPayment {
  const SettledPayment({
    required this.fromUid,
    required this.toUid,
    required this.amountCentavos,
  });

  final String fromUid;
  final String toUid;
  final int amountCentavos;
}

class BalanceCalculator {
  /// Converts peso text (e.g. "150.75") to integer centavos (15075).
  static int pesosToCentavos(String input) {
    final cleaned = input.trim().replaceAll(',', '');
    final parsed = double.tryParse(cleaned);
    if (parsed == null || parsed <= 0) return 0;
    return (parsed * 100).round();
  }

  /// Formats integer centavos (15075) to "₱150.75".
  static String formatCentavos(int centavos) {
    final sign = centavos < 0 ? '-' : '';
    final absVal = centavos.abs();
    final pesos = (absVal ~/ 100).toString();
    final cents = (absVal % 100).toString().padLeft(2, '0');
    final grouped = pesos.replaceAllMapped(
      RegExp(r'\B(?=(\d{3})+(?!\d))'),
          (match) => ',',
    );
    return '$sign₱$grouped.$cents';
  }

  /// Divides [totalCentavos] equally among [participantUids].
  /// Assigns remainder centavos to [payerUid] first (if included), then in list order.
  static Map<String, int> splitEqually({
    required int totalCentavos,
    required List<String> participantUids,
    required String payerUid,
  }) {
    if (participantUids.isEmpty) return {};

    final ordered = [...participantUids];
    if (ordered.contains(payerUid)) {
      ordered.remove(payerUid);
      ordered.insert(0, payerUid);
    }

    final count = ordered.length;
    final base = totalCentavos ~/ count;
    final remainder = totalCentavos % count;

    final result = <String, int>{};
    for (var i = 0; i < count; i++) {
      result[ordered[i]] = base + (i < remainder ? 1 : 0);
    }
    return result;
  }

  /// Computes net balance in centavos per member:
  /// positive = is owed money, negative = owes money.
  static Map<String, int> computeNetBalances({
    required List<String> memberUids,
    required List<Expense> expenses,
    List<SettledPayment> settledPayments = const [],
  }) {
    final net = <String, int>{for (final uid in memberUids) uid: 0};

    for (final exp in expenses) {
      net[exp.paidByUid] = (net[exp.paidByUid] ?? 0) + exp.totalCentavos;
      exp.splits.forEach((uid, owed) {
        net[uid] = (net[uid] ?? 0) - owed;
      });
    }

    for (final payment in settledPayments) {
      net[payment.fromUid] = (net[payment.fromUid] ?? 0) + payment.amountCentavos;
      net[payment.toUid] = (net[payment.toUid] ?? 0) - payment.amountCentavos;
    }

    return net;
  }

  /// Greedily matches largest debtors with largest creditors.
  static List<RepaymentSuggestion> simplifyDebts(Map<String, int> netBalances) {
    final debtors = <MapEntry<String, int>>[];
    final creditors = <MapEntry<String, int>>[];

    netBalances.forEach((uid, balance) {
      if (balance < 0) debtors.add(MapEntry(uid, -balance));
      if (balance > 0) creditors.add(MapEntry(uid, balance));
    });

    debtors.sort((a, b) => b.value.compareTo(a.value));
    creditors.sort((a, b) => b.value.compareTo(a.value));

    final suggestions = <RepaymentSuggestion>[];
    var i = 0;
    var j = 0;

    while (i < debtors.length && j < creditors.length) {
      final debtor = debtors[i];
      final creditor = creditors[j];
      final transfer =
      debtor.value < creditor.value ? debtor.value : creditor.value;

      if (transfer > 0) {
        suggestions.add(
          RepaymentSuggestion(
            fromUid: debtor.key,
            toUid: creditor.key,
            amountCentavos: transfer,
          ),
        );
      }

      debtors[i] = MapEntry(debtor.key, debtor.value - transfer);
      creditors[j] = MapEntry(creditor.key, creditor.value - transfer);

      if (debtors[i].value == 0) i++;
      if (creditors[j].value == 0) j++;
    }

    return suggestions;
  }
}