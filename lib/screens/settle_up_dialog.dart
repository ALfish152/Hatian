import 'package:flutter/material.dart';

import '../models/app_user.dart';
import '../models/group.dart';
import '../models/settlement.dart';
import '../services/app_failure.dart';
import '../services/expense_service.dart';
import '../utils/balance_calculator.dart';

Future<bool> showSettleUpDialog(
    BuildContext context, {
      required Group group,
      required RepaymentSuggestion suggestion,
      required Map<String, UserProfile> profiles,
      required ExpenseService expenseService,
    }) async {
  final result = await showDialog<bool>(
    context: context,
    builder: (_) => SettleUpDialog(
      group: group,
      suggestion: suggestion,
      profiles: profiles,
      expenseService: expenseService,
    ),
  );
  return result ?? false;
}

class SettleUpDialog extends StatefulWidget {
  const SettleUpDialog({
    super.key,
    required this.group,
    required this.suggestion,
    required this.profiles,
    required this.expenseService,
  });

  final Group group;
  final RepaymentSuggestion suggestion;
  final Map<String, UserProfile> profiles;
  final ExpenseService expenseService;

  @override
  State<SettleUpDialog> createState() => _SettleUpDialogState();
}

class _SettleUpDialogState extends State<SettleUpDialog> {
  final _noteController = TextEditingController();
  String _method = Settlement.methods.first;
  bool _saving = false;
  String? _error;

  @override
  void dispose() {
    _noteController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      await widget.expenseService.createSettlement(
        groupId: widget.group.id,
        fromUid: widget.suggestion.fromUid,
        toUid: widget.suggestion.toUid,
        amountCentavos: widget.suggestion.amountCentavos,
        method: _method,
        note: _noteController.text,
      );
      if (mounted) Navigator.of(context).pop(true);
    } on AppFailure catch (failure) {
      if (mounted) {
        setState(() {
          _saving = false;
          _error = failure.message;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final payee = widget.profiles[widget.suggestion.toUid];
    final payeeName = payee?.name ?? 'Member';
    final payeeNote = payee?.paymentNote ?? '';

    return AlertDialog(
      title: const Text('Settle up'),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Pay $payeeName '
                  '${BalanceCalculator.formatCentavos(widget.suggestion.amountCentavos)}',
              style: Theme.of(context).textTheme.titleMedium,
            ),
            if (payeeNote.isNotEmpty) ...[
              const SizedBox(height: 4),
              Text('Their payment note: $payeeNote'),
            ],
            const SizedBox(height: 16),
            const Text('Payment method'),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              children: [
                for (final method in Settlement.methods)
                  ChoiceChip(
                    label: Text(method),
                    showCheckmark: false,
                    selectedColor: Theme.of(context).colorScheme.primary,
                    labelStyle: TextStyle(
                      fontWeight: FontWeight.w700,
                      color: _method == method
                          ? Theme.of(context).colorScheme.onPrimary
                          : null,
                    ),
                    selected: _method == method,
                    onSelected: _saving
                        ? null
                        : (_) => setState(() => _method = method),
                  ),
              ],
            ),
            const SizedBox(height: 16),
            TextField(
              controller: _noteController,
              enabled: !_saving,
              maxLength: 120,
              decoration: const InputDecoration(
                labelText: 'Note or reference (optional)',
                border: OutlineInputBorder(),
              ),
            ),
            if (_error != null)
              Text(
                _error!,
                style: TextStyle(color: Theme.of(context).colorScheme.error),
              ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: _saving ? null : () => Navigator.of(context).pop(false),
          child: const Text('Cancel'),
        ),
        FilledButton(
          onPressed: _saving ? null : _submit,
          child: _saving
              ? const SizedBox(
            width: 18,
            height: 18,
            child: CircularProgressIndicator(strokeWidth: 2),
          )
              : const Text('Mark as Paid'),
        ),
      ],
    );
  }
}