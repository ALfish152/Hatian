import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../models/app_user.dart';
import '../models/expense.dart';
import '../models/group.dart';
import '../models/settlement.dart';
import '../services/app_failure.dart';
import '../services/expense_service.dart';
import '../services/firestore_service.dart';
import '../theme/app_theme.dart';
import '../utils/balance_calculator.dart';
import '../utils/navigation.dart';
import '../widgets/hatian_card.dart';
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
                  tooltip: 'Home',
                  icon: const Icon(Icons.home_rounded),
                  onPressed: () => goHome(context),
                ),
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

  Widget _sectionTitle(String title) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Text(
        title,
        style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 17),
      ),
    );
  }

  Widget _buildExpensesTab(BuildContext context, List<Expense> expenses) {
    final hc = context.hc;
    if (expenses.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(32),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.receipt_long_rounded, size: 44, color: hc.muted),
              const SizedBox(height: 12),
              const Text(
                'No expenses yet',
                style: TextStyle(fontWeight: FontWeight.w800, fontSize: 17),
              ),
              const SizedBox(height: 4),
              Text(
                'Tap "Add Expense" to start splitting.',
                style: TextStyle(color: hc.muted),
              ),
            ],
          ),
        ),
      );
    }

    return ListView.builder(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 96),
      itemCount: expenses.length,
      itemBuilder: (context, index) {
        final exp = expenses[index];
        final yourShare = exp.splits[widget.currentUserUid] ?? 0;
        final youPaid = exp.paidByUid == widget.currentUserUid;
        final payer = youPaid ? 'You paid' : 'Paid by ${_nameFor(exp.paidByUid)}';

        return HatianCard(
          child: Row(
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: hc.mint,
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Icon(Icons.receipt_long_rounded, color: hc.onMint),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      exp.title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontWeight: FontWeight.w800,
                        fontSize: 16,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      '$payer • Your share ${BalanceCalculator.formatCentavos(yourShare)}',
                      style: TextStyle(color: hc.muted, fontSize: 13),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Text(
                BalanceCalculator.formatCentavos(exp.totalCentavos),
                style: const TextStyle(
                  fontWeight: FontWeight.w800,
                  fontSize: 16,
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildHero(
      BuildContext context,
      Group group,
      int myNet,
      List<RepaymentSuggestion> suggestions,
      List<Settlement> settlements,
      ) {
    final hc = context.hc;
    final owed = myNet > 0;
    final owes = myNet < 0;
    final label = owed
        ? 'You are owed'
        : owes
        ? 'You owe'
        : 'You are all settled up';
    final amountColor = owes ? const Color(0xFFFFA08F) : hc.heroAccent;
    final count = group.memberIds.length;

    // Repayments you still have to make (not already marked as paid).
    final toPay = suggestions
        .where(
          (s) =>
      s.fromUid == widget.currentUserUid &&
          !settlements.any(
                (p) =>
            p.isPending &&
                p.fromUid == s.fromUid &&
                p.toUid == s.toUid,
          ),
    )
        .toList();
    final awaitingYou = settlements
        .where((p) => p.isPending && p.toUid == widget.currentUserUid)
        .length;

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
            BalanceCalculator.formatCentavos(myNet.abs()),
            style: TextStyle(
              color: amountColor,
              fontSize: 40,
              fontWeight: FontWeight.w800,
              height: 1.1,
            ),
          ),
          const SizedBox(height: 10),
          Text(
            '${group.name} • $count ${count == 1 ? 'member' : 'members'}',
            style: TextStyle(color: hc.onHero, fontSize: 13),
          ),
          if (toPay.isNotEmpty) ...[
            const SizedBox(height: 16),
            FilledButton.icon(
              onPressed: () => showSettleUpDialog(
                context,
                group: group,
                suggestion: toPay.first,
                profiles: _profiles,
                expenseService: _expenseService,
              ),
              style: FilledButton.styleFrom(
                backgroundColor: hc.heroAccent,
                foregroundColor: AppColors.deepForest,
                minimumSize: const Size.fromHeight(48),
              ),
              icon: const Icon(Icons.payments_rounded, size: 20),
              label: Text(
                'Settle ${BalanceCalculator.formatCentavos(toPay.first.amountCentavos)} with ${_nameFor(toPay.first.toUid)}',
              ),
            ),
            if (toPay.length > 1)
              Padding(
                padding: const EdgeInsets.only(top: 8),
                child: Text(
                  '+${toPay.length - 1} more below',
                  style: TextStyle(color: hc.onHero, fontSize: 13),
                ),
              ),
          ],
          if (awaitingYou > 0) ...[
            const SizedBox(height: 14),
            Row(
              children: [
                Icon(
                  Icons.hourglass_top_rounded,
                  size: 16,
                  color: hc.heroAccent,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    awaitingYou == 1
                        ? '1 payment is waiting for your confirmation'
                        : '$awaitingYou payments are waiting for your confirmation',
                    style: TextStyle(color: hc.onHero, fontSize: 13),
                  ),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildRepaymentCard(
      BuildContext context,
      Group group,
      RepaymentSuggestion s,
      List<Settlement> settlements,
      ) {
    final hc = context.hc;
    final isYouDebtor = s.fromUid == widget.currentUserUid;
    final isYouCreditor = s.toUid == widget.currentUserUid;
    final amountColor = isYouDebtor
        ? hc.negative
        : isYouCreditor
        ? hc.positive
        : null;
    final action = _settleAction(context, group, s, settlements);

    return HatianCard(
      child: Row(
        children: [
          HatianAvatar(name: _profiles[s.fromUid]?.name ?? ''),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 6),
            child: Icon(Icons.arrow_forward_rounded, size: 16, color: hc.muted),
          ),
          HatianAvatar(name: _profiles[s.toUid]?.name ?? ''),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '${_nameFor(s.fromUid)} pays ${_nameFor(s.toUid)}',
                  style: const TextStyle(fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 2),
                Text(
                  BalanceCalculator.formatCentavos(s.amountCentavos),
                  style: TextStyle(
                    fontWeight: FontWeight.w800,
                    fontSize: 18,
                    color: amountColor,
                  ),
                ),
              ],
            ),
          ),
          if (action != null) ...[const SizedBox(width: 8), action],
        ],
      ),
    );
  }

  Widget _buildBalancesTab(
      BuildContext context,
      Group group,
      Map<String, int> netBalances,
      List<RepaymentSuggestion> suggestions,
      List<Settlement> settlements,
      ) {
    final hc = context.hc;
    final myNet = netBalances[widget.currentUserUid] ?? 0;

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 96),
      children: [
        _buildHero(context, group, myNet, suggestions, settlements),
        const SizedBox(height: 24),
        _sectionTitle('Suggested repayments'),
        if (suggestions.isEmpty)
          HatianCard(
            child: Row(
              children: [
                Icon(Icons.check_circle_rounded, color: hc.positive),
                const SizedBox(width: 12),
                const Expanded(
                  child: Text('All settled up! Nobody owes anything right now.'),
                ),
              ],
            ),
          )
        else
          ...suggestions.map(
                (s) => _buildRepaymentCard(context, group, s, settlements),
          ),
        const SizedBox(height: 14),
        _sectionTitle('Payments'),
        SettlementList(
          settlements: settlements,
          currentUserUid: widget.currentUserUid,
          nameFor: _nameFor,
          onConfirm: _confirmSettlement,
        ),
        const SizedBox(height: 14),
        _sectionTitle('Net balances'),
        ...group.memberIds.map((uid) {
          final balance = netBalances[uid] ?? 0;
          final color = balance > 0
              ? hc.positive
              : balance < 0
              ? hc.negative
              : hc.muted;
          final statusText = balance > 0
              ? 'Is owed ${BalanceCalculator.formatCentavos(balance)}'
              : balance < 0
              ? 'Owes ${BalanceCalculator.formatCentavos(-balance)}'
              : 'Settled';

          return HatianCard(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            child: Row(
              children: [
                HatianAvatar(name: _profiles[uid]?.name ?? '', size: 36),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    _nameFor(uid),
                    style: const TextStyle(fontWeight: FontWeight.w700),
                  ),
                ),
                Text(
                  statusText,
                  style: TextStyle(fontWeight: FontWeight.w700, color: color),
                ),
              ],
            ),
          );
        }),
      ],
    );
  }

  /// Settle button for the debtor, "Pending" pill once they marked it paid.
  Widget? _settleAction(
      BuildContext context,
      Group group,
      RepaymentSuggestion s,
      List<Settlement> settlements,
      ) {
    final hasPending = settlements.any(
          (p) => p.isPending && p.fromUid == s.fromUid && p.toUid == s.toUid,
    );
    if (hasPending) {
      return HatianPill(
        label: 'Pending',
        color: hatianPendingColor(context),
      );
    }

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
    final ok = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Confirm payment?'),
        content: Text(
          'Did you receive ${BalanceCalculator.formatCentavos(settlement.amountCentavos)} '
              'from ${_nameFor(settlement.fromUid)} via ${settlement.method}?\n\n'
              'Once confirmed, balances update and this cannot be undone.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Not yet'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text('Yes, I received it'),
          ),
        ],
      ),
    );
    if (ok != true) return;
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
    final hc = context.hc;
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 96),
      children: [
        HatianCard(
          margin: const EdgeInsets.only(bottom: 20),
          child: Row(
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: hc.mint,
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Icon(Icons.vpn_key_rounded, color: hc.onMint),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Invite code ${group.inviteCode}',
                      style: const TextStyle(
                        fontWeight: FontWeight.w800,
                        fontSize: 16,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      'Share this 6-character code to invite others',
                      style: TextStyle(color: hc.muted, fontSize: 13),
                    ),
                  ],
                ),
              ),
              IconButton(
                tooltip: 'Copy invite code',
                icon: const Icon(Icons.copy_rounded),
                onPressed: () {
                  Clipboard.setData(ClipboardData(text: group.inviteCode));
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('Invite code copied!')),
                  );
                },
              ),
            ],
          ),
        ),
        _sectionTitle('Members'),
        ...group.memberIds.map((uid) {
          final profile = _profiles[uid];
          final paymentNote = profile?.paymentNote ?? '';
          return HatianCard(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            child: Row(
              children: [
                HatianAvatar(name: profile?.name ?? ''),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        _nameFor(uid),
                        style: const TextStyle(fontWeight: FontWeight.w700),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        paymentNote.isNotEmpty
                            ? 'Payment: $paymentNote'
                            : 'No payment note set',
                        style: TextStyle(color: hc.muted, fontSize: 13),
                      ),
                    ],
                  ),
                ),
                if (uid == group.createdBy)
                  HatianPill(label: 'Owner', color: hc.onMint),
              ],
            ),
          );
        }),
      ],
    );
  }
}