import 'package:flutter/material.dart';

import '../models/group.dart';
import '../theme/app_theme.dart';
import 'group_balance_badge.dart';

/// Card for one group: initial, name, member count, invite code and the
/// balance pills.
class GroupCard extends StatelessWidget {
  const GroupCard({
    super.key,
    required this.group,
    required this.currentUserUid,
    required this.onTap,
    this.keyPrefix = 'groups.card',
  });

  final Group group;
  final String currentUserUid;
  final VoidCallback onTap;
  final String keyPrefix;

  @override
  Widget build(BuildContext context) {
    final hc = context.hc;
    final count = group.memberIds.length;
    final initial = group.name.trim().isEmpty
        ? '?'
        : group.name.trim()[0].toUpperCase();

    return Material(
      color: hc.card,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(22),
        side: BorderSide(color: hc.line),
      ),
      child: InkWell(
        key: Key('$keyPrefix.${group.id}'),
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
                  color: hc.mint,
                  borderRadius: BorderRadius.circular(15),
                ),
                child: Text(
                  initial,
                  style: TextStyle(
                    color: hc.onMint,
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
                      style: TextStyle(color: hc.muted, fontSize: 13),
                    ),
                    GroupBalanceBadge(
                      group: group,
                      currentUserUid: currentUserUid,
                    ),
                  ],
                ),
              ),
              Icon(Icons.chevron_right_rounded, color: hc.muted),
            ],
          ),
        ),
      ),
    );
  }
}