import 'package:flutter/material.dart';

import '../models/settlement.dart';
import '../theme/app_theme.dart';
import '../utils/balance_calculator.dart';
import 'hatian_card.dart';

/// Pending and settled payments for a group. Only the recipient (toUid)
/// sees the "Confirm" button on a pending payment.
class SettlementList extends StatelessWidget {
  const SettlementList({
    super.key,
    required this.settlements,
    required this.currentUserUid,
    required this.nameFor,
    required this.onConfirm,
  });

  final List<Settlement> settlements;
  final String currentUserUid;
  final String Function(String uid) nameFor;
  final Future<void> Function(Settlement settlement) onConfirm;

  @override
  Widget build(BuildContext context) {
    if (settlements.isEmpty) {
      return HatianCard(
        child: Text(
          'No payments recorded yet.',
          style: TextStyle(color: context.hc.muted),
        ),
      );
    }

    final pending = settlements.where((s) => s.isPending).toList();
    final settled = settlements.where((s) => s.isSettled).toList();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        for (final s in [...pending, ...settled])
          _SettlementCard(
            settlement: s,
            currentUserUid: currentUserUid,
            nameFor: nameFor,
            onConfirm: onConfirm,
          ),
      ],
    );
  }
}

class _SettlementCard extends StatefulWidget {
  const _SettlementCard({
    required this.settlement,
    required this.currentUserUid,
    required this.nameFor,
    required this.onConfirm,
  });

  final Settlement settlement;
  final String currentUserUid;
  final String Function(String uid) nameFor;
  final Future<void> Function(Settlement settlement) onConfirm;

  @override
  State<_SettlementCard> createState() => _SettlementCardState();
}

class _SettlementCardState extends State<_SettlementCard> {
  bool _confirming = false;

  Future<void> _confirm() async {
    setState(() => _confirming = true);
    try {
      await widget.onConfirm(widget.settlement);
    } finally {
      if (mounted) setState(() => _confirming = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = widget.settlement;
    final hc = context.hc;
    final canConfirm = s.isPending && s.toUid == widget.currentUserUid;
    final statusColor = s.isSettled ? hc.positive : hatianPendingColor(context);
    final details = StringBuffer('via ${s.method}');
    if (s.note.isNotEmpty) details.write(' • ${s.note}');

    return HatianCard(
      child: Row(
        children: [
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              color: statusColor.withValues(alpha: .14),
              borderRadius: BorderRadius.circular(14),
            ),
            child: Icon(
              s.isSettled ? Icons.check_rounded : Icons.schedule_rounded,
              color: statusColor,
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '${widget.nameFor(s.fromUid)} paid ${widget.nameFor(s.toUid)}',
                  style: const TextStyle(fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 2),
                Text(
                  BalanceCalculator.formatCentavos(s.amountCentavos),
                  style: const TextStyle(
                    fontWeight: FontWeight.w800,
                    fontSize: 17,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  details.toString(),
                  style: TextStyle(color: hc.muted, fontSize: 13),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          if (canConfirm)
            FilledButton(
              onPressed: _confirming ? null : _confirm,
              child: _confirming
                  ? const SizedBox(
                width: 16,
                height: 16,
                child: CircularProgressIndicator(strokeWidth: 2),
              )
                  : const Text('Confirm'),
            )
          else
            HatianPill(
              label: s.isSettled ? 'Settled' : 'Pending',
              color: statusColor,
            ),
        ],
      ),
    );
  }
}