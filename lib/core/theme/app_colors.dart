import 'package:flutter/material.dart';

/// Single source of truth for every color used in the app.
/// No widget should ever inline a hex value.
@immutable
class AppColors {
  const AppColors._();

  // Brand
  static const Color primary = Color(0xFF5B5BFE);
  static const Color primaryDark = Color(0xFF3D3DDB);
  static const Color primarySoft = Color(0xFFE9E9FF);

  // Accent / gradients
  static const Color accent = Color(0xFF00D2A0);
  static const Color accentSoft = Color(0xFFD8FFF1);

  // Neutrals
  static const Color background = Color(0xFFF6F7FB);
  static const Color surface = Color(0xFFFFFFFF);
  static const Color surfaceAlt = Color(0xFFF1F3F9);
  static const Color border = Color(0xFFE3E6EF);
  static const Color divider = Color(0xFFEEF0F6);

  // Text
  static const Color textPrimary = Color(0xFF111827);
  static const Color textSecondary = Color(0xFF4B5563);
  static const Color textMuted = Color(0xFF9CA3AF);
  static const Color textInverse = Color(0xFFFFFFFF);

  // Status
  static const Color success = Color(0xFF10B981);
  static const Color warning = Color(0xFFF59E0B);
  static const Color error = Color(0xFFEF4444);
  static const Color info = Color(0xFF3B82F6);

  // Dark surfaces (camera, scanner)
  static const Color scrim = Color(0xCC000000);
  static const Color overlay = Color(0x80000000);
  static const Color cardSurface = Color(0xFF1B1F2A);
  static const Color cameraBackground = Color(0xFF000000);
  static const Color cameraTextStrong = Color(0xFFFFFFFF);
  static const Color cameraTextMuted = Color(0xB3FFFFFF); // ~white70
  static const Color cameraDivider = Color(0x3DFFFFFF); // ~white24
  static const Color cameraGlassFill = Color(0x2EFFFFFF); // ~white18
  static const Color heroOnGradient = Color(0xFFFFFFFF);
  static const Color heroOnGradientMuted = Color(0xD9FFFFFF); // ~white85
  static const Color frameStroke = Color(0xFFFFFFFF);
  static const Color frameShadow = Color(0x8C000000); // black54

  // Card-mockup chip gradient
  static const List<Color> chipGradient = <Color>[
    Color(0xFFFFE38C),
    Color(0xFFEAB04A),
  ];

  // Scanner-specific
  static const Color scanLineGlow = Color(0xFF00D2A0); // accent reused as token alias for semantics
  static const Color scanCornerActive = Color(0xFFFFFFFF);
  static const Color scanVignette = Color(0xBF000000); // ~75% black vignette around frame
  static const Color captureFlash = Color(0x66FFFFFF); // white flash on capture tap
  static const Color glassStroke = Color(0x33FFFFFF); // subtle glass border
  static const Color processingCard = Color(0xFF1B1F2A); // skeleton card bg
  static const Color shimmerBase = Color(0x14FFFFFF); // shimmer pass start
  static const Color shimmerHighlight = Color(0x33FFFFFF); // shimmer pass peak

  // Card gradient (used on the visual card mockup)
  static const List<Color> cardGradient = <Color>[
    Color(0xFF3D3DDB),
    Color(0xFF7B61FF),
  ];

  static const List<Color> passbookGradient = <Color>[
    Color(0xFF00B894),
    Color(0xFF00D2A0),
  ];

  static const List<Color> heroGradient = <Color>[
    Color(0xFFEDEEFF),
    Color(0xFFF6F7FB),
  ];

  // Card sheen gradient (sweep animation on card surface)
  static const List<Color> cardSheen = <Color>[
    Color(0x00FFFFFF),
    Color(0x1AFFFFFF),
    Color(0x00FFFFFF),
  ];

  // Error badge background
  static const Color errorSoft = Color(0xFFFEE2E2);

  // Home hero decorative blobs (soft semi-transparent)
  static const Color heroBlob1 = Color(0x1A5B5BFE); // primary ~10%
  static const Color heroBlob2 = Color(0x1200D2A0); // accent ~7%
  static const Color heroBlob3 = Color(0x0D7B61FF); // violet ~5%

  // Ambient hero highlight sweep
  static const List<Color> heroSheen = <Color>[
    Color(0x00FFFFFF),
    Color(0x0FFFFFFF), // very faint — just a hint
    Color(0x00FFFFFF),
  ];

  // Scan-type indicator dots
  static const Color cardDot = Color(0xFF7B61FF);
  static const Color passbookDot = Color(0xFF00D2A0);

  // Stats chip on hero
  static const Color statsChipBg = Color(0x26FFFFFF); // white 15%
  static const Color statsChipBorder = Color(0x33FFFFFF); // white 20%
  static const Color statsChipText = Color(0xFFFFFFFF);

  // Empty-state pulse ring
  static const Color emptyPulse = Color(0x1F5B5BFE); // primary 12%
}
