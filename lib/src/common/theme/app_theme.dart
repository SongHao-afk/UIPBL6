import 'package:flutter/material.dart';

/// How worrying a result is; one colour per tone across the app.
enum RiskTone { danger, caution, safe }

abstract final class AppTheme {
  static const mint = Color(0xFF5EEAD4);
  static const danger = Color(0xFFFF7E89);
  static const safe = Color(0xFF60DBB1);
  static const caution = Color(0xFFE7AD5D);

  static Color tone(BuildContext context, RiskTone tone) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    return switch (tone) {
      RiskTone.danger => dark ? danger : const Color(0xFFB32742),
      RiskTone.caution => dark ? caution : const Color(0xFF8A5A00),
      RiskTone.safe => dark ? safe : const Color(0xFF006A51),
    };
  }

  static ThemeData get dark => _build(Brightness.dark);
  static ThemeData get light => _build(Brightness.light);
  static ThemeData _build(Brightness brightness) {
    final dark = brightness == Brightness.dark;
    final scheme =
        ColorScheme.fromSeed(
          seedColor: const Color(0xFF0D9488),
          brightness: brightness,
        ).copyWith(
          primary: dark ? mint : const Color(0xFF087F75),
          surface: dark ? const Color(0xFF142536) : Colors.white,
          onSurfaceVariant: dark
              ? const Color(0xFFA4B4C4)
              : const Color(0xFF526572),
          error: dark ? danger : const Color(0xFFB32742),
        );
    return ThemeData(
      useMaterial3: true,
      colorScheme: scheme,
      brightness: brightness,
      scaffoldBackgroundColor: dark
          ? const Color(0xFF0B1622)
          : const Color(0xFFF0F5F8),
      appBarTheme: const AppBarTheme(
        backgroundColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 0,
      ),
      textTheme:
          Typography.material2021(
            platform: TargetPlatform.android,
            colorScheme: scheme,
          ).black.apply(
            bodyColor: scheme.onSurface,
            displayColor: scheme.onSurface,
          ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: dark ? const Color(0xFF0D1C2A) : const Color(0xFFF0F5F8),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: BorderSide.none,
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: BorderSide(
            color: scheme.outlineVariant.withValues(alpha: .35),
          ),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: BorderSide(color: scheme.primary),
        ),
        contentPadding: const EdgeInsets.all(18),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          minimumSize: const Size(48, 54),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          minimumSize: const Size(48, 48),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
        ),
      ),
      navigationBarTheme: NavigationBarThemeData(
        height: 72,
        backgroundColor: scheme.surface,
        elevation: 0,
        surfaceTintColor: Colors.transparent,
        indicatorColor: scheme.primary.withValues(alpha: .12),
        labelTextStyle: WidgetStateProperty.resolveWith(
          (states) => TextStyle(
            fontSize: 11,
            fontWeight: states.contains(WidgetState.selected)
                ? FontWeight.w700
                : FontWeight.w500,
            color: states.contains(WidgetState.selected)
                ? scheme.primary
                : scheme.onSurfaceVariant,
          ),
        ),
      ),
      dividerTheme: DividerThemeData(
        color: scheme.outlineVariant.withValues(alpha: .3),
      ),
    );
  }
}
