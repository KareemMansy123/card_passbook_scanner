import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_durations.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_typography.dart';
import '../../domain/entities/bank_details.dart';

class PassbookPreview extends StatelessWidget {
  const PassbookPreview({super.key, required this.details});

  final BankDetails details;

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: <Widget>[
        // Base card.
        Container(
          padding: const EdgeInsets.all(AppSpacing.lg),
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              colors: AppColors.passbookGradient,
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
            borderRadius: BorderRadius.circular(AppSpacing.radiusXl),
            boxShadow: <BoxShadow>[
              BoxShadow(
                color: AppColors.accent.withValues(alpha: 0.3),
                blurRadius: 32,
                offset: const Offset(0, 14),
              ),
              BoxShadow(
                color: AppColors.accent.withValues(alpha: 0.12),
                blurRadius: 8,
                offset: const Offset(0, 2),
              ),
            ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              // Header row.
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: <Widget>[
                  Text('PASSBOOK', style: AppTypography.monoLabel),
                  Container(
                    padding: const EdgeInsets.all(AppSpacing.xxs),
                    decoration: BoxDecoration(
                      color: AppColors.heroOnGradient.withValues(alpha: 0.2),
                      borderRadius:
                          BorderRadius.circular(AppSpacing.radiusSm),
                    ),
                    child: const Icon(
                      Icons.account_balance_rounded,
                      color: AppColors.heroOnGradient,
                      size: 18,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.sm),
              // Bank name.
              Text(
                details.bankName ?? 'BANK',
                style: Theme.of(context)
                    .textTheme
                    .headlineMedium
                    ?.copyWith(color: AppColors.heroOnGradient),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
              const SizedBox(height: AppSpacing.lg),
              // Account number.
              Text('ACCOUNT NUMBER', style: AppTypography.monoLabel),
              const SizedBox(height: AppSpacing.xxs),
              Text(
                details.hasAccount ? details.maskedAccount() : '••••••••',
                style: AppTypography.monoCard.copyWith(letterSpacing: 2),
              )
                  .animate()
                  .fadeIn(
                    delay: AppDurations.short,
                    duration: AppDurations.long,
                    curve: AppDurations.enter,
                  ),
              const SizedBox(height: AppSpacing.md),
              // Holder + IFSC row.
              Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: <Widget>[
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        Text('HOLDER', style: AppTypography.monoLabel),
                        const SizedBox(height: AppSpacing.xxs),
                        Text(
                          details.accountHolderName ?? 'NAME',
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
                      Text('IFSC', style: AppTypography.monoLabel),
                      const SizedBox(height: AppSpacing.xxs),
                      Text(
                        details.ifscCode ?? '—',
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
        // Sheen sweep overlay.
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
}
