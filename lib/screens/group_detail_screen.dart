import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../models/app_user.dart';
import '../models/expense.dart';
import '../models/group.dart';
import '../models/settlement.dart';
import '../services/app_failure.dart';
import '../services/expense_service.dart';
import '../services/firestore_service.dart';
import '../utils/balance_calculator.dart';
import '../widgets/settlement_list.dart';
import 'add_expense_screen.dart';
import 'settle_up_dialog.dart';

class GroupDetailScreen extends StatefulWidget {
  const GroupDetailScreen({
    super.key,
    required this.group,
    required this.currentUserUid,
    this.groupService,
    this.firestoreService,
    this.expenseService,
    this.onSettleTap,
  });

  final Group group;
  final String currentUserUid;
  final GroupService? groupService;
  final FirestoreService? firestoreService;
  final ExpenseService? expenseService;

  /// Optional callback hook for Member 4's Settle Up dialog.
  final void Function(
      BuildContext context,
      Group group,
      RepaymentSuggestion suggestion,
      Map<String, UserProfile> profiles,
      )? onSettleTap;

  @override
  State<GroupDetailScreen> createState() => _GroupDetailScreenState();
}

class _GroupDetailScreenState extends State<GroupDetailScreen> {
  late final GroupService _groupService;
  late final ExpenseService _expenseService;
  Map<String, UserProfile> _profiles = {};
  final Set<String> _attemptedProfileUids = {};

  @override
  void initState() {
    super.initState();
    _groupService =
        widget.groupService ?? widget.firestoreService ?? FirestoreService();
    _expenseService = widget.expenseService ?? ExpenseService();
    _syncProfilesForMembers(widget.group.memberIds);
  }

  void _syncProfilesForMembers(List<String> memberIds) {
    final missingUids = memberIds
        .where((uid) => !_attemptedProfileUids.contains(uid))
        .toList();
    if (missingUids.isEmpty) return;

    _attemptedProfileUids.addAll(missingUids);
    _loadProfiles(memberIds);
  }

  Future<void> _loadProfiles(List<String> memberIds) async {
    try {
      final loaded = await _groupService.fetchMemberProfiles(memberIds);
      if (mounted) {
        setState(() => _profiles = loaded);
      }
    } catch (_) {
      // Falls back gracefully to generic labels if a profile is unreadable.
    }
  }

  String _nameFor(String uid) {
    final name = _profiles[uid]?.name ?? 'Member';
    return uid == widget.currentUserUid ? '$name (You)' : name;
  }

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<Group?>(
      stream: _groupService.watchGroup(widget.group.id),
      initialData: widget.group,
      builder: (context, groupSnapshot) {
        final group = groupSnapshot.data ?? widget.group;
        _syncProfilesForMembers(group.memberIds);

        return DefaultTabController(
          length: 3,
          child: Scaffold(
            appBar: AppBar(
              title: Text(group.name),
              actions: [
                IconButton(
                  tooltip: 'Copy Invite Code (${group.inviteCode})',
                  icon: const Icon(Icons.share),
                  onPressed: () {
                    Clipboard.setData(ClipboardData(text: group.inviteCode));
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text('Invite code ${group.inviteCode} copied!'),
                      ),
                    );
                  },
                ),
              ],
              bottom: const TabBar(
                tabs: [
                  Tab(text: 'Expenses'),
                  Tab(text: 'Balances'),
                  Tab(text: 'Members'),
                ],
              ),
            ),
            floatingActionButton: FloatingActionButton.extended(
              onPressed: () {
                Navigator.of(context).push(
                  MaterialPageRoute(
                    builder: (_) => AddExpenseScreen(
                      group: group,
                      currentUserUid: widget.currentUserUid,
                      memberProfiles: _profiles,
                      expenseService: _expenseService,
                    ),
                  ),
                );
              },
              icon: const Icon(Icons.add),
              label: const Text('Add Expense'),
            ),
            body: StreamBuilder<List<Expense>>(
              stream: _expenseService.watchGroupExpenses(group.id),
              builder: (context, expenseSnap) {
                if (expenseSnap.connectionState == ConnectionState.waiting &&
                    !expenseSnap.hasData) {
                  return const Center(child: CircularProgressIndicator());
                }
                if (expenseSnap.hasError) {
                  return Center(
                    child: Padding(
                      padding: const EdgeInsets.all(24),
                      child: Text(
                        'Could not load expenses: ${expenseSnap.error}',
                        textAlign: TextAlign.center,
                      ),
                    ),
                  );
                }

                final expenses = expenseSnap.data ?? const [];

                return StreamBuilder<List<Settlement>>(
                  stream: _expenseService.watchSettlements(group.id),
                  builder: (context, settledSnap) {
                    final settlements = settledSnap.data ?? const [];
                    // Only confirmed ("settled") payments change balances.
                    final settled = settlements
                        .where((p) => p.isSettled)
                        .map(
                          (p) => SettledPayment(
                        fromUid: p.fromUid,
                        toUid: p.toUid,
                        amountCentavos: p.amountCentavos,
                      ),
                    )
                        .toList();
                    final netBalances = BalanceCalculator.computeNetBalances(
                      memberUids: group.memberIds,
                      expenses: expenses,
                      settledPayments: settled,
                    );
                    final suggestions =
                    BalanceCalculator.simplifyDebts(netBalances);

                    return TabBarView(
                      children: [
                        _buildExpensesTab(context, expenses),
                        _buildBalancesTab(
                          context,
                          group,
                          netBalances,
                          suggestions,
                          settlements,
                        ),
                        _buildMembersTab(context, group),
                      ],
                    );
                  },
                );
              },
            ),
          ),
        );
      },
    );
  }

  Widget _buildExpensesTab(BuildContext context, List<Expense> expenses) {
    if (expenses.isEmpty) {
      return const Center(
        child: Text('No expenses yet. Tap "Add Expense" to start splitting!'),
      );
    }

    return ListView.separated(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 88),
      itemCount: expenses.length,
      separatorBuilder: (_, _) => const SizedBox(height: 8),
      itemBuilder: (context, index) {
        final exp = expenses[index];
        final yourShare = exp.splits[widget.currentUserUid] ?? 0;

        return Card(
          child: ListTile(
            leading: const CircleAvatar(child: Icon(Icons.receipt_long)),
            title: Text(exp.title),
            subtitle: Text(
              'Paid by ${_nameFor(exp.paidByUid)} • Your share: ${BalanceCalculator.formatCentavos(yourShare)}',
            ),
            trailing: Text(
              BalanceCalculator.formatCentavos(exp.totalCentavos),
              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildBalancesTab(
      BuildContext context,
      Group group,
      Map<String, int> netBalances,
      List<RepaymentSuggestion> suggestions,
      List<Settlement> settlements,
      ) {
    final theme = Theme.of(context);

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 88),
      children: [
        Text('Suggested Repayments', style: theme.textTheme.titleMedium),
        const SizedBox(height: 8),
        if (suggestions.isEmpty)
          const Card(
            child: Padding(
              padding: EdgeInsets.all(16),
              child: Text('All settled up! Nobody owes anything right now.'),
            ),
          )
        else
          ...suggestions.map((s) {
            final isYouDebtor = s.fromUid == widget.currentUserUid;
            return Card(
              child: ListTile(
                leading: Icon(
                  Icons.swap_horiz,
                  color: isYouDebtor
                      ? theme.colorScheme.error
                      : Colors.green.shade700,
                ),
                title: Text('${_nameFor(s.fromUid)} pays ${_nameFor(s.toUid)}'),
                subtitle: Text(
                  BalanceCalculator.formatCentavos(s.amountCentavos),
                  style: theme.textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
                ),
                trailing: _settleAction(context, group, s, settlements),
              ),
            );
          }),
        const SizedBox(height: 20),
        Text('Payments', style: theme.textTheme.titleMedium),
        const SizedBox(height: 8),
        SettlementList(
          settlements: settlements,
          currentUserUid: widget.currentUserUid,
          nameFor: _nameFor,
          onConfirm: _confirmSettlement,
        ),
        const SizedBox(height: 20),
        Text('Net Balances', style: theme.textTheme.titleMedium),
        const SizedBox(height: 8),
        ...group.memberIds.map((uid) {
          final balance = netBalances[uid] ?? 0;
          final isPositive = balance > 0;
          final isNegative = balance < 0;
          final statusText = isPositive
              ? 'Is owed ${BalanceCalculator.formatCentavos(balance)}'
              : isNegative
              ? 'Owes ${BalanceCalculator.formatCentavos(-balance)}'
              : 'Settled';

          return Card(
            child: ListTile(
              title: Text(_nameFor(uid)),
              trailing: Text(
                statusText,
                style: TextStyle(
                  fontWeight: FontWeight.w600,
                  color: isPositive
                      ? Colors.green.shade700
                      : isNegative
                      ? theme.colorScheme.error
                      : theme.colorScheme.onSurfaceVariant,
                ),
              ),
            ),
          );
        }),
      ],
    );
  }

  /// Settle button for the debtor, "Pending" chip once they marked it paid.
  Widget? _settleAction(
      BuildContext context,
      Group group,
      RepaymentSuggestion s,
      List<Settlement> settlements,
      ) {
    final hasPending = settlements.any(
          (p) => p.isPending && p.fromUid == s.fromUid && p.toUid == s.toUid,
    );
    if (hasPending) return const Chip(label: Text('Pending'));

    // Only the debtor marks a repayment as paid.
    if (s.fromUid != widget.currentUserUid) return null;

    return FilledButton.tonal(
      onPressed: () {
        final custom = widget.onSettleTap;
        if (custom != null) {
          custom(context, group, s, _profiles);
          return;
        }
        showSettleUpDialog(
          context,
          group: group,
          suggestion: s,
          profiles: _profiles,
          expenseService: _expenseService,
        );
      },
      child: const Text('Settle'),
    );
  }

  Future<void> _confirmSettlement(Settlement settlement) async {
    final messenger = ScaffoldMessenger.of(context);
    try {
      await _expenseService.confirmSettlement(settlement.id);
      messenger.showSnackBar(
        const SnackBar(content: Text('Payment confirmed. Balances updated.')),
      );
    } on AppFailure catch (failure) {
      messenger.showSnackBar(SnackBar(content: Text(failure.message)));
    }
  }

  Widget _buildMembersTab(BuildContext context, Group group) {
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 88),
      children: [
        Card(
          child: ListTile(
            leading: const Icon(Icons.vpn_key),
            title: Text('Invite Code: ${group.inviteCode}'),
            subtitle: const Text('Share this 6-character code to invite others'),
            trailing: IconButton(
              icon: const Icon(Icons.copy),
              onPressed: () {
                Clipboard.setData(ClipboardData(text: group.inviteCode));
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Invite code copied!')),
                );
              },
            ),
          ),
        ),
        const SizedBox(height: 12),
        ...group.memberIds.map((uid) {
          final profile = _profiles[uid];
          final paymentNote = profile?.paymentNote ?? '';
          return Card(
            child: ListTile(
              leading: CircleAvatar(
                child: Text((profile?.name ?? 'M')[0].toUpperCase()),
              ),
              title: Text(_nameFor(uid)),
              subtitle: Text(
                paymentNote.isNotEmpty
                    ? 'Payment: $paymentNote'
                    : 'No payment note set',
              ),
              trailing: uid == group.createdBy
                  ? const Chip(label: Text('Owner'))
                  : null,
            ),
          );
        }),
      ],
    );
  }
}