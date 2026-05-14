import 'package:flutter/material.dart';

@immutable
class AppDurations {
  const AppDurations._();

  static const Duration instant = Duration(milliseconds: 80);
  static const Duration short = Duration(milliseconds: 180);
  static const Duration medium = Duration(milliseconds: 320);
  static const Duration long = Duration(milliseconds: 520);
  static const Duration xlong = Duration(milliseconds: 800);

  static const Curve enter = Curves.easeOutCubic;
  static const Curve exit = Curves.easeInCubic;
  static const Curve emphasized = Curves.easeOutQuart;

  // Scanner-specific
  static const Duration scanLineCycle = Duration(milliseconds: 2000);
  static const Duration cornerPulse = Duration(milliseconds: 1600);
  static const Duration captureFlash = Duration(milliseconds: 160);
  static const Duration sheenSweep = Duration(milliseconds: 1400);
  static const Duration processingPulse = Duration(milliseconds: 900);

  // Home page animations
  static const Duration heroSheenCycle = Duration(milliseconds: 3600);
  static const Duration tileFloatCycle = Duration(milliseconds: 3000);
  static const Duration emptyPulseCycle = Duration(milliseconds: 2200);
  static const Duration waveWiggle = Duration(milliseconds: 700);
  static const Duration staggerStep = Duration(milliseconds: 60);
}
