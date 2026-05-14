import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_durations.dart';
import '../../core/theme/app_spacing.dart';

/// Overlay drawn on top of the camera preview.
/// Punches a transparent crop window, renders animated corner ticks, a premium
/// scan-line glow, and an optional hint chip below the frame.
class ScannerFrame extends StatelessWidget {
  const ScannerFrame({
    super.key,
    required this.aspectRatio,
    this.label,
  });

  final double aspectRatio;
  final String? label;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (BuildContext context, BoxConstraints outer) {
        final double horizontalPad = outer.maxWidth * 0.06;
        final double frameWidth = outer.maxWidth - horizontalPad * 2;
        final double frameHeight = frameWidth / aspectRatio;
        final double verticalOffset = (outer.maxHeight - frameHeight) / 2;

        return Stack(
          children: <Widget>[
            // Darkened vignette that excludes the frame hole.
            Positioned.fill(
              child: CustomPaint(
                painter: _VignettePainter(
                  frameRect: Rect.fromLTWH(
                    horizontalPad,
                    verticalOffset,
                    frameWidth,
                    frameHeight,
                  ),
                  radius: AppSpacing.radiusLg,
                ),
              ),
            ),
            // Frame contents (scan line + corners + hint).
            Positioned(
              left: horizontalPad,
              top: verticalOffset,
              width: frameWidth,
              height: frameHeight,
              child: _FrameContents(
                width: frameWidth,
                height: frameHeight,
                label: label,
              ),
            ),
          ],
        );
      },
    );
  }
}

// ---------------------------------------------------------------------------
// Vignette painter — draws scrim with a transparent rounded-rect hole.
// ---------------------------------------------------------------------------

class _VignettePainter extends CustomPainter {
  _VignettePainter({required this.frameRect, required this.radius});

  final Rect frameRect;
  final double radius;

  @override
  void paint(Canvas canvas, Size size) {
    final Paint paint = Paint()..color = AppColors.scanVignette;
    final Path full = Path()..addRect(Offset.zero & size);
    final Path hole = Path()
      ..addRRect(RRect.fromRectAndRadius(frameRect, Radius.circular(radius)));
    canvas.drawPath(
      Path.combine(PathOperation.difference, full, hole),
      paint,
    );
  }

  @override
  bool shouldRepaint(_VignettePainter old) =>
      old.frameRect != frameRect || old.radius != radius;
}

// ---------------------------------------------------------------------------
// Frame contents: border, corners, scan line, hint chip.
// ---------------------------------------------------------------------------

class _FrameContents extends StatelessWidget {
  const _FrameContents({
    required this.width,
    required this.height,
    this.label,
  });

  final double width;
  final double height;
  final String? label;

  @override
  Widget build(BuildContext context) {
    return Stack(
      clipBehavior: Clip.none,
      children: <Widget>[
        // Outer frame border — thin, subtle.
        Positioned.fill(
          child: DecoratedBox(
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(AppSpacing.radiusLg),
              border: Border.all(
                color: AppColors.glassStroke,
                width: 1.5,
              ),
            ),
          ),
        ),
        // Scan line clipped inside the frame.
        Positioned.fill(
          child: ClipRRect(
            borderRadius: BorderRadius.circular(AppSpacing.radiusLg),
            child: _ScanLine(frameHeight: height),
          ),
        ),
        // Corner ticks on top.
        ..._corners(),
        // Hint chip below frame.
        if (label != null)
          Positioned(
            left: 0,
            right: 0,
            bottom: -AppSpacing.huge,
            child: Center(child: _HintChip(label: label!)),
          ),
      ],
    );
  }

  List<Widget> _corners() {
    return <Widget>[
      Positioned(
        top: 0,
        left: 0,
        child: _CornerTick(position: _CornerPosition.topLeft),
      ),
      Positioned(
        top: 0,
        right: 0,
        child: _CornerTick(position: _CornerPosition.topRight),
      ),
      Positioned(
        bottom: 0,
        left: 0,
        child: _CornerTick(position: _CornerPosition.bottomLeft),
      ),
      Positioned(
        bottom: 0,
        right: 0,
        child: _CornerTick(position: _CornerPosition.bottomRight),
      ),
    ];
  }
}

// ---------------------------------------------------------------------------
// Premium scan line — thick glow with brand gradient.
// ---------------------------------------------------------------------------

class _ScanLine extends StatelessWidget {
  const _ScanLine({required this.frameHeight});

  final double frameHeight;

  @override
  Widget build(BuildContext context) {
    // Travel distance: frameHeight minus the line height itself.
    final double travel = frameHeight - AppSpacing.scanLineHeight;
    return Align(
      alignment: Alignment.topCenter,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          // Top ambient glow trail.
          Container(
            height: AppSpacing.md,
            decoration: const BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: <Color>[
                  AppColors.cameraBackground,
                  AppColors.scanLineGlow,
                ],
                stops: <double>[0.0, 1.0],
              ),
            ),
          ),
          // Core line.
          Container(
            height: AppSpacing.scanLineHeight,
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: <Color>[
                  AppColors.cameraBackground,
                  AppColors.scanLineGlow,
                  AppColors.primary,
                  AppColors.scanLineGlow,
                  AppColors.cameraBackground,
                ],
                stops: <double>[0.0, 0.2, 0.5, 0.8, 1.0],
              ),
              boxShadow: <BoxShadow>[
                BoxShadow(
                  color: AppColors.scanLineGlow.withValues(alpha: 0.7),
                  blurRadius: 10,
                  spreadRadius: 2,
                ),
                BoxShadow(
                  color: AppColors.primary.withValues(alpha: 0.4),
                  blurRadius: 20,
                  spreadRadius: 0,
                ),
              ],
            ),
          ),
          // Bottom ambient glow trail.
          Container(
            height: AppSpacing.md,
            decoration: const BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: <Color>[
                  AppColors.scanLineGlow,
                  AppColors.cameraBackground,
                ],
                stops: <double>[0.0, 1.0],
              ),
            ),
          ),
        ],
      )
          .animate(onPlay: (AnimationController c) => c.repeat(reverse: true))
          .moveY(
            begin: 0,
            end: travel,
            duration: AppDurations.scanLineCycle,
            curve: Curves.easeInOut,
          ),
    );
  }
}

// ---------------------------------------------------------------------------
// Animated corner ticks with breathing pulse.
// ---------------------------------------------------------------------------

enum _CornerPosition { topLeft, topRight, bottomLeft, bottomRight }

class _CornerTick extends StatelessWidget {
  const _CornerTick({required this.position});

  final _CornerPosition position;

  @override
  Widget build(BuildContext context) {
    final bool isTop =
        position == _CornerPosition.topLeft || position == _CornerPosition.topRight;
    final bool isLeft =
        position == _CornerPosition.topLeft || position == _CornerPosition.bottomLeft;

    // Each corner is offset inward slightly so thick ticks sit inside the frame.
    final double inset = AppSpacing.cornerTickThickness / 2;

    return Transform.translate(
      offset: Offset(
        isLeft ? -inset : inset,
        isTop ? -inset : inset,
      ),
      child: SizedBox(
        width: AppSpacing.cornerTickSize,
        height: AppSpacing.cornerTickSize,
        child: CustomPaint(
          painter: _CornerPainter(
            position: position,
            color: AppColors.scanCornerActive,
            strokeWidth: AppSpacing.cornerTickThickness,
            radius: AppSpacing.radiusSm / 2,
          ),
        ),
      ),
    )
        .animate(
          onPlay: (AnimationController c) => c.repeat(reverse: true),
        )
        .fadeIn(duration: AppDurations.cornerPulse)
        .then()
        .custom(
          duration: AppDurations.cornerPulse,
          builder: (BuildContext context, double value, Widget? child) {
            return Opacity(
              opacity: 0.5 + value * 0.5,
              child: child,
            );
          },
        );
  }
}

class _CornerPainter extends CustomPainter {
  const _CornerPainter({
    required this.position,
    required this.color,
    required this.strokeWidth,
    required this.radius,
  });

  final _CornerPosition position;
  final Color color;
  final double strokeWidth;
  final double radius;

  @override
  void paint(Canvas canvas, Size size) {
    final Paint paint = Paint()
      ..color = color
      ..strokeWidth = strokeWidth
      ..strokeCap = StrokeCap.round
      ..style = PaintingStyle.stroke;

    final double w = size.width;
    final double h = size.height;

    switch (position) {
      case _CornerPosition.topLeft:
        canvas.drawPath(
          Path()
            ..moveTo(0, h)
            ..lineTo(0, radius)
            ..arcToPoint(Offset(radius, 0), radius: Radius.circular(radius))
            ..lineTo(w, 0),
          paint,
        );
      case _CornerPosition.topRight:
        canvas.drawPath(
          Path()
            ..moveTo(0, 0)
            ..lineTo(w - radius, 0)
            ..arcToPoint(Offset(w, radius), radius: Radius.circular(radius))
            ..lineTo(w, h),
          paint,
        );
      case _CornerPosition.bottomLeft:
        canvas.drawPath(
          Path()
            ..moveTo(0, 0)
            ..lineTo(0, h - radius)
            ..arcToPoint(Offset(radius, h), radius: Radius.circular(radius))
            ..lineTo(w, h),
          paint,
        );
      case _CornerPosition.bottomRight:
        canvas.drawPath(
          Path()
            ..moveTo(0, h)
            ..lineTo(w - radius, h)
            ..arcToPoint(Offset(w, h - radius), radius: Radius.circular(radius))
            ..lineTo(w, 0),
          paint,
        );
    }
  }

  @override
  bool shouldRepaint(_CornerPainter old) =>
      old.color != color || old.strokeWidth != strokeWidth;
}

// ---------------------------------------------------------------------------
// Glass hint chip shown below the frame.
// ---------------------------------------------------------------------------

class _HintChip extends StatelessWidget {
  const _HintChip({required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.md,
        vertical: AppSpacing.xs,
      ),
      decoration: BoxDecoration(
        color: AppColors.cameraGlassFill,
        borderRadius: BorderRadius.circular(AppSpacing.radiusPill),
        border: Border.all(color: AppColors.glassStroke),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          const Icon(
            Icons.info_outline_rounded,
            size: 14,
            color: AppColors.cameraTextMuted,
          ),
          const SizedBox(width: AppSpacing.xxs),
          Text(
            label,
            style: Theme.of(context)
                .textTheme
                .bodySmall
                ?.copyWith(color: AppColors.cameraTextStrong),
          ),
        ],
      ),
    )
        .animate()
        .fadeIn(delay: AppDurations.long, duration: AppDurations.medium)
        .slideY(begin: 0.2, end: 0, curve: AppDurations.enter);
  }
}
