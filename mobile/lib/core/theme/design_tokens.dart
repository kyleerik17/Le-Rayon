import 'package:flutter/material.dart';

/// Design tokens for LE RAYON - centralized spacing, typography, and more
abstract final class StockTokens {
  // ========== SPACING ==========
  static const double space4 = 4.0;
  static const double space8 = 8.0;
  static const double space12 = 12.0;
  static const double space14 = 14.0;
  static const double space16 = 16.0;
  static const double space20 = 20.0;
  static const double space24 = 24.0;
  static const double space28 = 28.0;
  static const double space32 = 32.0;
  static const double space40 = 40.0;
  static const double space48 = 48.0;
  static const double space52 = 52.0;
  static const double space64 = 64.0;
  static const double space116 = 116.0;

  // ========== BORDER RADIUS ==========
  static const double radius4 = 4.0;
  static const double radius8 = 8.0;
  static const double radius12 = 12.0;
  static const double radius14 = 14.0;
  static const double radius16 = 16.0;
  static const double radius18 = 18.0;
  static const double radius20 = 20.0;
  static const double radius22 = 22.0;
  static const double radius30 = 30.0;
  static const double radius99 = 99.0;

  // ========== TYPOGRAPHY ==========
  static const double fontSize10 = 10.0;
  static const double fontSize11 = 11.0;
  static const double fontSize12 = 12.0;
  static const double fontSize13 = 13.0;
  static const double fontSize14 = 14.0;
  static const double fontSize15 = 15.0;
  static const double fontSize17 = 17.0;
  static const double fontSize20 = 20.0;
  static const double fontSize21 = 21.0;
  static const double fontSize23 = 23.0;
  static const double fontSize25 = 25.0;
  static const double fontSize26 = 26.0;
  static const double fontSize30 = 32.0;
  static const double fontSize32 = 32.0;

  // Font weights
  static const FontWeight weight500 = FontWeight.w500;
  static const FontWeight weight600 = FontWeight.w600;
  static const FontWeight weight700 = FontWeight.w700;
  static const FontWeight weight800 = FontWeight.w800;
  static const FontWeight weight900 = FontWeight.w900;

  // Letter spacing
  static const double letterSpacingNegative12 = -1.2;
  static const double letterSpacingNegative08 = -0.8;
  static const double letterSpacingNegative06 = -0.6;
  static const double letterSpacingNegative05 = -0.5;
  static const double letterSpacingNegative03 = -0.3;
  static const double letterSpacingNegative07 = -0.7;
  static const double letterSpacing0 = 0;
  static const double letterSpacing04 = 0.4;
  static const double letterSpacing08 = 0.8;

  // Line heights
  static const double lineHeight108 = 1.08;
  static const double lineHeight11 = 1.1;
  static const double lineHeight1 = 1.0;

  // ========== DURATION ==========
  static const Duration durationFast = Duration(milliseconds: 100);
  static const Duration durationNormal = Duration(milliseconds: 200);
  static const Duration durationSlow = Duration(milliseconds: 300);
  static const Duration durationSlower = Duration(milliseconds: 400);

  // ========== ELEVATION ==========
  static const double elevation0 = 0.0;
  static const double elevation1 = 1.0;
  static const double elevation2 = 2.0;
  static const double elevation4 = 4.0;
  static const double elevation8 = 8.0;

  // ========== ICON SIZES ==========
  static const double iconSize10 = 10.0;
  static const double iconSize11 = 11.0;
  static const double iconSize12 = 12.0;
  static const double iconSize15 = 15.0;
  static const double iconSize16 = 16.0;
  static const double iconSize17 = 17.0;
  static const double iconSize18 = 18.0;
  static const double iconSize19 = 19.0;
  static const double iconSize20 = 20.0;
  static const double iconSize24 = 24.0;
  static const double iconSize38 = 38.0;
  static const double iconSize40 = 40.0;
  static const double iconSize52 = 52.0;
  static const double iconSize54 = 54.0;

  // ========== OPACITY ==========
  static const double opacity15 = 0.15;
  static const double opacity16 = 0.16;
  static const double opacity22 = 0.22;
  static const double opacity29 = 0.29;
  static const double opacity55 = 0.55;

  // ========== RESPONSIVE BREAKPOINTS ==========
  static const double breakpointMobile = 600.0;
  static const double breakpointTablet = 900.0;
  static const double breakpointDesktop = 1200.0;

  // Helper to check screen size
  static bool isMobile(BuildContext context) =>
      MediaQuery.of(context).size.width < breakpointMobile;
  static bool isTablet(BuildContext context) =>
      MediaQuery.of(context).size.width >= breakpointMobile &&
      MediaQuery.of(context).size.width < breakpointTablet;
  static bool isDesktop(BuildContext context) =>
      MediaQuery.of(context).size.width >= breakpointTablet;

  // Padding based on screen size
  static EdgeInsets getPadding(BuildContext context) {
    if (isDesktop(context)) {
      return const EdgeInsets.symmetric(horizontal: 48);
    } else if (isTablet(context)) {
      return const EdgeInsets.symmetric(horizontal: 32);
    }
    return const EdgeInsets.symmetric(horizontal: 20);
  }
}
