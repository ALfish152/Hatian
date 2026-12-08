import 'package:flutter/material.dart';

import '../models/settlement.dart';
import '../utils/balance_calculator.dart';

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
      return const Card(
        child: Padding(
          padding: EdgeInsets.all(16),
          child: Text('No payments recorded yet.'),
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
    final theme = Theme.of(context);
    final canConfirm = s.isPending && s.toUid == widget.currentUserUid;
    final details = StringBuffer('via ${s.method}');
    if (s.note.isNotEmpty) details.write(' • ${s.note}');

    return Card(
      child: ListTile(
        leading: Icon(
          s.isSettled ? Icons.check_circle : Icons.hourglass_top,
          color: s.isSettled ? Colors.green.shade700 : Colors.orange.shade700,
        ),
        title: Text(
          '${widget.nameFor(s.fromUid)} paid ${widget.nameFor(s.toUid)} '
              '${BalanceCalculator.formatCentavos(s.amountCentavos)}',
        ),
        subtitle: Text(
          '$details\n${s.isSettled ? 'Settled' : 'Waiting for confirmation'}',
        ),
        isThreeLine: true,
        trailing: canConfirm
            ? FilledButton(
          onPressed: _confirming ? null : _confirm,
          child: _confirming
              ? const SizedBox(
            width: 16,
            height: 16,
            child: CircularProgressIndicator(strokeWidth: 2),
          )
              : const Text('Confirm'),
        )
            : Chip(
          label: Text(s.isSettled ? 'Settled' : 'Pending'),
          backgroundColor: s.isSettled
              ? Colors.green.shade50
              : theme.colorScheme.surfaceContainerHighest,
        ),
      ),
    );
  }
}