import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_durations.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_typography.dart';
import '../../domain/entities/card_details.dart';

/// Decorative bank-card visual that doubles as the result hero.
/// Plays a sheen sweep across the card surface on first render.
class CardPreview extends StatelessWidget {
  const CardPreview({super.key, required this.details});

  final CardDetails details;

  @override
  Widget build(BuildContext context) {
    final String brand = _brand(details.brand);
    final String maskedNumber =
        details.hasNumber ? details.maskedNumber() : 'XXXX XXXX XXXX XXXX';

    return AspectRatio(
      aspectRatio: 1.586,
      child: Stack(
        children: <Widget>[
          // Base card.
          Positioned.fill(
            child: Container(
              padding: const EdgeInsets.all(AppSpacing.lg),
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: AppColors.cardGradient,
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                borderRadius: BorderRadius.circular(AppSpacing.radiusXl),
                boxShadow: <BoxShadow>[
                  BoxShadow(
                    color: AppColors.primary.withValues(alpha: 0.3),
                    blurRadius: 32,
                    offset: const Offset(0, 14),
                  ),
                  BoxShadow(
                    color: AppColors.primary.withValues(alpha: 0.12),
                    blurRadius: 8,
                    offset: const Offset(0, 2),
                  ),
                ],
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  // Top row: chip + brand.
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: <Widget>[
                      _ChipWidget(),
                      Text(
                        brand.toUpperCase(),
                        style: AppTypography.monoLabel.copyWith(fontSize: 14),
                      ),
                    ],
                  ),
                  const Spacer(),
                  // Card number.
                  Text(maskedNumber, style: AppTypography.monoCard)
                      .animate()
                      .fadeIn(
                        delay: AppDurations.short,
                        duration: AppDurations.long,
                        curve: AppDurations.enter,
                      ),
                  const SizedBox(height: AppSpacing.md),
                  // Bottom row: holder + expiry.
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: <Widget>[
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: <Widget>[
                            Text('CARD HOLDER',
                                style: AppTypography.monoLabel),
                            const SizedBox(height: AppSpacing.xxs),
                            Text(
                              (details.holderName ?? 'NAME ON CARD')
                                  .toUpperCase(),
                              style: Theme.of(context)
                                  .textTheme
                                  .titleMedium
                                  ?.copyWith(color: AppColors.heroOnGradient),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ],
                        ),
                      ),
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: <Widget>[
                          Text('VALID THRU', style: AppTypography.monoLabel),
                          const SizedBox(height: AppSpacing.xxs),
                          Text(
                            details.hasExpiry ? details.formattedExpiry : '••/••',
                            style: Theme.of(context)
                                .textTheme
                                .titleMedium
                                ?.copyWith(color: AppColors.heroOnGradient),
                          ),
                        ],
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
          // Sheen sweep — clipped to card shape, plays once on entry.
          Positioned.fill(
            child: ClipRRect(
              borderRadius: BorderRadius.circular(AppSpacing.radiusXl),
              child: Container(
                decoration: const BoxDecoration(
                  gradient: LinearGradient(
                    colors: AppColors.cardSheen,
                    begin: Alignment(-1.5, -0.5),
                    end: Alignment(1.5, 0.5),
                  ),
                ),
              )
                  .animate()
                  .fadeIn(duration: Duration.zero)
                  .then(delay: AppDurations.medium)
                  .shimmer(
                    duration: AppDurations.sheenSweep,
                    color: AppColors.shimmerHighlight,
                    angle: 0.35,
                  ),
            ),
          ),
        ],
      ),
    )
        .animate()
        .fadeIn(duration: AppDurations.medium, curve: AppDurations.enter)
        .scale(
          begin: const Offset(0.95, 0.95),
          end: const Offset(1, 1),
          duration: AppDurations.long,
          curve: AppDurations.emphasized,
        );
  }

  String _brand(CardBrand b) {
    switch (b) {
      case CardBrand.visa:
        return 'Visa';
      case CardBrand.mastercard:
        return 'Mastercard';
      case CardBrand.amex:
        return 'Amex';
      case CardBrand.discover:
        return 'Discover';
      case CardBrand.rupay:
        return 'RuPay';
      case CardBrand.dinersClub:
        return 'Diners';
      case CardBrand.jcb:
        return 'JCB';
      case CardBrand.unknown:
        return 'Card';
    }
  }
}

// ---------------------------------------------------------------------------
// EMV chip widget.
// ---------------------------------------------------------------------------

class _ChipWidget extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Container(
      width: 42,
      height: 30,
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: AppColors.chipGradient,
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(AppSpacing.radiusSm),
        boxShadow: <BoxShadow>[
          BoxShadow(
            color: AppColors.chipGradient.last.withValues(alpha: 0.4),
            blurRadius: 6,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: CustomPaint(painter: _ChipLinePainter()),
    );
  }
}

// Renders the subtle contact lines on the EMV chip.
class _ChipLinePainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final Paint p = Paint()
      ..color = AppColors.chipGradient.first.withValues(alpha: 0.5)
      ..strokeWidth = 0.8
      ..style = PaintingStyle.stroke;

    // Horizontal center line.
    canvas.drawLine(
      Offset(size.width * 0.1, size.height / 2),
      Offset(size.width * 0.9, size.height / 2),
      p,
    );
    // Vertical center line.
    canvas.drawLine(
      Offset(size.width / 2, size.height * 0.15),
      Offset(size.width / 2, size.height * 0.85),
      p,
    );
  }

  @override
  bool shouldRepaint(_ChipLinePainter old) => false;
}
