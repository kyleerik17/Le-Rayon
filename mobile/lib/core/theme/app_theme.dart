import 'package:flutter/material.dart';

import 'design_tokens.dart';

class StockPalette {
  const StockPalette({
    required this.accent,
    required this.accentSoft,
    required this.roleLabel,
  });
  final Color accent;
  final Color accentSoft;
  final String roleLabel;

  static StockPalette forRole(String? role) => switch (role) {
    'owner' => const StockPalette(
      accent: StockColors.brandLavender,
      accentSoft: StockColors.lavenderSoft,
      roleLabel: 'Propriétaire',
    ),
    'manager' => const StockPalette(
      accent: StockColors.brandLavender,
      accentSoft: StockColors.lavenderSoft,
      roleLabel: 'Gérant',
    ),
    'stock' => const StockPalette(
      accent: StockColors.brandLavender,
      accentSoft: StockColors.lavenderSoft,
      roleLabel: 'Gestion stock',
    ),
    _ => const StockPalette(
      accent: StockColors.brandLavender,
      accentSoft: StockColors.lavenderSoft,
      roleLabel: 'Caissier',
    ),
  };
}

abstract final class StockColors {
  static const ink = Color(0xFF292936);
  static const inkSoft = Color(0xFF474755);
  static const muted = Color(0xFF777887);
  static const paper = Color(0xFFF7F7FA);
  static const white = Color(0xFFFFFFFF);
  static const line = Color(0xFFE8E8EF);
  static const cardMuted = Color(0xFFF0F0F5);
  static const success = Color(0xFF378B77);
  static const warning = Color(0xFFB97236);
  static const error = Color(0xFFC44F61);
  static const info = Color(0xFF5578B9);
  static const accent = Color(0xFFB9B8F0);
  static const lavender = Color(0xFFB9B8F0);
  static const brandLavender = Color(0xFF716FB7);
  static const lavenderSoft = Color(0xFFE9E8FA);
  static const cardPink = Color(0xFFF1C7CB);
  static const cardPeach = Color(0xFFF8DEC7);
  static const cardLavender = Color(0xFFD8D7F7);
  static const cardMint = Color(0xFFC8E8E2);
  static const cardCoral = Color(0xFFF29A9E);
  static const cardBlue = Color(0xFFD7E2F7);
}

ThemeData buildStockTheme(StockPalette palette) {
  final scheme = ColorScheme.fromSeed(
    seedColor: StockColors.lavender,
    brightness: Brightness.light,
    surface: StockColors.white,
    primary: palette.accent,
    onPrimary: StockColors.white,
    onSurface: StockColors.ink,
    outline: StockColors.line,
  );
  return ThemeData(
    useMaterial3: true,
    colorScheme: scheme,
    scaffoldBackgroundColor: StockColors.paper,
    fontFamily: 'PlusJakartaSans',
    textTheme: const TextTheme(
      headlineLarge: TextStyle(
        fontSize: 34,
        fontWeight: FontWeight.w700,
        height: 1.04,
        letterSpacing: -1.2,
        color: StockColors.ink,
      ),
      headlineMedium: TextStyle(
        fontSize: 27,
        fontWeight: FontWeight.w700,
        height: 1.1,
        letterSpacing: -.7,
        color: StockColors.ink,
      ),
      titleLarge: TextStyle(
        fontSize: 19,
        fontWeight: FontWeight.w800,
        letterSpacing: -.35,
        color: StockColors.ink,
      ),
      bodyMedium: TextStyle(fontSize: 14, height: 1.45, color: StockColors.ink),
      bodySmall: TextStyle(fontSize: 12, height: 1.4, color: StockColors.muted),
    ),
    appBarTheme: AppBarTheme(
      backgroundColor: StockColors.paper,
      foregroundColor: StockColors.ink,
      elevation: StockTokens.elevation0,
      centerTitle: false,
      surfaceTintColor: Colors.transparent,
      titleTextStyle: const TextStyle(
        fontSize: StockTokens.fontSize20,
        fontWeight: StockTokens.weight800,
        letterSpacing: StockTokens.letterSpacingNegative05,
      ),
    ),
    cardTheme: CardThemeData(
      color: StockColors.white,
      elevation: 1,
      margin: EdgeInsets.zero,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(StockTokens.radius22),
        side: BorderSide.none,
      ),
      shadowColor: StockColors.ink.withValues(alpha: .035),
    ),
    dialogTheme: DialogThemeData(
      backgroundColor: StockColors.white,
      surfaceTintColor: Colors.transparent,
      elevation: 12,
      shadowColor: StockColors.ink.withValues(alpha: .14),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(28)),
      titleTextStyle: const TextStyle(
        fontSize: 22,
        fontWeight: FontWeight.w700,
        color: StockColors.ink,
      ),
      contentTextStyle: const TextStyle(
        fontSize: 14,
        height: 1.45,
        color: StockColors.muted,
      ),
    ),
    bottomSheetTheme: const BottomSheetThemeData(
      backgroundColor: StockColors.paper,
      surfaceTintColor: Colors.transparent,
      modalBackgroundColor: StockColors.paper,
      elevation: 16,
      showDragHandle: true,
      dragHandleColor: StockColors.line,
      dragHandleSize: Size(38, 4),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(30)),
      ),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: StockColors.white,
      labelStyle: const TextStyle(
        color: StockColors.muted,
        fontSize: StockTokens.fontSize14,
      ),
      hintStyle: const TextStyle(
        color: StockColors.muted,
        fontSize: StockTokens.fontSize14,
      ),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(StockTokens.radius14),
        borderSide: const BorderSide(color: StockColors.line),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(StockTokens.radius14),
        borderSide: const BorderSide(color: StockColors.line),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(StockTokens.radius14),
        borderSide: BorderSide(color: palette.accent, width: 1.7),
      ),
      contentPadding: const EdgeInsets.symmetric(
        horizontal: StockTokens.space16,
        vertical: StockTokens.space14,
      ),
    ),
    navigationBarTheme: NavigationBarThemeData(
      backgroundColor: StockColors.white,
      indicatorColor: StockColors.lavenderSoft,
      elevation: 4,
      labelTextStyle: WidgetStateProperty.resolveWith(
        (states) => TextStyle(
          fontSize: StockTokens.fontSize11,
          fontWeight: states.contains(WidgetState.selected)
              ? StockTokens.weight700
              : StockTokens.weight500,
          color: states.contains(WidgetState.selected)
              ? StockColors.ink
              : StockColors.muted,
        ),
      ),
    ),
    snackBarTheme: SnackBarThemeData(
      backgroundColor: StockColors.ink,
      contentTextStyle: const TextStyle(color: StockColors.white),
      behavior: SnackBarBehavior.floating,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(StockTokens.radius14),
      ),
    ),
    dividerColor: StockColors.line,
    iconTheme: const IconThemeData(color: StockColors.inkSoft),
    floatingActionButtonTheme: const FloatingActionButtonThemeData(
      backgroundColor: StockColors.accent,
      foregroundColor: StockColors.ink,
      elevation: 4,
    ),
    elevatedButtonTheme: ElevatedButtonThemeData(
      style: ElevatedButton.styleFrom(
        elevation: StockTokens.elevation0,
        backgroundColor: StockColors.brandLavender,
        foregroundColor: StockColors.white,
        padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 16),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(StockTokens.radius18),
        ),
        textStyle: const TextStyle(fontWeight: StockTokens.weight800),
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        elevation: StockTokens.elevation0,
        foregroundColor: StockColors.ink,
        side: const BorderSide(color: StockColors.line),
        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(StockTokens.radius16),
        ),
        textStyle: const TextStyle(fontWeight: StockTokens.weight700),
      ),
    ),
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(StockTokens.radius16),
        ),
        textStyle: const TextStyle(fontWeight: StockTokens.weight700),
      ),
    ),
  );
}
