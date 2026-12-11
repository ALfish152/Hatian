import 'package:flutter/material.dart';

import '../models/app_user.dart';
import '../services/auth_service.dart';
import '../services/firestore_service.dart';
import '../utils/navigation.dart';
import 'activity_screen.dart';
import 'groups_screen.dart';
import 'home_groups_screen.dart';
import 'profile_screen.dart';

/// Signed-in shell: bottom navigation with Home, Groups, Activity and Profile.
class MainShell extends StatefulWidget {
  const MainShell({
    super.key,
    required this.user,
    required this.authService,
    required this.profileService,
    required this.groupService,
  });

  final AppUser user;
  final AuthService authService;
  final ProfileService profileService;
  final GroupService groupService;

  @override
  State<MainShell> createState() => _MainShellState();
}

class _MainShellState extends State<MainShell> {
  // Tabs are built the first time they are opened, then kept alive.
  final Set<int> _visited = {0};

  @override
  void initState() {
    super.initState();
    mainTabNotifier.value = 0;
  }

  Widget _page(int index) {
    if (!_visited.contains(index)) return const SizedBox.shrink();
    switch (index) {
      case 0:
        return HomeGroupsScreen(
          user: widget.user,
          authService: widget.authService,
          profileService: widget.profileService,
          groupService: widget.groupService,
        );
      case 1:
        return GroupsScreen(
          user: widget.user,
          groupService: widget.groupService,
        );
      case 2:
        return ActivityScreen(
          user: widget.user,
          groupService: widget.groupService,
        );
      default:
        return ProfileScreen(
          user: widget.user,
          authService: widget.authService,
          firestoreService: widget.profileService,
        );
    }
  }

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<int>(
      valueListenable: mainTabNotifier,
      builder: (context, index, _) {
        _visited.add(index);
        return Scaffold(
          body: IndexedStack(
            index: index,
            children: [for (var i = 0; i < 4; i++) _page(i)],
          ),
          bottomNavigationBar: NavigationBar(
            selectedIndex: index,
            onDestinationSelected: (i) => mainTabNotifier.value = i,
            destinations: const [
              NavigationDestination(
                icon: Icon(Icons.home_outlined),
                selectedIcon: Icon(Icons.home_rounded),
                label: 'Home',
              ),
              NavigationDestination(
                icon: Icon(Icons.groups_outlined),
                selectedIcon: Icon(Icons.groups_rounded),
                label: 'Groups',
              ),
              NavigationDestination(
                icon: Icon(Icons.notifications_none_rounded),
                selectedIcon: Icon(Icons.notifications_rounded),
                label: 'Activity',
              ),
              NavigationDestination(
                icon: Icon(Icons.person_outline_rounded),
                selectedIcon: Icon(Icons.person_rounded),
                label: 'Profile',
              ),
            ],
          ),
        );
      },
    );
  }
}