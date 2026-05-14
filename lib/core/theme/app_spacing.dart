import 'package:flutter/material.dart';

@immutable
class AppSpacing {
  const AppSpacing._();

  static const double xxs = 4;
  static const double xs = 8;
  static const double sm = 12;
  static const double md = 16;
  static const double lg = 20;
  static const double xl = 24;
  static const double xxl = 32;
  static const double huge = 48;

  // Radii
  static const double radiusSm = 8;
  static const double radiusMd = 14;
  static const double radiusLg = 20;
  static const double radiusXl = 28;
  static const double radiusPill = 999;

  // Elevation
  static const double elev1 = 1;
  static const double elev2 = 4;
  static const double elev3 = 12;

  // Home hero
  static const double heroExpandedHeight = 300.0;
  static const double heroCollapsedHeight = 64.0;
  static const double heroBlobLarge = 180.0;
  static const double heroBlobMedium = 120.0;
  static const double heroBlobSmall = 80.0;
  static const double statsChipHeight = 32.0;

  // Scanner frame
  static const double cornerTickSize = 28;
  static const double cornerTickThickness = 3;
  static const double scanLineHeight = 3;
  static const double captureButtonSize = 80;
  static const double captureButtonInner = 62;
  static const double actionButtonSize = 56;
}
