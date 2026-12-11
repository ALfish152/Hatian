import 'dart:async';

import 'package:flutter/material.dart';

import '../models/app_user.dart';
import '../models/expense.dart';
import '../models/group.dart';
import '../models/settlement.dart';
import '../services/expense_service.dart';
import '../services/firestore_service.dart';
import '../theme/app_theme.dart';
import '../utils/balance_calculator.dart';
import '../widgets/hatian_card.dart';
import 'group_detail_screen.dart';

enum _Tone { neutral, positive, pending }

class _ActivityEvent {
  const _ActivityEvent({
    required this.time,
    required this.group,
    required this.icon,
    required this.tone,
    required this.title,
    required this.detail,
    this.amount,
    this.needsYou = false,
  });

  final DateTime time;
  final Group group;
  final IconData icon;
  final _Tone tone;
  final String title;
  final String detail;
  final String? amount;
  final bool needsYou;
}

/// Feed of expenses and payments across all of your groups.
class ActivityScreen extends StatefulWidget {
  const ActivityScreen({
    super.key,
    required this.user,
    required this.groupService,
    this.expenseService,
    this.embedded = false,
    this.limit,
    this.onSeeAll,
  });

  final AppUser user;
  final GroupService groupService;
  final ExpenseService? expenseService;

  /// When true, shows a short preview (no app bar) for the Home screen.
  final bool embedded;
  final int? limit;
  final VoidCallback? onSeeAll;

  @override
  State<ActivityScreen> createState() => _ActivityScreenState();
}

class _ActivityScreenState extends State<ActivityScreen> {
  ExpenseService? _service;
  StreamSubscription<List<Group>>? _groupsSub;
  final Map<String, StreamSubscription<List<Expense>>> _expenseSubs = {};
  final Map<String, StreamSubscription<List<Settlement>>> _settlementSubs = {};
  final Map<String, List<Expense>> _expenses = {};
  final Map<String, List<Settlement>> _settlements = {};
  final Map<String, UserProfile> _profiles = {};
  final Set<String> _profileGroupsRequested = {};
  List<Group> _groups = [];
  bool _loaded = false;
  Object? _error;

  @override
  void initState() {
    super.initState();
    try {
      _service = widget.expenseService ?? ExpenseService();
    } catch (_) {
      _service = null; // Firebase not available (for example in tests).
    }
    _groupsSub = widget.groupService
        .watchMyGroups(widget.user.uid)
        .listen(
      _onGroups,
      onError: (Object error) {
        if (mounted) setState(() => _error = error);
      },
    );
  }

  @override
  void dispose() {
    _groupsSub?.cancel();
    for (final sub in _expenseSubs.values) {
      sub.cancel();
    }
    for (final sub in _settlementSubs.values) {
      sub.cancel();
    }
    super.dispose();
  }

  void _refresh() {
    if (mounted) setState(() {});
  }

  void _onGroups(List<Group> groups) {
    final ids = groups.map((g) => g.id).toSet();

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

    final service = _service;
    for (final group in groups) {
      if (service != null) {
        _expenseSubs.putIfAbsent(
          group.id,
              () => service.watchGroupExpenses(group.id).listen((items) {
            _expenses[group.id] = items;
            _refresh();
          }, onError: (Object _) {}),
        );
        _settlementSubs.putIfAbsent(
          group.id,
              () => service.watchSettlements(group.id).listen((items) {
            _settlements[group.id] = items;
            _refresh();
          }, onError: (Object _) {}),
        );
      }
      _loadProfiles(group);
    }

    if (!mounted) return;
    setState(() {
      _groups = groups;
      _loaded = true;
      _error = null;
    });
  }

  Future<void> _loadProfiles(Group group) async {
    if (!_profileGroupsRequested.add(group.id)) return;
    try {
      final loaded = await widget.groupService.fetchMemberProfiles(
        group.memberIds,
      );
      if (!mounted) return;
      setState(() => _profiles.addAll(loaded));
    } catch (_) {
      // Falls back to "Someone" if a profile cannot be read.
    }
  }

  String _who(String uid, {bool start = false}) {
    if (uid == widget.user.uid) return start ? 'You' : 'you';
    return _profiles[uid]?.name ?? 'Someone';
  }

  List<_ActivityEvent> _buildEvents() {
    final me = widget.user.uid;
    final events = <_ActivityEvent>[];

    for (final group in _groups) {
      for (final e in _expenses[group.id] ?? const <Expense>[]) {
        final youPaid = e.paidByUid == me;
        final share = e.splits[me] ?? 0;
        events.add(
          _ActivityEvent(
            time: e.createdAt ?? DateTime.now(),
            group: group,
            icon: Icons.receipt_long_rounded,
            tone: _Tone.neutral,
            title: '${_who(e.paidByUid, start: true)} added ${e.title}',
            detail: youPaid
                ? 'You paid the full amount'
                : share > 0
                ? 'Your share is ${BalanceCalculator.formatCentavos(share)}'
                : 'You are not part of this split',
            amount: BalanceCalculator.formatCentavos(e.totalCentavos),
          ),
        );
      }

      for (final s in _settlements[group.id] ?? const <Settlement>[]) {
        final amount = BalanceCalculator.formatCentavos(s.amountCentavos);
        final youSent = s.fromUid == me;
        final youGot = s.toUid == me;

        if (s.isPending) {
          events.add(
            _ActivityEvent(
              time: s.createdAt ?? DateTime.now(),
              group: group,
              icon: Icons.schedule_rounded,
              tone: _Tone.pending,
              title:
              '${_who(s.fromUid, start: true)} marked a payment to ${_who(s.toUid)} as paid',
              detail: youGot
                  ? 'Open the group to confirm you received it'
                  : youSent
                  ? 'Waiting for ${_who(s.toUid)} to confirm'
                  : 'via ${s.method}',
              amount: amount,
              needsYou: youGot,
            ),
          );
        } else {
          events.add(
            _ActivityEvent(
              time: s.createdAt ?? DateTime.now(),
              group: group,
              icon: Icons.check_rounded,
              tone: _Tone.positive,
              title:
              '${_who(s.toUid, start: true)} confirmed a payment from ${_who(s.fromUid)}',
              detail: 'via ${s.method}',
              amount: amount,
            ),
          );
        }
      }
    }

    events.sort((a, b) => b.time.compareTo(a.time));
    return events.length > 60 ? events.sublist(0, 60) : events;
  }

  String _timeAgo(DateTime time) {
    final diff = DateTime.now().difference(time);
    if (diff.inMinutes < 1) return 'Just now';
    if (diff.inMinutes < 60) return '${diff.inMinutes} min ago';
    if (diff.inHours < 24) return '${diff.inHours} h ago';
    if (diff.inDays == 1) return 'Yesterday';
    if (diff.inDays < 7) return '${diff.inDays} days ago';
    const months = [
      'Jan',
      'Feb',
      'Mar',
      'Apr',
      'May',
      'Jun',
      'Jul',
      'Aug',
      'Sep',
      'Oct',
      'Nov',
      'Dec',
    ];
    return '${months[time.month - 1]} ${time.day}';
  }

  void _openGroup(Group group) {
    Navigator.of(context).push<void>(
      MaterialPageRoute<void>(
        builder: (_) => GroupDetailScreen(
          group: group,
          currentUserUid: widget.user.uid,
          groupService: widget.groupService,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (widget.embedded) return _body(context);
    return Scaffold(
      appBar: AppBar(title: const Text('Activity')),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 760),
            child: _body(context),
          ),
        ),
      ),
    );
  }

  Widget _body(BuildContext context) {
    final hc = context.hc;

    // On Home, stay quiet while loading or if something fails.
    if (widget.embedded && (_error != null || !_loaded)) {
      return const SizedBox.shrink();
    }

    if (_error != null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Text(
            'Couldn’t load your activity.\n$_error',
            textAlign: TextAlign.center,
            style: TextStyle(color: hc.muted),
          ),
        ),
      );
    }
    if (!_loaded) {
      return const Center(child: CircularProgressIndicator());
    }

    final events = _buildEvents();
    if (widget.embedded) {
      if (events.isEmpty) return const SizedBox.shrink();
      final shown = events.take(widget.limit ?? 3).toList();
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Expanded(
                child: Text(
                  'Recent activity',
                  style: TextStyle(fontWeight: FontWeight.w800, fontSize: 17),
                ),
              ),
              TextButton(
                onPressed: widget.onSeeAll,
                child: const Text('See all'),
              ),
            ],
          ),
          const SizedBox(height: 4),
          for (final event in shown)
            _EventCard(
              event: event,
              timeLabel: _timeAgo(event.time),
              onTap: () => _openGroup(event.group),
            ),
        ],
      );
    }
    if (events.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(32),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.notifications_none_rounded, size: 44, color: hc.muted),
              const SizedBox(height: 12),
              const Text(
                'Nothing yet',
                style: TextStyle(fontWeight: FontWeight.w800, fontSize: 17),
              ),
              const SizedBox(height: 4),
              Text(
                'Expenses and payments from your groups will show up here.',
                textAlign: TextAlign.center,
                style: TextStyle(color: hc.muted),
              ),
            ],
          ),
        ),
      );
    }

    return ListView.builder(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
      itemCount: events.length,
      itemBuilder: (context, index) {
        final event = events[index];
        return _EventCard(
          event: event,
          timeLabel: _timeAgo(event.time),
          onTap: () => _openGroup(event.group),
        );
      },
    );
  }
}

class _EventCard extends StatelessWidget {
  const _EventCard({
    required this.event,
    required this.timeLabel,
    required this.onTap,
  });

  final _ActivityEvent event;
  final String timeLabel;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final hc = context.hc;
    final Color foreground;
    final Color background;
    switch (event.tone) {
      case _Tone.positive:
        foreground = hc.positive;
        background = hc.positive.withValues(alpha: .14);
      case _Tone.pending:
        foreground = hatianPendingColor(context);
        background = foreground.withValues(alpha: .14);
      case _Tone.neutral:
        foreground = hc.onMint;
        background = hc.mint;
    }

    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: HatianCard(
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: 44,
              height: 44,
              decoration: BoxDecoration(
                color: background,
                borderRadius: BorderRadius.circular(14),
              ),
              child: Icon(event.icon, color: foreground),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    event.title,
                    style: const TextStyle(fontWeight: FontWeight.w700),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    event.detail,
                    style: TextStyle(color: hc.muted, fontSize: 13),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    '${event.group.name} • $timeLabel',
                    style: TextStyle(color: hc.muted, fontSize: 12),
                  ),
                  if (event.needsYou) ...[
                    const SizedBox(height: 8),
                    HatianPill(
                      label: 'Needs you',
                      color: hatianPendingColor(context),
                    ),
                  ],
                ],
              ),
            ),
            if (event.amount != null) ...[
              const SizedBox(width: 8),
              Text(
                event.amount!,
                style: const TextStyle(
                  fontWeight: FontWeight.w800,
                  fontSize: 15,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}