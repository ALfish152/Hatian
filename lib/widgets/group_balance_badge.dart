import 'package:flutter/material.dart';

import '../models/expense.dart';
import '../models/group.dart';
import '../models/settlement.dart';
import '../services/expense_service.dart';
import '../theme/app_theme.dart';
import '../utils/balance_calculator.dart';
import 'hatian_card.dart';

/// Small status pills shown on a group card: your balance in that group and
/// how many payments are waiting for you to confirm.
class GroupBalanceBadge extends StatefulWidget {
  const GroupBalanceBadge({
    super.key,
    required this.group,
    required this.currentUserUid,
    this.expenseService,
  });

  final Group group;
  final String currentUserUid;
  final ExpenseService? expenseService;

  @override
  State<GroupBalanceBadge> createState() => _GroupBalanceBadgeState();
}

class _GroupBalanceBadgeState extends State<GroupBalanceBadge> {
  Stream<List<Expense>>? _expenses;
  Stream<List<Settlement>>? _settlements;

  @override
  void initState() {
    super.initState();
    _connect();
  }

  @override
  void didUpdateWidget(covariant GroupBalanceBadge oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.group.id != widget.group.id) _connect();
  }

  void _connect() {
    try {
      final service = widget.expenseService ?? ExpenseService();
      _expenses = service.watchGroupExpenses(widget.group.id);
      _settlements = service.watchSettlements(widget.group.id);
    } catch (_) {
      // Firebase is not available (for example in widget tests).
      _expenses = null;
      _settlements = null;
    }
  }

  @override
  Widget build(BuildContext context) {
    final expensesStream = _expenses;
    final settlementsStream = _settlements;
    if (expensesStream == null || settlementsStream == null) {
      return const SizedBox.shrink();
    }

    return StreamBuilder<List<Expense>>(
      stream: expensesStream,
      builder: (context, expenseSnap) {
        return StreamBuilder<List<Settlement>>(
          stream: settlementsStream,
          builder: (context, settlementSnap) {
            if (!expenseSnap.hasData || !settlementSnap.hasData) {
              return const SizedBox.shrink();
            }
            final expenses = expenseSnap.data!;
            final settlements = settlementSnap.data!;

            final settled = settlements
                .where((s) => s.isSettled)
                .map(
                  (s) => SettledPayment(
                fromUid: s.fromUid,
                toUid: s.toUid,
                amountCentavos: s.amountCentavos,
              ),
            )
                .toList();
            final net = BalanceCalculator.computeNetBalances(
              memberUids: widget.group.memberIds,
              expenses: expenses,
              settledPayments: settled,
            );
            final myNet = net[widget.currentUserUid] ?? 0;
            final toConfirm = settlements
                .where((s) => s.isPending && s.toUid == widget.currentUserUid)
                .length;

            final hc = context.hc;
            final pills = <Widget>[];
            if (myNet > 0) {
              pills.add(
                HatianPill(
                  label:
                  'You are owed ${BalanceCalculator.formatCentavos(myNet)}',
                  color: hc.positive,
                ),
              );
            } else if (myNet < 0) {
              pills.add(
                HatianPill(
                  label: 'You owe ${BalanceCalculator.formatCentavos(-myNet)}',
                  color: hc.negative,
                ),
              );
            } else if (expenses.isNotEmpty) {
              pills.add(HatianPill(label: 'All settled up', color: hc.muted));
            }
            if (toConfirm > 0) {
              pills.add(
                HatianPill(
                  label: '$toConfirm to confirm',
                  color: hatianPendingColor(context),
                ),
              );
            }
            if (pills.isEmpty) return const SizedBox.shrink();

            return Padding(
              padding: const EdgeInsets.only(top: 8),
              child: Wrap(spacing: 6, runSpacing: 6, children: pills),
            );
          },
        );
      },
    );
  }
}