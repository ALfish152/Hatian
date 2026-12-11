import 'package:flutter/material.dart';

class AppColors {
  static const forest = Color(0xFF123D35);
  static const deepForest = Color(0xFF0B2D28);
  static const mint = Color(0xFFE0F3E8);
  static const lime = Color(0xFFCCF078);
  static const paper = Color(0xFFF7F7F1);
  static const ink = Color(0xFF172E2A);
  static const muted = Color(0xFF6D7D78);
  static const line = Color(0xFFE3E9E3);
  static const coral = Color(0xFFFF765F);

  // Dark palette: green-black instead of pure black, to stay on brand.
  static const nightBg = Color(0xFF0A1A17);
  static const nightCard = Color(0xFF112722);
  static const nightRaised = Color(0xFF173A32);
  static const nightLine = Color(0xFF244940);
  static const nightInk = Color(0xFFE6F0EA);
  static const nightMuted = Color(0xFF93AAA1);
  static const nightMint = Color(0xFF1D4A3E);
}

/// Colors that change between light and dark mode.
/// Use `context.hc.card`, `context.hc.muted`, etc. in screens.
@immutable
class HatianColors extends ThemeExtension<HatianColors> {
  const HatianColors({
    required this.card,
    required this.line,
    required this.muted,
    required this.mint,
    required this.onMint,
    required this.hero,
    required this.onHero,
    required this.heroAccent,
    required this.positive,
    required this.negative,
  });

  final Color card;
  final Color line;
  final Color muted;
  final Color mint;
  final Color onMint;
  final Color hero;
  final Color onHero;
  final Color heroAccent;
  final Color positive;
  final Color negative;

  static const light = HatianColors(
    card: Colors.white,
    line: AppColors.line,
    muted: AppColors.muted,
    mint: AppColors.mint,
    onMint: AppColors.forest,
    hero: AppColors.forest,
    onHero: Color(0xFFD7EADF),
    heroAccent: AppColors.lime,
    positive: Color(0xFF1F7A4D),
    negative: Color(0xFFB63D32),
  );

  static const dark = HatianColors(
    card: AppColors.nightCard,
    line: AppColors.nightLine,
    muted: AppColors.nightMuted,
    mint: AppColors.nightMint,
    onMint: AppColors.lime,
    hero: AppColors.nightRaised,
    onHero: Color(0xFFC3D9CF),
    heroAccent: AppColors.lime,
    positive: Color(0xFF7FD99B),
    negative: Color(0xFFFF8F7C),
  );

  @override
  HatianColors copyWith({
    Color? card,
    Color? line,
    Color? muted,
    Color? mint,
    Color? onMint,
    Color? hero,
    Color? onHero,
    Color? heroAccent,
    Color? positive,
    Color? negative,
  }) {
    return HatianColors(
      card: card ?? this.card,
      line: line ?? this.line,
      muted: muted ?? this.muted,
      mint: mint ?? this.mint,
      onMint: onMint ?? this.onMint,
      hero: hero ?? this.hero,
      onHero: onHero ?? this.onHero,
      heroAccent: heroAccent ?? this.heroAccent,
      positive: positive ?? this.positive,
      negative: negative ?? this.negative,
    );
  }

  @override
  HatianColors lerp(ThemeExtension<HatianColors>? other, double t) {
    if (other is! HatianColors) return this;
    return HatianColors(
      card: Color.lerp(card, other.card, t)!,
      line: Color.lerp(line, other.line, t)!,
      muted: Color.lerp(muted, other.muted, t)!,
      mint: Color.lerp(mint, other.mint, t)!,
      onMint: Color.lerp(onMint, other.onMint, t)!,
      hero: Color.lerp(hero, other.hero, t)!,
      onHero: Color.lerp(onHero, other.onHero, t)!,
      heroAccent: Color.lerp(heroAccent, other.heroAccent, t)!,
      positive: Color.lerp(positive, other.positive, t)!,
      negative: Color.lerp(negative, other.negative, t)!,
    );
  }
}

extension HatianThemeContext on BuildContext {
  HatianColors get hc =>
      Theme.of(this).extension<HatianColors>() ?? HatianColors.light;
}
/// App-wide theme choice. Changed from the Profile screen.
/// Stays light until every screen is converted, then switch to ThemeMode.system.
final ValueNotifier<ThemeMode> themeModeNotifier = ValueNotifier<ThemeMode>(
  ThemeMode.light,
);
class AppTheme {
  static ThemeData get light => _build(Brightness.light);
  static ThemeData get dark => _build(Brightness.dark);

  static ThemeData _build(Brightness brightness) {
    final isDark = brightness == Brightness.dark;
    final hc = isDark ? HatianColors.dark : HatianColors.light;
    final bg = isDark ? AppColors.nightBg : AppColors.paper;
    final ink = isDark ? AppColors.nightInk : AppColors.ink;
    final primary = isDark ? AppColors.lime : AppColors.forest;
    final onPrimary = isDark ? AppColors.deepForest : Colors.white;
    final errorColor =
    isDark ? const Color(0xFFFF8F7C) : const Color(0xFFB63D32);

    final scheme = ColorScheme.fromSeed(
      seedColor: AppColors.forest,
      brightness: brightness,
      primary: primary,
      onPrimary: onPrimary,
      secondary: AppColors.lime,
      surface: hc.card,
      onSurface: ink,
      error: errorColor,
      outline: hc.line,
    );

    final base = isDark ? ThemeData.dark() : ThemeData.light();
    final radius = BorderRadius.circular(16);

    OutlineInputBorder border(Color color, [double width = 1]) {
      return OutlineInputBorder(
        borderRadius: radius,
        borderSide: BorderSide(color: color, width: width),
      );
    }

    return ThemeData(
      useMaterial3: true,
      brightness: brightness,
      colorScheme: scheme,
      scaffoldBackgroundColor: bg,
      fontFamily: 'Roboto',
      textTheme: base.textTheme.apply(bodyColor: ink, displayColor: ink),
      extensions: [hc],
      appBarTheme: AppBarTheme(
        backgroundColor: bg,
        foregroundColor: ink,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 0,
        titleTextStyle: TextStyle(
          color: ink,
          fontSize: 20,
          fontWeight: FontWeight.w800,
          fontFamily: 'Roboto',
        ),
      ),
      cardTheme: CardThemeData(
        color: hc.card,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
          side: BorderSide(color: hc.line),
        ),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: hc.card,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
      ),
      tabBarTheme: TabBarThemeData(
        labelColor: ink,
        unselectedLabelColor: hc.muted,
        indicatorColor: primary,
        indicatorSize: TabBarIndicatorSize.tab,
        dividerColor: hc.line,
        labelStyle: const TextStyle(fontWeight: FontWeight.w800),
        unselectedLabelStyle: const TextStyle(fontWeight: FontWeight.w600),
      ),
      floatingActionButtonTheme: const FloatingActionButtonThemeData(
        backgroundColor: AppColors.lime,
        foregroundColor: AppColors.deepForest,
        elevation: 2,
        shape: StadiumBorder(),
      ),
      chipTheme: ChipThemeData(
        backgroundColor: hc.mint,
        side: BorderSide.none,
        shape: const StadiumBorder(),
        labelStyle: TextStyle(color: ink, fontWeight: FontWeight.w600),
      ),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        backgroundColor: isDark ? AppColors.nightRaised : AppColors.deepForest,
        contentTextStyle: TextStyle(
          color: isDark ? AppColors.nightInk : Colors.white,
        ),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      ),
      dividerTheme: DividerThemeData(color: hc.line, space: 1),
      segmentedButtonTheme: SegmentedButtonThemeData(
        style: ButtonStyle(
          backgroundColor: WidgetStateProperty.resolveWith((states) {
            return states.contains(WidgetState.selected) ? hc.mint : hc.card;
          }),
          foregroundColor: WidgetStateProperty.resolveWith((states) {
            return states.contains(WidgetState.selected) ? hc.onMint : ink;
          }),
          side: WidgetStatePropertyAll(BorderSide(color: hc.line)),
          shape: WidgetStatePropertyAll(
            RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
          ),
          textStyle: const WidgetStatePropertyAll(
            TextStyle(fontWeight: FontWeight.w700),
          ),
        ),
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: hc.card,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        indicatorColor: hc.mint,
        iconTheme: WidgetStateProperty.resolveWith((states) {
          final selected = states.contains(WidgetState.selected);
          return IconThemeData(color: selected ? hc.onMint : hc.muted);
        }),
        labelTextStyle: WidgetStateProperty.resolveWith((states) {
          final selected = states.contains(WidgetState.selected);
          return TextStyle(
            fontSize: 12,
            fontWeight: selected ? FontWeight.w800 : FontWeight.w600,
            color: selected ? ink : hc.muted,
          );
        }),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: bg,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 16,
          vertical: 17,
        ),
        border: border(hc.line),
        enabledBorder: border(hc.line),
        focusedBorder: border(primary, 1.6),
        errorBorder: border(errorColor),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: primary,
          foregroundColor: onPrimary,
          minimumSize: const Size.fromHeight(54),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
          textStyle: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15),
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: primary,
          foregroundColor: onPrimary,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
          textStyle: const TextStyle(fontWeight: FontWeight.w700),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(foregroundColor: primary),
      ),
    );
  }
}