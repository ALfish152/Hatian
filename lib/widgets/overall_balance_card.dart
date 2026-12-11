import 'dart:async';

import 'package:flutter/material.dart';

import '../models/expense.dart';
import '../models/group.dart';
import '../models/settlement.dart';
import '../services/expense_service.dart';
import '../theme/app_theme.dart';
import '../utils/balance_calculator.dart';

/// Dashboard summary across all of your groups: overall balance, how much you
/// are owed, how much you owe, and shortcuts to the groups that need action.
class OverallBalanceCard extends StatefulWidget {
  const OverallBalanceCard({
    super.key,
    required this.groups,
    required this.currentUserUid,
    required this.onOpenGroup,
    this.expenseService,
  });

  final List<Group> groups;
  final String currentUserUid;
  final void Function(Group group) onOpenGroup;
  final ExpenseService? expenseService;

  @override
  State<OverallBalanceCard> createState() => _OverallBalanceCardState();
}

class _OverallBalanceCardState extends State<OverallBalanceCard> {
  static const _warn = Color(0xFFFFA08F);

  ExpenseService? _service;
  final Map<String, StreamSubscription<List<Expense>>> _expenseSubs = {};
  final Map<String, StreamSubscription<List<Settlement>>> _settlementSubs = {};
  final Map<String, List<Expense>> _expenses = {};
  final Map<String, List<Settlement>> _settlements = {};

  @override
  void initState() {
    super.initState();
    try {
      _service = widget.expenseService ?? ExpenseService();
    } catch (_) {
      _service = null; // Firebase not available (for example in tests).
    }
    _sync();
  }

  @override
  void didUpdateWidget(covariant OverallBalanceCard oldWidget) {
    super.didUpdateWidget(oldWidget);
    _sync();
  }

  @override
  void dispose() {
    for (final sub in _expenseSubs.values) {
      sub.cancel();
    }
    for (final sub in _settlementSubs.values) {
      sub.cancel();
    }
    super.dispose();
  }

  void _sync() {
    final service = _service;
    if (service == null) return;
    final ids = widget.groups.map((g) => g.id).toSet();

    for (final id in _expenseSubs.keys.toList()) {
      if (!ids.contains(id)) {
        _expenseSubs.remove(id)?.cancel();
        _expenses.remove(id);
      }
    }
    for (final id in _settlementSubs.keys.toList()) {
      if (!ids.contains(id)) {
        _settlementSubs.remove(id)?.cancel();
        _settlements.remove(id);
      }
    }

    for (final group in widget.groups) {
      _expenseSubs.putIfAbsent(
        group.id,
            () => service.watchGroupExpenses(group.id).listen((items) {
          _expenses[group.id] = items;
          if (mounted) setState(() {});
        }, onError: (Object _) {}),
      );
      _settlementSubs.putIfAbsent(
        group.id,
            () => service.watchSettlements(group.id).listen((items) {
          _settlements[group.id] = items;
          if (mounted) setState(() {});
        }, onError: (Object _) {}),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_service == null) return const SizedBox.shrink();

    final me = widget.currentUserUid;
    var owed = 0;
    var owe = 0;
    var toConfirm = 0;
    var biggestDebt = 0;
    var ready = 0;
    Group? confirmGroup;
    Group? debtGroup;

    for (final group in widget.groups) {
      final expenses = _expenses[group.id];
      final settlements = _settlements[group.id];
      if (expenses == null || settlements == null) continue;
      ready++;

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
      final net =
          BalanceCalculator.computeNetBalances(
            memberUids: group.memberIds,
            expenses: expenses,
            settledPayments: settled,
          )[me] ??
              0;

      if (net > 0) {
        owed += net;
      } else if (net < 0) {
        owe += -net;
        if (-net > biggestDebt) {
          biggestDebt = -net;
          debtGroup = group;
        }
      }

      final pending = settlements
          .where((s) => s.isPending && s.toUid == me)
          .length;
      if (pending > 0) {
        toConfirm += pending;
        confirmGroup ??= group;
      }
    }

    if (ready == 0) return const SizedBox.shrink();

    final confirmTarget = confirmGroup;
    final debtTarget = debtGroup;
    final hc = context.hc;
    final net = owed - owe;
    final label = net > 0
        ? 'Overall, you are owed'
        : net < 0
        ? 'Overall, you owe'
        : 'You are all settled up';
    final amountColor = net < 0 ? _warn : hc.heroAccent;

    return Container(
      padding: const EdgeInsets.all(22),
      decoration: BoxDecoration(
        color: hc.hero,
        borderRadius: BorderRadius.circular(26),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: TextStyle(
              color: hc.onHero,
              fontSize: 14,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            BalanceCalculator.formatCentavos(net.abs()),
            style: TextStyle(
              color: amountColor,
              fontSize: 40,
              fontWeight: FontWeight.w800,
              height: 1.1,
            ),
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: _Stat(
                  label: 'You are owed',
                  value: BalanceCalculator.formatCentavos(owed),
                  color: hc.heroAccent,
                  labelColor: hc.onHero,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _Stat(
                  label: 'You owe',
                  value: BalanceCalculator.formatCentavos(owe),
                  color: _warn,
                  labelColor: hc.onHero,
                ),
              ),
            ],
          ),
          if (confirmTarget != null) ...[
            const SizedBox(height: 14),
            _ActionRow(
              icon: Icons.hourglass_top_rounded,
              text: toConfirm == 1
                  ? '1 payment is waiting for your confirmation'
                  : '$toConfirm payments are waiting for your confirmation',
              onTap: () => widget.onOpenGroup(confirmTarget),
            ),
          ],
          if (debtTarget != null) ...[
            const SizedBox(height: 10),
            _ActionRow(
              icon: Icons.payments_rounded,
              text:
              'You owe ${BalanceCalculator.formatCentavos(biggestDebt)} in ${debtTarget.name}',
              onTap: () => widget.onOpenGroup(debtTarget),
            ),
          ],
        ],
      ),
    );
  }
}

class _Stat extends StatelessWidget {
  const _Stat({
    required this.label,
    required this.value,
    required this.color,
    required this.labelColor,
  });

  final String label;
  final String value;
  final Color color;
  final Color labelColor;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: .08),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: TextStyle(color: labelColor, fontSize: 12)),
          const SizedBox(height: 4),
          Text(
            value,
            style: TextStyle(
              color: color,
              fontSize: 18,
              fontWeight: FontWeight.w800,
            ),
          ),
        ],
      ),
    );
  }
}

class _ActionRow extends StatelessWidget {
  const _ActionRow({
    required this.icon,
    required this.text,
    required this.onTap,
  });

  final IconData icon;
  final String text;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final hc = context.hc;
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        decoration: BoxDecoration(
          color: Colors.white.withValues(alpha: .1),
          borderRadius: BorderRadius.circular(14),
        ),
        child: Row(
          children: [
            Icon(icon, size: 18, color: hc.heroAccent),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                text,
                style: TextStyle(
                  color: hc.onHero,
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
            Icon(Icons.chevron_right_rounded, size: 18, color: hc.onHero),
          ],
        ),
      ),
    );
  }
}