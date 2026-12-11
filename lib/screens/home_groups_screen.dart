import 'package:flutter/material.dart';
import 'group_detail_screen.dart';
import '../models/app_user.dart';
import '../models/group.dart';
import '../services/auth_service.dart';
import '../services/firestore_service.dart';
import '../theme/app_theme.dart';
import '../widgets/group_balance_badge.dart';
import '../widgets/group_dialogs.dart';
import '../widgets/overall_balance_card.dart';
import '../widgets/hatian_mark.dart';
import 'profile_screen.dart';
import '../utils/navigation.dart';
import '../widgets/hatian_card.dart';
import 'activity_screen.dart';
import 'add_expense_screen.dart';

/// "My Groups" home: joined groups, create a group, join with an invite code.
class HomeGroupsScreen extends StatefulWidget {
  const HomeGroupsScreen({
    required this.user,
    required this.authService,
    required this.profileService,
    required this.groupService,
    super.key,
  });

  final AppUser user;
  final AuthService authService;
  final ProfileService profileService;
  final GroupService groupService;

  @override
  State<HomeGroupsScreen> createState() => _HomeGroupsScreenState();
}

class _HomeGroupsScreenState extends State<HomeGroupsScreen> {
  int _streamVersion = 0;

  void _openProfile() {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => ProfileScreen(
          user: widget.user,
          authService: widget.authService,
          firestoreService: widget.profileService,
        ),
      ),
    );
  }

  Future<void> _createGroup() async {
    final group = await showCreateGroupDialog(
      context,
      groupService: widget.groupService,
      uid: widget.user.uid,
    );
    if (group == null || !mounted) return;
    await _openGroup(group, headline: 'Group created. Share the code below.');
  }

  Future<void> _joinGroup() async {
    final group = await showJoinGroupDialog(
      context,
      groupService: widget.groupService,
      uid: widget.user.uid,
    );
    if (group == null || !mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text('You joined ${group.name}.')));
  }

  Future<void> _openGroup(Group group, {String? headline}) async {
    if (headline != null && mounted) {
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(content: Text(headline)));
    }
    await Navigator.of(context).push<void>(
      MaterialPageRoute<void>(
        builder: (_) => GroupDetailScreen(
          group: group,
          currentUserUid: widget.user.uid,
          groupService: widget.groupService,
        ),
      ),
    );
  }

  Future<Group?> _pickGroup(List<Group> groups) {
    return showModalBottomSheet<Group>(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (sheetContext) {
        final hc = sheetContext.hc;
        return Container(
          padding: const EdgeInsets.fromLTRB(24, 13, 24, 20),
          decoration: BoxDecoration(
            color: hc.card,
            borderRadius: const BorderRadius.vertical(
              top: Radius.circular(28),
            ),
          ),
          child: SafeArea(
            top: false,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Center(
                  child: Container(
                    width: 42,
                    height: 4,
                    decoration: BoxDecoration(
                      color: hc.line,
                      borderRadius: BorderRadius.circular(4),
                    ),
                  ),
                ),
                const SizedBox(height: 20),
                const Text(
                  'Add an expense to…',
                  style: TextStyle(fontWeight: FontWeight.w800, fontSize: 18),
                ),
                const SizedBox(height: 8),
                Flexible(
                  child: ListView(
                    shrinkWrap: true,
                    children: [
                      for (final group in groups)
                        ListTile(
                          contentPadding: EdgeInsets.zero,
                          leading: HatianAvatar(name: group.name),
                          title: Text(
                            group.name,
                            style: const TextStyle(fontWeight: FontWeight.w700),
                          ),
                          subtitle: Text(
                            '${group.memberIds.length} ${group.memberIds.length == 1 ? 'member' : 'members'}',
                            style: TextStyle(color: hc.muted),
                          ),
                          trailing: Icon(
                            Icons.chevron_right_rounded,
                            color: hc.muted,
                          ),
                          onTap: () => Navigator.pop(sheetContext, group),
                        ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Future<void> _addExpense(List<Group> groups) async {
    final Group? picked = groups.length == 1
        ? groups.first
        : await _pickGroup(groups);
    if (picked == null || !mounted) return;

    var profiles = <String, UserProfile>{};
    try {
      profiles = await widget.groupService.fetchMemberProfiles(
        picked.memberIds,
      );
    } catch (_) {
      // The form falls back to generic names if profiles can't be read.
    }
    if (!mounted) return;

    await Navigator.of(context).push<void>(
      MaterialPageRoute<void>(
        builder: (_) => AddExpenseScreen(
          group: picked,
          currentUserUid: widget.user.uid,
          memberProfiles: profiles,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final name = widget.user.name.trim();
    final initial = name.isEmpty ? '?' : name[0].toUpperCase();
    final firstName = name.isEmpty ? 'there' : name.split(RegExp(r'\s+')).first;

    return Scaffold(
      appBar: AppBar(
        title: const Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            HatianMark(size: 32),
            SizedBox(width: 10),
            Text('Hatian', style: TextStyle(fontWeight: FontWeight.w800)),
          ],
        ),
        actions: [
          IconButton(
            key: const Key('groups.profile'),
            tooltip: 'Your profile',
            onPressed: _openProfile,
            icon: CircleAvatar(
              radius: 16,
              backgroundColor: AppColors.lime,
              child: Text(
                initial,
                style: const TextStyle(
                  color: AppColors.deepForest,
                  fontWeight: FontWeight.w800,
                  fontSize: 14,
                ),
              ),
            ),
          ),
          const SizedBox(width: 8),
        ],
      ),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 760),
            child: StreamBuilder<List<Group>>(
              key: ValueKey(_streamVersion),
              stream: widget.groupService.watchMyGroups(widget.user.uid),
              builder: (context, snapshot) {
                return ListView(
                  padding: const EdgeInsets.fromLTRB(24, 20, 24, 36),
                  children: [
                    Text(
                      'HOME',
                      style: Theme.of(context).textTheme.labelSmall?.copyWith(
                        color: context.hc.muted,
                        letterSpacing: 1.3,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'Hi, $firstName.',
                      style: Theme.of(context).textTheme.headlineSmall
                          ?.copyWith(
                        fontWeight: FontWeight.w800,
                        letterSpacing: -.4,
                      ),
                    ),
                    const SizedBox(height: 18),
                    if (snapshot.hasData && snapshot.data!.isNotEmpty) ...[
                      OverallBalanceCard(
                        groups: snapshot.data!,
                        currentUserUid: widget.user.uid,
                        onOpenGroup: (group) => _openGroup(group),
                      ),
                      const SizedBox(height: 18),
                    ],
                    Row(
                      children: [
                        Expanded(
                          child: FilledButton.icon(
                            key: const Key('groups.create'),
                            onPressed: _createGroup,
                            style: FilledButton.styleFrom(
                              minimumSize: const Size.fromHeight(50),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(16),
                              ),
                            ),
                            icon: const Icon(Icons.add_rounded, size: 20),
                            label: const Text('New group'),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: OutlinedButton.icon(
                            key: const Key('groups.join'),
                            onPressed: _joinGroup,
                            style: OutlinedButton.styleFrom(
                              minimumSize: const Size.fromHeight(50),
                              foregroundColor: Theme.of(context).colorScheme.primary,
                              side: BorderSide(color: context.hc.line),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(16),
                              ),
                            ),
                            icon: const Icon(Icons.group_add_outlined, size: 19),
                            label: const Text('Join with code'),
                          ),
                        ),
                      ],
                    ),
                    if (snapshot.hasData && snapshot.data!.isNotEmpty) ...[
                      const SizedBox(height: 12),
                      FilledButton.icon(
                        key: const Key('groups.addExpense'),
                        onPressed: () => _addExpense(snapshot.data!),
                        style: FilledButton.styleFrom(
                          backgroundColor: context.hc.mint,
                          foregroundColor: context.hc.onMint,
                          minimumSize: const Size.fromHeight(50),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(16),
                          ),
                        ),
                        icon: const Icon(Icons.receipt_long_rounded, size: 20),
                        label: const Text('Add expense'),
                      ),
                    ],
                    const SizedBox(height: 22),
                    ..._content(snapshot),
                    if (snapshot.hasData && snapshot.data!.isNotEmpty) ...[
                      const SizedBox(height: 12),
                      ActivityScreen(
                        user: widget.user,
                        groupService: widget.groupService,
                        embedded: true,
                        limit: 3,
                        onSeeAll: () => mainTabNotifier.value = 2,
                      ),
                    ],
                  ],
                );
              },
            ),
          ),
        ),
      ),
    );
  }

  List<Widget> _content(AsyncSnapshot<List<Group>> snapshot) {
    if (snapshot.hasError) {
      return [
        _StateCard(
          icon: Icons.cloud_off_rounded,
          title: 'Couldn’t load your groups',
          message: snapshot.error.toString(),
          actionLabel: 'Try again',
          onAction: () => setState(() => _streamVersion++),
        ),
      ];
    }
    if (!snapshot.hasData) {
      return const [
        Padding(
          padding: EdgeInsets.symmetric(vertical: 40),
          child: Center(child: CircularProgressIndicator()),
        ),
      ];
    }
    final groups = snapshot.data!;
    if (groups.isEmpty) {
      return const [
        _StateCard(
          icon: Icons.groups_2_outlined,
          title: 'No groups yet',
          message:
          'Create a group for your roommates, barkada, or family, or join one with an invite code.',
        ),
      ];
    }
        return [
      Row(
        children: [
          const Expanded(
            child: Text(
              'Your groups',
              style: TextStyle(fontWeight: FontWeight.w800, fontSize: 17),
            ),
          ),
          TextButton(
            onPressed: () => mainTabNotifier.value = 1,
            child: Text(groups.length > 3 ? 'See all ${groups.length}' : 'See all'),
          ),
        ],
      ),
      const SizedBox(height: 4),
      for (final group in groups.take(3)) ...[
        _GroupCard(
          group: group,
          currentUserUid: widget.user.uid,
          onTap: () => _openGroup(group),
        ),
        const SizedBox(height: 12),
      ],
    ];
  }
}

class _GroupCard extends StatelessWidget {
  const _GroupCard({
    required this.group,
    required this.currentUserUid,
    required this.onTap,
  });

  final Group group;
  final String currentUserUid;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final count = group.memberIds.length;
    final initial = group.name.trim().isEmpty
        ? '?'
        : group.name.trim()[0].toUpperCase();
    return Material(
      color: context.hc.card,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(22),
        side: BorderSide(color: context.hc.line),
      ),
      child: InkWell(
        key: Key('groups.card.${group.id}'),
        borderRadius: BorderRadius.circular(22),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(18),
          child: Row(
            children: [
              Container(
                width: 48,
                height: 48,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: context.hc.mint,
                  borderRadius: BorderRadius.circular(15),
                ),
                child: Text(
                  initial,
                  style: TextStyle(
                    color: context.hc.onMint,
                    fontSize: 19,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      group.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontWeight: FontWeight.w800,
                        fontSize: 16,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '$count ${count == 1 ? 'member' : 'members'}  ·  Code ${group.inviteCode}',
                      style: TextStyle(
                        color: context.hc.muted,
                        fontSize: 13,
                      ),
                    ),
                    GroupBalanceBadge(
                      group: group,
                      currentUserUid: currentUserUid,
                    ),
                  ],
                ),
              ),
              Icon(Icons.chevron_right_rounded, color: context.hc.muted),
            ],
          ),
        ),
      ),
    );
  }
}

class _StateCard extends StatelessWidget {
  const _StateCard({
    required this.icon,
    required this.title,
    required this.message,
    this.actionLabel,
    this.onAction,
  });

  final IconData icon;
  final String title;
  final String message;
  final String? actionLabel;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(28),
      decoration: BoxDecoration(
        color: context.hc.card,
        borderRadius: BorderRadius.circular(26),
        border: Border.all(color: context.hc.line),
      ),
      child: Column(
        children: [
          Icon(icon, size: 38, color: context.hc.onMint),
          const SizedBox(height: 16),
          Text(title, style: Theme.of(context).textTheme.titleLarge),
          const SizedBox(height: 8),
          Text(message, textAlign: TextAlign.center),
          if (onAction != null && actionLabel != null) ...[
            const SizedBox(height: 18),
            FilledButton(onPressed: onAction, child: Text(actionLabel!)),
          ],
        ],
      ),
    );
  }
}