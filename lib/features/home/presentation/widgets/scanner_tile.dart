import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_durations.dart';
import '../../../../core/theme/app_spacing.dart';

class ScannerTile extends StatefulWidget {
  const ScannerTile({
    super.key,
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.gradient,
    required this.onTap,
    this.delayMs = 0,
  });

  final String title;
  final String subtitle;
  final IconData icon;
  final List<Color> gradient;
  final VoidCallback onTap;
  final int delayMs;

  @override
  State<ScannerTile> createState() => _ScannerTileState();
}

class _ScannerTileState extends State<ScannerTile>
    with SingleTickerProviderStateMixin {
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTapDown: (_) => setState(() => _pressed = true),
      onTapUp: (_) {
        setState(() => _pressed = false);
        widget.onTap();
      },
      onTapCancel: () => setState(() => _pressed = false),
      child: AnimatedScale(
        scale: _pressed ? 0.97 : 1.0,
        duration: AppDurations.short,
        curve: AppDurations.enter,
        child: _TileContent(
          title: widget.title,
          subtitle: widget.subtitle,
          icon: widget.icon,
          gradient: widget.gradient,
          pressed: _pressed,
        ),
      ),
    )
        .animate(delay: Duration(milliseconds: widget.delayMs))
        .fadeIn(duration: AppDurations.medium, curve: AppDurations.enter)
        .slideY(begin: 0.15, end: 0, curve: AppDurations.enter)
        .scale(
          begin: const Offset(0.98, 0.98),
          end: const Offset(1, 1),
          curve: AppDurations.enter,
        );
  }
}

class _TileContent extends StatelessWidget {
  const _TileContent({
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.gradient,
    required this.pressed,
  });

  final String title;
  final String subtitle;
  final IconData icon;
  final List<Color> gradient;
  final bool pressed;

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(AppSpacing.radiusLg),
      child: Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            colors: gradient,
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
          borderRadius: BorderRadius.circular(AppSpacing.radiusLg),
          boxShadow: <BoxShadow>[
            BoxShadow(
              color: gradient.first.withValues(alpha: pressed ? 0.15 : 0.30),
              blurRadius: pressed ? 10 : 24,
              offset: Offset(0, pressed ? 4 : 12),
            ),
          ],
        ),
        child: Stack(
          children: <Widget>[
            // Decorative concentric circles behind icon — softly visible
            Positioned(
              right: -AppSpacing.lg,
              top: -AppSpacing.lg,
              child: _DecorativeCircles(baseColor: gradient.last),
            ),
            // Ambient sheen sweep — very slow left-to-right repeat
            Positioned.fill(
              child: _SheenSweep(gradient: gradient),
            ),
            // Tile body
            Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.lg,
                vertical: AppSpacing.lg,
              ),
              child: Row(
                children: <Widget>[
                  _IconBadge(icon: icon),
                  const SizedBox(width: AppSpacing.md),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        Text(
                          title,
                          style: Theme.of(context).textTheme.titleLarge?.copyWith(
                                color: AppColors.heroOnGradient,
                                fontSize: 19,
                                fontWeight: FontWeight.w700,
                              ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          subtitle,
                          style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                                color: AppColors.heroOnGradientMuted,
                              ),
                        ),
                      ],
                    ),
                  ),
                  // Arrow animates right on press
                  AnimatedSlide(
                    offset: pressed ? const Offset(0.25, 0) : Offset.zero,
                    duration: AppDurations.short,
                    curve: AppDurations.enter,
                    child: const Icon(
                      Icons.arrow_forward_rounded,
                      color: AppColors.heroOnGradient,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// Three concentric soft circles behind the icon area.
class _DecorativeCircles extends StatelessWidget {
  const _DecorativeCircles({required this.baseColor});

  final Color baseColor;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 140,
      height: 140,
      child: Stack(
        alignment: Alignment.center,
        children: <Widget>[
          _softCircle(baseColor, 140, 0.08),
          _softCircle(baseColor, 96, 0.10),
          _softCircle(baseColor, 58, 0.14),
        ],
      ),
    );
  }

  Widget _softCircle(Color color, double size, double opacity) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: Colors.white.withValues(alpha: opacity),
      ),
    );
  }
}

// Gentle floating icon badge with an idle bob animation.
class _IconBadge extends StatelessWidget {
  const _IconBadge({required this.icon});

  final IconData icon;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 64,
      height: 64,
      decoration: BoxDecoration(
        color: AppColors.heroOnGradient.withValues(alpha: 0.22),
        borderRadius: BorderRadius.circular(AppSpacing.radiusMd),
      ),
      child: Icon(icon, color: AppColors.heroOnGradient, size: 32),
    )
        .animate(onPlay: (AnimationController c) => c.repeat(reverse: true))
        .moveY(
          begin: 0,
          end: -4,
          duration: AppDurations.tileFloatCycle,
          curve: Curves.easeInOut,
        );
  }
}

// Ambient sheen that slowly sweeps across the gradient surface.
class _SheenSweep extends StatelessWidget {
  const _SheenSweep({required this.gradient});

  final List<Color> gradient;

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            colors: AppColors.cardSheen,
            begin: Alignment(-1, 0),
            end: Alignment(1, 0),
          ),
        ),
      )
          .animate(onPlay: (AnimationController c) => c.repeat())
          .shimmer(
            duration: AppDurations.heroSheenCycle,
            color: AppColors.heroOnGradient.withValues(alpha: 0.08),
          ),
    );
  }
}

class GhostTile extends StatelessWidget {
  const GhostTile({
    super.key,
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
    this.delayMs = 0,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;
  final int delayMs;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(AppSpacing.radiusLg),
        child: Ink(
          padding: const EdgeInsets.all(AppSpacing.lg),
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.circular(AppSpacing.radiusLg),
            border: Border.all(color: AppColors.border),
          ),
          child: Row(
            children: <Widget>[
              Container(
                width: 48,
                height: 48,
                decoration: BoxDecoration(
                  color: AppColors.primarySoft,
                  borderRadius: BorderRadius.circular(AppSpacing.radiusMd),
                ),
                child: Icon(icon, color: AppColors.primary, size: 22),
              ),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(title, style: Theme.of(context).textTheme.titleMedium),
                    const SizedBox(height: 2),
                    Text(subtitle,
                        style: Theme.of(context).textTheme.bodySmall),
                  ],
                ),
              ),
              const Icon(Icons.chevron_right_rounded,
                  color: AppColors.textMuted),
            ],
          ),
        ),
      ),
    )
        .animate(delay: Duration(milliseconds: delayMs))
        .fadeIn(duration: AppDurations.medium)
        .slideY(begin: 0.1, end: 0);
  }
}
