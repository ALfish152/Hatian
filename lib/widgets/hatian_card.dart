import 'package:flutter/material.dart';

import '../theme/app_theme.dart';

/// Rounded surface used for list rows. Adapts to light and dark mode.
class HatianCard extends StatelessWidget {
  const HatianCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(16),
    this.margin = const EdgeInsets.only(bottom: 10),
  });

  final Widget child;
  final EdgeInsetsGeometry padding;
  final EdgeInsetsGeometry margin;

  @override
  Widget build(BuildContext context) {
    final hc = context.hc;
    return Container(
      margin: margin,
      padding: padding,
      decoration: BoxDecoration(
        color: hc.card,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: hc.line),
      ),
      child: child,
    );
  }
}

/// Rounded-square initial, matching the group cards on the home screen.
class HatianAvatar extends StatelessWidget {
  const HatianAvatar({super.key, required this.name, this.size = 42});

  final String name;
  final double size;

  @override
  Widget build(BuildContext context) {
    final hc = context.hc;
    final trimmed = name.trim();
    final initial = trimmed.isEmpty ? '?' : trimmed[0].toUpperCase();
    return Container(
      width: size,
      height: size,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: hc.mint,
        borderRadius: BorderRadius.circular(size * .36),
      ),
      child: Text(
        initial,
        style: TextStyle(
          color: hc.onMint,
          fontWeight: FontWeight.w800,
          fontSize: size * .42,
        ),
      ),
    );
  }
}

/// Small status label, like "Pending", "Settled" or "Owner".
class HatianPill extends StatelessWidget {
  const HatianPill({super.key, required this.label, required this.color});

  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: color.withValues(alpha: .14),
        borderRadius: BorderRadius.circular(99),
      ),
      child: Text(
        label,
        style: TextStyle(
          color: color,
          fontWeight: FontWeight.w700,
          fontSize: 12,
        ),
      ),
    );
  }
}

Color hatianPendingColor(BuildContext context) {
  return Theme.of(context).brightness == Brightness.dark
      ? const Color(0xFFFFC266)
      : const Color(0xFFB26A00);
}