import 'package:flutter/material.dart';

import '../models/app_user.dart';
import '../models/group.dart';
import '../services/firestore_service.dart';
import '../theme/app_theme.dart';
import '../widgets/group_card.dart';
import '../widgets/group_dialogs.dart';
import '../widgets/hatian_card.dart';
import 'group_detail_screen.dart';

/// The full list of your groups, with create and join actions.
class GroupsScreen extends StatefulWidget {
  const GroupsScreen({
    super.key,
    required this.user,
    required this.groupService,
  });

  final AppUser user;
  final GroupService groupService;

  @override
  State<GroupsScreen> createState() => _GroupsScreenState();
}

class _GroupsScreenState extends State<GroupsScreen> {
  int _streamVersion = 0;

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

  Future<void> _createGroup() async {
    final group = await showCreateGroupDialog(
      context,
      groupService: widget.groupService,
      uid: widget.user.uid,
    );
    if (group == null || !mounted) return;
    await _openGroup(group, headline: 'Group created. Share the invite code.');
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

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Groups')),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 760),
            child: StreamBuilder<List<Group>>(
              key: ValueKey(_streamVersion),
              stream: widget.groupService.watchMyGroups(widget.user.uid),
              builder: (context, snapshot) {
                return ListView(
                  padding: const EdgeInsets.fromLTRB(24, 12, 24, 36),
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: FilledButton.icon(
                            key: const Key('groupsTab.create'),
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
                            key: const Key('groupsTab.join'),
                            onPressed: _joinGroup,
                            style: OutlinedButton.styleFrom(
                              minimumSize: const Size.fromHeight(50),
                              foregroundColor: Theme.of(
                                context,
                              ).colorScheme.primary,
                              side: BorderSide(color: context.hc.line),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(16),
                              ),
                            ),
                            icon: const Icon(
                              Icons.group_add_outlined,
                              size: 19,
                            ),
                            label: const Text('Join with code'),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 22),
                    ..._content(context, snapshot),
                  ],
                );
              },
            ),
          ),
        ),
      ),
    );
  }

  List<Widget> _content(
      BuildContext context,
      AsyncSnapshot<List<Group>> snapshot,
      ) {
    final hc = context.hc;

    if (snapshot.hasError) {
      return [
        _MessageCard(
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
        _MessageCard(
          icon: Icons.groups_2_outlined,
          title: 'No groups yet',
          message:
          'Create a group for your roommates, barkada, or family, or join one with an invite code.',
        ),
      ];
    }

    return [
      Padding(
        padding: const EdgeInsets.only(bottom: 12),
        child: Text(
          '${groups.length} ${groups.length == 1 ? 'group' : 'groups'}',
          style: TextStyle(color: hc.muted, fontWeight: FontWeight.w700),
        ),
      ),
      for (final group in groups)
        Padding(
          padding: const EdgeInsets.only(bottom: 12),
          child: GroupCard(
            group: group,
            currentUserUid: widget.user.uid,
            keyPrefix: 'groupsTab.card',
            onTap: () => _openGroup(group),
          ),
        ),
    ];
  }
}

class _MessageCard extends StatelessWidget {
  const _MessageCard({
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
    return HatianCard(
      padding: const EdgeInsets.all(28),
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