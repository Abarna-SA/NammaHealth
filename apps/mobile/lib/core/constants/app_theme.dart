import 'package:flutter/material.dart';

/// App-wide color constants — never use raw hex in widgets.
/// All screens use the DARK palette.
class AppColors {
  AppColors._();

  // ── Brand ───────────────────────────────────────────────
  static const primary      = Color(0xFF1B6B45);
  static const primaryLight = Color(0xFF2D9160);
  static const primaryDark  = Color(0xFF134F34);
  static const primaryGradientEnd = Color(0xFF0F3D25);
  static const accent       = Color(0xFF5CB98A);

  // ── Dark palette (matches native splash #0F1F15) ───────
  static const darkBg              = Color(0xFF0F1F15);
  static const darkSurface         = Color(0xFF1A2F22);
  static const darkField           = Color(0xFF1A2D22);
  static const darkFieldDisabled   = Color(0xFF141F18);
  static const darkCard            = Color(0xFF1A2F22);
  static const darkBorder          = Color(0xFF2A4335);
  static const darkGradientEnd     = Color(0xFF14251B);

  // ── Blood feature ──────────────────────────────────────
  static const blood          = Color(0xFFDC2626);
  static const bloodLight     = Color(0xFFFEE2E2);
  static const bloodPrimary   = Color(0xFFDC2626);
  static const bloodDark      = Color(0xFF991B1B);
  static const bloodSurface   = Color(0xFF2A1515);
  static const bloodGradStart = Color(0xFF3D1010);
  static const bloodGradEnd   = Color(0xFF1A0A0A);

  // ── Urgency levels ────────────────────────────────────
  static const urgencyCritical = Color(0xFFEF4444);
  static const urgencyUrgent   = Color(0xFFF59E0B);
  static const urgencyRoutine  = Color(0xFF22C55E);

  // ── Badge tiers ───────────────────────────────────────
  static const badgeBronze   = Color(0xFFCD7F32);
  static const badgeSilver   = Color(0xFFC0C0C0);
  static const badgeGold     = Color(0xFFFFD700);
  static const badgePlatinum = Color(0xFFE5E4E2);
  static const badgeLegend   = Color(0xFFFF6347);

  // ── Risk levels ────────────────────────────────────────
  static const riskLow       = Color(0xFF1B873F);
  static const riskModerate  = Color(0xFFF59E0B);
  static const riskHigh      = Color(0xFFEF4444);
  static const riskEmergency = Color(0xFFDC2626);

  // ── Light palette ───────────────────────────────────────
  static const lightBg      = Color(0xFFF7FAF8);
  static const lightSurface = Color(0xFFFFFFFF);
  static const lightCard    = Color(0xFFFFFFFF);
  static const lightField   = Color(0xFFF1F5F3);
  static const lightBorder  = Color(0xFFE5E7EB);
  static const lightText    = Color(0xFF1A1A1A);
  static const lightTextSec = Color(0xFF6B7280);

  // ── Neutral ────────────────────────────────────────────
  static const grey100 = Color(0xFFF3F4F6);
  static const grey600 = Color(0xFF6B7280);
}

/// Material 3 theme for NammaHealth
class AppTheme {
  AppTheme._();

  static ThemeData get light => ThemeData(
    useMaterial3: true,
    colorSchemeSeed: AppColors.primary,
    brightness: Brightness.light,
    scaffoldBackgroundColor: const Color(0xFFF7FAF8),
    fontFamily: 'Inter',

    appBarTheme: const AppBarTheme(
      backgroundColor: Colors.white,
      foregroundColor: Color(0xFF1B6B45),
      elevation: 0,
      centerTitle: true,
      surfaceTintColor: Colors.transparent,
      titleTextStyle: TextStyle(fontSize: 18, fontWeight: FontWeight.w600, color: Color(0xFF134F34), fontFamily: 'Inter'),
    ),

    elevatedButtonTheme: ElevatedButtonThemeData(style: ElevatedButton.styleFrom(
      backgroundColor: AppColors.primary,
      foregroundColor: Colors.white,
      minimumSize: const Size.fromHeight(52),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      textStyle: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600, fontFamily: 'Inter'),
    )),

    outlinedButtonTheme: OutlinedButtonThemeData(style: OutlinedButton.styleFrom(
      foregroundColor: AppColors.primary,
      side: const BorderSide(color: AppColors.primary, width: 1.5),
      minimumSize: const Size.fromHeight(52),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      textStyle: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600, fontFamily: 'Inter'),
    )),

    textButtonTheme: TextButtonThemeData(style: TextButton.styleFrom(
      foregroundColor: AppColors.primary,
      textStyle: const TextStyle(fontSize: 15, fontWeight: FontWeight.w500, fontFamily: 'Inter'),
    )),

    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: Colors.white,
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide(color: Colors.grey.shade300)),
      enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide(color: Colors.grey.shade300)),
      focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: AppColors.primary, width: 2)),
      errorBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: AppColors.riskHigh)),
      labelStyle: const TextStyle(fontFamily: 'Inter'),
    ),

    cardTheme: CardThemeData(
      elevation: 0,
      color: Colors.white,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      clipBehavior: Clip.antiAlias,
    ),

    chipTheme: ChipThemeData(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
      side: BorderSide(color: Colors.grey.shade300),
    ),

    bottomNavigationBarTheme: const BottomNavigationBarThemeData(
      backgroundColor: Colors.white,
      selectedItemColor: AppColors.primary,
      unselectedItemColor: AppColors.grey600,
      type: BottomNavigationBarType.fixed,
      elevation: 12,
      selectedLabelStyle: TextStyle(fontSize: 11, fontWeight: FontWeight.w600, fontFamily: 'Inter'),
      unselectedLabelStyle: TextStyle(fontSize: 11, fontFamily: 'Inter'),
    ),

    snackBarTheme: SnackBarThemeData(
      behavior: SnackBarBehavior.floating,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
    ),
  );

  /// Primary dark theme — used across the entire app.
  /// Background matches native splash screen (#0F1F15).
  static ThemeData get dark => ThemeData(
    useMaterial3: true,
    colorSchemeSeed: AppColors.primary,
    brightness: Brightness.dark,
    scaffoldBackgroundColor: AppColors.darkBg,
    fontFamily: 'Inter',

    appBarTheme: const AppBarTheme(
      backgroundColor: AppColors.darkBg,
      foregroundColor: AppColors.accent,
      elevation: 0,
      centerTitle: true,
      surfaceTintColor: Colors.transparent,
      titleTextStyle: TextStyle(fontSize: 18, fontWeight: FontWeight.w600, color: AppColors.accent, fontFamily: 'Inter'),
    ),

    elevatedButtonTheme: ElevatedButtonThemeData(style: ElevatedButton.styleFrom(
      backgroundColor: AppColors.primary,
      foregroundColor: Colors.white,
      minimumSize: const Size.fromHeight(52),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      textStyle: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600, fontFamily: 'Inter'),
    )),

    outlinedButtonTheme: OutlinedButtonThemeData(style: OutlinedButton.styleFrom(
      foregroundColor: Colors.white70,
      side: const BorderSide(color: AppColors.darkBorder, width: 1.5),
      minimumSize: const Size.fromHeight(52),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      textStyle: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600, fontFamily: 'Inter'),
    )),

    textButtonTheme: TextButtonThemeData(style: TextButton.styleFrom(
      foregroundColor: AppColors.accent,
      textStyle: const TextStyle(fontSize: 15, fontWeight: FontWeight.w500, fontFamily: 'Inter'),
    )),

    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: AppColors.darkField,
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: AppColors.darkBorder)),
      enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: AppColors.darkBorder)),
      focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: AppColors.primary, width: 2)),
      errorBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: AppColors.riskHigh)),
      labelStyle: const TextStyle(fontFamily: 'Inter', color: Colors.white60),
      hintStyle: const TextStyle(fontFamily: 'Inter', color: Colors.white24),
    ),

    cardTheme: CardThemeData(
      elevation: 0,
      color: AppColors.darkCard,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      clipBehavior: Clip.antiAlias,
    ),

    chipTheme: ChipThemeData(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
      side: const BorderSide(color: AppColors.darkBorder),
      backgroundColor: AppColors.darkSurface,
    ),

    bottomNavigationBarTheme: const BottomNavigationBarThemeData(
      backgroundColor: AppColors.darkBg,
      selectedItemColor: AppColors.accent,
      unselectedItemColor: Colors.white38,
      type: BottomNavigationBarType.fixed,
      elevation: 0,
      selectedLabelStyle: TextStyle(fontSize: 11, fontWeight: FontWeight.w600, fontFamily: 'Inter'),
      unselectedLabelStyle: TextStyle(fontSize: 11, fontFamily: 'Inter'),
    ),

    snackBarTheme: SnackBarThemeData(
      behavior: SnackBarBehavior.floating,
      backgroundColor: AppColors.darkSurface,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
    ),

    dialogTheme: DialogThemeData(
      backgroundColor: AppColors.darkSurface,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
    ),

    popupMenuTheme: PopupMenuThemeData(
      color: AppColors.darkSurface,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
    ),
  );
}

/// Theme-aware color helpers — use `context.bgPrimary` etc. instead of
/// hardcoded `AppColors.darkBg` / `Colors.white` so screens adapt to both
/// light and dark automatically.
extension ThemeColors on BuildContext {
  bool get isDark => Theme.of(this).brightness == Brightness.dark;

  // ── Backgrounds ──────────────────────────────────────
  Color get bgPrimary     => isDark ? AppColors.darkBg       : AppColors.lightBg;
  Color get bgSurface     => isDark ? AppColors.darkSurface   : AppColors.lightSurface;
  Color get bgField       => isDark ? AppColors.darkField     : AppColors.lightField;

  // ── Text ─────────────────────────────────────────────
  Color get textPrimary   => isDark ? Colors.white            : AppColors.lightText;
  Color get textSecondary => isDark ? Colors.white70           : AppColors.lightTextSec;
  Color get textTertiary  => isDark ? Colors.white38           : const Color(0xFF9CA3AF);
  Color get textHint      => isDark ? Colors.white24           : const Color(0xFFBCC0C7);

  // ── Borders ──────────────────────────────────────────
  Color get borderSubtle  => isDark ? Colors.white.withOpacity(0.05)  : Colors.black.withOpacity(0.06);
  Color get borderMedium  => isDark ? AppColors.darkBorder    : AppColors.lightBorder;

  // ── Cards & Nav ──────────────────────────────────────
  Color get cardColor     => isDark ? AppColors.darkCard      : AppColors.lightCard;
  Color get navBarColor   => isDark ? AppColors.darkBg        : Colors.white;

  // ── Accent (active / inactive states) ────────────────
  Color get accentActive  => isDark ? AppColors.accent        : AppColors.primary;
  Color get accentInactive=> isDark ? Colors.white38           : AppColors.grey600;

  // ── Overlay shades (for containers on backgrounds) ───
  Color get overlayLight  => isDark ? Colors.white.withOpacity(0.06) : Colors.black.withOpacity(0.04);
  Color get overlayMedium => isDark ? Colors.white.withOpacity(0.12) : Colors.black.withOpacity(0.08);
}
