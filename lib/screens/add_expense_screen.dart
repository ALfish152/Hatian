import 'package:flutter/material.dart';

import '../models/app_user.dart';
import '../models/group.dart';
import '../services/app_failure.dart';
import '../services/expense_service.dart';
import '../utils/balance_calculator.dart';

enum SplitMode { equal, custom }

class AddExpenseScreen extends StatefulWidget {
  const AddExpenseScreen({
    super.key,
    required this.group,
    required this.currentUserUid,
    required this.memberProfiles,
    this.expenseService,
  });

  final Group group;
  final String currentUserUid;
  final Map<String, UserProfile> memberProfiles;
  final ExpenseService? expenseService;

  @override
  State<AddExpenseScreen> createState() => _AddExpenseScreenState();
}

class _AddExpenseScreenState extends State<AddExpenseScreen> {
  final _titleController = TextEditingController();
  final _amountController = TextEditingController();
  final Map<String, TextEditingController> _customControllers = {};

  late final ExpenseService _expenseService;
  late String _paidByUid;
  late Set<String> _selectedParticipants;
  SplitMode _splitMode = SplitMode.equal;
  bool _isSaving = false;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    _expenseService = widget.expenseService ?? ExpenseService();
    _paidByUid = widget.group.hasMember(widget.currentUserUid)
        ? widget.currentUserUid
        : widget.group.memberIds.first;
    _selectedParticipants = Set<String>.from(widget.group.memberIds);

    for (final uid in widget.group.memberIds) {
      _customControllers[uid] = TextEditingController();
    }
  }

  @override
  void dispose() {
    _titleController.dispose();
    _amountController.dispose();
    for (final controller in _customControllers.values) {
      controller.dispose();
    }
    super.dispose();
  }

  String _displayName(String uid) {
    final name = widget.memberProfiles[uid]?.name ?? 'Member';
    return uid == widget.currentUserUid ? '$name (You)' : name;
  }

  int get _totalCentavos =>
      BalanceCalculator.pesosToCentavos(_amountController.text);

  Map<String, int> _buildSplits() {
    final participants = widget.group.memberIds
        .where(_selectedParticipants.contains)
        .toList();

    if (_splitMode == SplitMode.equal) {
      return BalanceCalculator.splitEqually(
        totalCentavos: _totalCentavos,
        participantUids: participants,
        payerUid: _paidByUid,
      );
    }

    final custom = <String, int>{};
    for (final uid in participants) {
      final cents = BalanceCalculator.pesosToCentavos(
        _customControllers[uid]?.text ?? '',
      );
      if (cents > 0) {
        custom[uid] = cents;
      }
    }
    return custom;
  }

  int get _customEnteredCentavos {
    var sum = 0;
    for (final uid in _selectedParticipants) {
      sum += BalanceCalculator.pesosToCentavos(
        _customControllers[uid]?.text ?? '',
      );
    }
    return sum;
  }

  Future<void> _submit() async {
    setState(() => _errorMessage = null);

    final total = _totalCentavos;
    if (_titleController.text.trim().isEmpty) {
      setState(() => _errorMessage = 'Enter a title (e.g., Groceries, Dinner).');
      return;
    }
    if (total <= 0) {
      setState(() => _errorMessage = 'Enter a valid amount greater than ₱0.');
      return;
    }
    if (_selectedParticipants.isEmpty) {
      setState(() => _errorMessage = 'Select at least one participant.');
      return;
    }

    final splits = _buildSplits();
    final splitTotal = splits.values.fold<int>(0, (a, b) => a + b);
    if (splitTotal != total) {
      final diff = total - splitTotal;
      setState(() {
        _errorMessage =
        'Custom shares (${BalanceCalculator.formatCentavos(splitTotal)}) must equal ${BalanceCalculator.formatCentavos(total)} (difference: ${BalanceCalculator.formatCentavos(diff)}).';
      });
      return;
    }

    setState(() => _isSaving = true);
    try {
      await _expenseService.addExpense(
        groupId: widget.group.id,
        title: _titleController.text,
        totalCentavos: total,
        paidByUid: _paidByUid,
        splits: splits,
      );
      if (mounted) Navigator.of(context).pop(true);
    } on AppFailure catch (e) {
      if (mounted) setState(() => _errorMessage = e.message);
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final previewSplits =
    _splitMode == SplitMode.equal && _totalCentavos > 0
        ? _buildSplits()
        : <String, int>{};

    return Scaffold(
      appBar: AppBar(title: const Text('Add Expense')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          if (_errorMessage != null) ...[
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: theme.colorScheme.errorContainer,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Text(
                _errorMessage!,
                style: TextStyle(color: theme.colorScheme.onErrorContainer),
              ),
            ),
            const SizedBox(height: 12),
          ],
          TextField(
            controller: _titleController,
            textCapitalization: TextCapitalization.sentences,
            decoration: const InputDecoration(
              labelText: 'Expense Title',
              hintText: 'e.g., Groceries, Electric Bill, Lunch',
              border: OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _amountController,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            onChanged: (_) => setState(() {}),
            decoration: const InputDecoration(
              labelText: 'Total Amount (PHP)',
              prefixText: '₱ ',
              hintText: '0.00',
              border: OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 16),
          DropdownButtonFormField<String>(
            value: _paidByUid,
            decoration: const InputDecoration(
              labelText: 'Paid By',
              border: OutlineInputBorder(),
            ),
            items: widget.group.memberIds
                .map(
                  (uid) => DropdownMenuItem(
                value: uid,
                child: Text(_displayName(uid)),
              ),
            )
                .toList(),
            onChanged: (value) {
              if (value != null) setState(() => _paidByUid = value);
            },
          ),
          const SizedBox(height: 20),
          Text('Split Method', style: theme.textTheme.titleMedium),
          const SizedBox(height: 8),
          SegmentedButton<SplitMode>(
            segments: const [
              ButtonSegment(
                value: SplitMode.equal,
                label: Text('Equal Split'),
                icon: Icon(Icons.balance),
              ),
              ButtonSegment(
                value: SplitMode.custom,
                label: Text('Exact Amounts'),
                icon: Icon(Icons.edit_note),
              ),
            ],
            selected: {_splitMode},
            onSelectionChanged: (selection) {
              setState(() => _splitMode = selection.first);
            },
          ),
          const SizedBox(height: 16),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text('Split Among', style: theme.textTheme.titleMedium),
              if (_splitMode == SplitMode.custom)
                Text(
                  '${BalanceCalculator.formatCentavos(_customEnteredCentavos)} / ${BalanceCalculator.formatCentavos(_totalCentavos)}',
                  style: theme.textTheme.labelLarge?.copyWith(
                    color: _customEnteredCentavos == _totalCentavos &&
                        _totalCentavos > 0
                        ? Colors.green.shade700
                        : theme.colorScheme.error,
                  ),
                ),
            ],
          ),
          const SizedBox(height: 8),
          ...widget.group.memberIds.map((uid) {
            final isChecked = _selectedParticipants.contains(uid);
            return Card(
              margin: const EdgeInsets.only(bottom: 8),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                child: Row(
                  children: [
                    Checkbox(
                      value: isChecked,
                      onChanged: (checked) {
                        setState(() {
                          if (checked == true) {
                            _selectedParticipants.add(uid);
                          } else {
                            _selectedParticipants.remove(uid);
                          }
                        });
                      },
                    ),
                    Expanded(
                      child: Text(
                        _displayName(uid),
                        style: theme.textTheme.bodyLarge,
                      ),
                    ),
                    if (_splitMode == SplitMode.equal)
                      Text(
                        isChecked && previewSplits.containsKey(uid)
                            ? BalanceCalculator.formatCentavos(
                          previewSplits[uid]!,
                        )
                            : '₱0.00',
                        style: theme.textTheme.titleSmall,
                      )
                    else
                      SizedBox(
                        width: 110,
                        child: TextField(
                          controller: _customControllers[uid],
                          enabled: isChecked,
                          keyboardType: const TextInputType.numberWithOptions(
                            decimal: true,
                          ),
                          onChanged: (_) => setState(() {}),
                          decoration: const InputDecoration(
                            prefixText: '₱',
                            hintText: '0.00',
                            isDense: true,
                            border: OutlineInputBorder(),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            );
          }),
          const SizedBox(height: 20),
          FilledButton.icon(
            onPressed: _isSaving ? null : _submit,
            icon: _isSaving
                ? const SizedBox(
              width: 18,
              height: 18,
              child: CircularProgressIndicator(strokeWidth: 2),
            )
                : const Icon(Icons.check),
            label: Text(_isSaving ? 'Saving...' : 'Save Expense'),
          ),
        ],
      ),
    );
  }
}