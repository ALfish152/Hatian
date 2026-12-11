import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../models/app_user.dart';
import '../models/group.dart';
import '../services/app_failure.dart';
import '../services/firestore_service.dart';
import '../theme/app_theme.dart';

// -----------------------------------------------------------------------------
// Entry points used by HomeGroupsScreen
// -----------------------------------------------------------------------------

/// Asks for a group name and creates the group. Returns it, or null if the
/// person cancelled.
Future<Group?> showCreateGroupDialog(
  BuildContext context, {
  required GroupService groupService,
  required String uid,
}) {
  return showModalBottomSheet<Group>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (_) => _CreateGroupSheet(groupService: groupService, uid: uid),
  );
}

/// Asks for an invite code and joins that group. Returns it, or null if the
/// person cancelled.
Future<Group?> showJoinGroupDialog(
  BuildContext context, {
  required GroupService groupService,
  required String uid,
}) {
  return showModalBottomSheet<Group>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (_) => _JoinGroupSheet(groupService: groupService, uid: uid),
  );
}

/// Shows a group's invite code and live member list.
Future<void> showGroupInfoSheet(
  BuildContext context, {
  required Group group,
  required GroupService groupService,
  required String currentUid,
  String? headline,
}) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (_) => _SheetShell(
      child: Flexible(
        child: SingleChildScrollView(
          child: StreamBuilder<Group?>(
            stream: groupService.watchGroup(group.id),
            initialData: group,
            builder: (context, snapshot) {
              // If the live stream errors we keep showing the last good group.
              final live = snapshot.data ?? group;
              final count = live.memberIds.length;
              return Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    live.name,
                    style: Theme.of(context).textTheme.titleLarge?.copyWith(
                      fontWeight: FontWeight.w800,
                      letterSpacing: -.3,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    headline ??
                        '$count ${count == 1 ? 'member' : 'members'} in this group',
                    style: TextStyle(color: context.hc.muted, height: 1.4),
                  ),
                  const SizedBox(height: 20),
                  InviteCodeCard(code: live.inviteCode),
                  const SizedBox(height: 24),
                  const _SectionLabel('MEMBERS'),
                  const SizedBox(height: 6),
                  GroupMembersList(
                    group: live,
                    groupService: groupService,
                    currentUid: currentUid,
                  ),
                ],
              );
            },
          ),
        ),
      ),
    ),
  );
}

// -----------------------------------------------------------------------------
// Shared sheet pieces
// -----------------------------------------------------------------------------

class _SheetShell extends StatelessWidget {
  const _SheetShell({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: Container(
        padding: const EdgeInsets.fromLTRB(24, 13, 24, 28),
        decoration: BoxDecoration(
          color: context.hc.card,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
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
                    color: context.hc.line,
                    borderRadius: BorderRadius.circular(4),
                  ),
                ),
              ),
              const SizedBox(height: 23),
              child,
            ],
          ),
        ),
      ),
    );
  }
}

class _SectionLabel extends StatelessWidget {
  const _SectionLabel(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    return Text(
      text,
      style: Theme.of(context).textTheme.labelSmall?.copyWith(
        color: context.hc.muted,
        letterSpacing: 1.3,
        fontWeight: FontWeight.w800,
      ),
    );
  }
}

class _SubmitChild extends StatelessWidget {
  const _SubmitChild({required this.busy, required this.label});

  final bool busy;
  final String label;

  @override
  Widget build(BuildContext context) {
    if (!busy) return Text(label);
    return SizedBox.square(
      dimension: 20,
      child: CircularProgressIndicator(
        strokeWidth: 2.4,
        color: Theme.of(context).colorScheme.onPrimary,
      ),
    );
  }
}

// -----------------------------------------------------------------------------
// Create group
// -----------------------------------------------------------------------------

class _CreateGroupSheet extends StatefulWidget {
  const _CreateGroupSheet({required this.groupService, required this.uid});

  final GroupService groupService;
  final String uid;

  @override
  State<_CreateGroupSheet> createState() => _CreateGroupSheetState();
}

class _CreateGroupSheetState extends State<_CreateGroupSheet> {
  final _controller = TextEditingController();
  bool _busy = false;
  String? _error;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final name = _controller.text.trim();
    if (name.length < 2) {
      setState(() => _error = 'Give your group a name (at least 2 characters).');
      return;
    }
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final group = await widget.groupService.createGroup(
        name: name,
        uid: widget.uid,
      );
      if (mounted) Navigator.pop(context, group);
    } on AppFailure catch (error) {
      if (mounted) {
        setState(() {
          _busy = false;
          _error = error.message;
        });
      }
    } catch (_) {
      if (mounted) {
        setState(() {
          _busy = false;
          _error = 'Something went wrong. Please try again.';
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return _SheetShell(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            'Name your group',
            style: Theme.of(context).textTheme.titleLarge?.copyWith(
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'Roommates, barkada, classmates, family — you will get an invite code to share.',
            style: TextStyle(color: context.hc.muted, height: 1.4),
          ),
          const SizedBox(height: 18),
          TextField(
            key: const Key('groups.nameInput'),
            controller: _controller,
            autofocus: true,
            enabled: !_busy,
            maxLength: 40,
            textCapitalization: TextCapitalization.words,
            textInputAction: TextInputAction.done,
            onSubmitted: (_) => _busy ? null : _submit(),
            decoration: InputDecoration(
              hintText: 'e.g. Boarding house, Baguio trip',
              errorText: _error,
            ),
          ),
          const SizedBox(height: 10),
          FilledButton(
            key: const Key('groups.createSubmit'),
            onPressed: _busy ? null : _submit,
            child: _SubmitChild(busy: _busy, label: 'Create group'),
          ),
          TextButton(
            onPressed: _busy ? null : () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
        ],
      ),
    );
  }
}

// -----------------------------------------------------------------------------
// Join group
// -----------------------------------------------------------------------------

class _UpperCaseFormatter extends TextInputFormatter {
  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) => newValue.copyWith(text: newValue.text.toUpperCase());
}

class _JoinGroupSheet extends StatefulWidget {
  const _JoinGroupSheet({required this.groupService, required this.uid});

  final GroupService groupService;
  final String uid;

  @override
  State<_JoinGroupSheet> createState() => _JoinGroupSheetState();
}

class _JoinGroupSheetState extends State<_JoinGroupSheet> {
  final _controller = TextEditingController();
  bool _busy = false;
  String? _error;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final code = normalizeInviteCode(_controller.text);
    if (!isValidInviteCode(code)) {
      setState(() => _error = 'Enter the 6-character code from your group.');
      return;
    }
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final group = await widget.groupService.joinGroup(
        inviteCode: code,
        uid: widget.uid,
      );
      if (mounted) Navigator.pop(context, group);
    } on AppFailure catch (error) {
      if (mounted) {
        setState(() {
          _busy = false;
          _error = error.message;
        });
      }
    } catch (_) {
      if (mounted) {
        setState(() {
          _busy = false;
          _error = 'Something went wrong. Please try again.';
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return _SheetShell(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            'Join with an invite code',
            style: Theme.of(context).textTheme.titleLarge?.copyWith(
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'Ask a group member for their 6-character code.',
            style: TextStyle(color: context.hc.muted, height: 1.4),
          ),
          const SizedBox(height: 18),
          TextField(
            key: const Key('groups.codeInput'),
            controller: _controller,
            autofocus: true,
            enabled: !_busy,
            maxLength: inviteCodeLength,
            textAlign: TextAlign.center,
            textCapitalization: TextCapitalization.characters,
            textInputAction: TextInputAction.done,
            inputFormatters: [
              FilteringTextInputFormatter.allow(RegExp('[a-zA-Z0-9]')),
              _UpperCaseFormatter(),
            ],
            style: const TextStyle(
              fontSize: 24,
              fontWeight: FontWeight.w800,
              letterSpacing: 6,
            ),
            onSubmitted: (_) => _busy ? null : _submit(),
            decoration: InputDecoration(hintText: 'ABC123', errorText: _error),
          ),
          const SizedBox(height: 10),
          FilledButton(
            key: const Key('groups.joinSubmit'),
            onPressed: _busy ? null : _submit,
            child: _SubmitChild(busy: _busy, label: 'Join group'),
          ),
          TextButton(
            onPressed: _busy ? null : () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
        ],
      ),
    );
  }
}

// -----------------------------------------------------------------------------
// Invite code card
// -----------------------------------------------------------------------------

/// Large invite code with a copy button. Member 3 can reuse it on the
/// group detail screen.
class InviteCodeCard extends StatefulWidget {
  const InviteCodeCard({required this.code, super.key});

  final String code;

  @override
  State<InviteCodeCard> createState() => _InviteCodeCardState();
}

class _InviteCodeCardState extends State<InviteCodeCard> {
  bool _copied = false;

  Future<void> _copy() async {
    await Clipboard.setData(ClipboardData(text: widget.code));
    if (!mounted) return;
    setState(() => _copied = true);
    await Future<void>.delayed(const Duration(seconds: 2));
    if (mounted) setState(() => _copied = false);
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(20, 16, 12, 16),
      decoration: BoxDecoration(
        color: context.hc.mint,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Invite code',
                  style: TextStyle(color: context.hc.muted, fontSize: 12),
                ),
                const SizedBox(height: 4),
                Text(
                  widget.code,
                  key: const Key('groups.inviteCode'),
                  style: TextStyle(
                    color: context.hc.onMint,
                    fontSize: 30,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 6,
                  ),
                ),
              ],
            ),
          ),
          TextButton.icon(
            key: const Key('groups.copyCode'),
            onPressed: _copy,
            icon: Icon(
              _copied ? Icons.check_rounded : Icons.copy_rounded,
              size: 18,
            ),
            label: Text(_copied ? 'Copied' : 'Copy'),
          ),
        ],
      ),
    );
  }
}

// -----------------------------------------------------------------------------
// Members list
// -----------------------------------------------------------------------------

/// Shows who is in a group (name, payment note, owner badge).
///
/// Member 3: drop this into the group detail screen:
/// `GroupMembersList(group: group, groupService: groupService, currentUid: uid)`
class GroupMembersList extends StatefulWidget {
  const GroupMembersList({
    required this.group,
    required this.groupService,
    required this.currentUid,
    super.key,
  });

  final Group group;
  final GroupService groupService;
  final String currentUid;

  @override
  State<GroupMembersList> createState() => _GroupMembersListState();
}

class _GroupMembersListState extends State<GroupMembersList> {
  late Future<Map<String, UserProfile>> _profiles;

  @override
  void initState() {
    super.initState();
    _profiles = _load();
  }

  @override
  void didUpdateWidget(covariant GroupMembersList oldWidget) {
    super.didUpdateWidget(oldWidget);
    // Reload only when someone joins, not on every rebuild.
    if (oldWidget.group.memberIds.join(',') !=
        widget.group.memberIds.join(',')) {
      _profiles = _load();
    }
  }

  Future<Map<String, UserProfile>> _load() =>
      widget.groupService.fetchMemberProfiles(widget.group.memberIds);

  void _retry() => setState(() => _profiles = _load());

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<Map<String, UserProfile>>(
      future: _profiles,
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return Padding(
            padding: const EdgeInsets.symmetric(vertical: 12),
            child: Row(
              children: [
                const Expanded(child: Text('Couldn’t load the member list.')),
                TextButton(onPressed: _retry, child: const Text('Retry')),
              ],
            ),
          );
        }
        if (snapshot.connectionState != ConnectionState.done) {
          return const Padding(
            padding: EdgeInsets.symmetric(vertical: 20),
            child: Center(child: CircularProgressIndicator()),
          );
        }
        final profiles = snapshot.data ?? const <String, UserProfile>{};
        return Column(
          children: [
            for (final uid in widget.group.memberIds)
              _MemberTile(
                profile: profiles[uid],
                isYou: uid == widget.currentUid,
                isOwner: uid == widget.group.createdBy,
              ),
          ],
        );
      },
    );
  }
}

class _MemberTile extends StatelessWidget {
  const _MemberTile({
    required this.profile,
    required this.isYou,
    required this.isOwner,
  });

  final UserProfile? profile;
  final bool isYou;
  final bool isOwner;

  @override
  Widget build(BuildContext context) {
    final name = (profile?.name.trim().isNotEmpty ?? false)
        ? profile!.name.trim()
        : 'Hatian member';
    final note = profile?.paymentNote.trim() ?? '';
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        children: [
          Container(
            width: 42,
            height: 42,
            alignment: Alignment.center,
            decoration: const BoxDecoration(
              color: AppColors.lime,
              shape: BoxShape.circle,
            ),
            child: Text(
              name[0].toUpperCase(),
              style: const TextStyle(
                color: AppColors.deepForest,
                fontWeight: FontWeight.w800,
                fontSize: 17,
              ),
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  isYou ? '$name (You)' : name,
                  style: const TextStyle(fontWeight: FontWeight.w700),
                ),
                if (note.isNotEmpty)
                  Padding(
                    padding: const EdgeInsets.only(top: 2),
                    child: Text(
                      note,
                      style: TextStyle(
                        color: context.hc.muted,
                        fontSize: 13,
                      ),
                    ),
                  ),
              ],
            ),
          ),
          if (isOwner)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
              decoration: BoxDecoration(
                color: context.hc.mint,
                borderRadius: BorderRadius.circular(30),
              ),
              child: Text(
                'Owner',
                style: TextStyle(
                  color: context.hc.onMint,
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
        ],
      ),
    );
  }
}
