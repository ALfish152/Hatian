import 'package:flutter/material.dart';

/// Which bottom-bar tab is selected: 0 = Home, 1 = Activity, 2 = Profile.
final ValueNotifier<int> mainTabNotifier = ValueNotifier<int>(0);

/// Closes any open group screens and shows the Home tab.
void goHome(BuildContext context) {
  mainTabNotifier.value = 0;
  Navigator.of(context).popUntil((route) => route.isFirst);
}