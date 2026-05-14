import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_durations.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../shared/widgets/info_row.dart';
import '../../../../shared/widgets/primary_button.dart';
import '../../domain/entities/card_details.dart';
import '../widgets/card_preview.dart';

class CardResultPage extends StatelessWidget {
  const CardResultPage({
    super.key,
    required this.details,
    this.imageFile,
  });

  final CardDetails details;
  final File? imageFile;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Card details'),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_rounded),
          onPressed: () => Navigator.of(context).pop(),
        ),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.xl,
            AppSpacing.xl,
            AppSpacing.xl,
            AppSpacing.huge,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              CardPreview(details: details),
              const SizedBox(height: AppSpacing.md),
              _LuhnBadge(isValid: details.isLuhnValid)
                  .animate()
                  .fadeIn(
                    delay: AppDurations.short,
                    duration: AppDurations.medium,
                  )
                  .slideY(begin: 0.2, end: 0, curve: AppDurations.enter),
              const SizedBox(height: AppSpacing.xl),
              if (details.hasNumber) ...<Widget>[
                InfoRow(
                  icon: Icons.credit_card_rounded,
                  label: 'Card number',
                  value: details.maskedNumber(),
                  delayMs: 120,
                ),
                const SizedBox(height: AppSpacing.sm),
              ],
              if (details.hasExpiry) ...<Widget>[
                InfoRow(
                  icon: Icons.calendar_month_rounded,
                  label: 'Expiry',
                  value: details.formattedExpiry,
                  delayMs: 220,
                ),
                const SizedBox(height: AppSpacing.sm),
              ],
              if (details.holderName != null) ...<Widget>[
                InfoRow(
                  icon: Icons.person_rounded,
                  label: 'Card holder',
                  value: details.holderName!,
                  delayMs: 320,
                ),
                const SizedBox(height: AppSpacing.sm),
              ],
              if (imageFile != null) ...<Widget>[
                const SizedBox(height: AppSpacing.lg),
                ClipRRect(
                  borderRadius:
                      BorderRadius.circular(AppSpacing.radiusMd),
                  child: Image.file(imageFile!, fit: BoxFit.cover),
                )
                    .animate()
                    .fadeIn(delay: 400.ms, duration: AppDurations.medium),
              ],
              const SizedBox(height: AppSpacing.xl),
              PrimaryButton(
                label: 'Done',
                icon: Icons.check_rounded,
                onPressed: () => Navigator.of(context)
                    .popUntil((Route<dynamic> r) => r.isFirst),
              )
                  .animate()
                  .fadeIn(delay: 480.ms, duration: AppDurations.medium)
                  .slideY(begin: 0.2, end: 0, curve: AppDurations.enter),
            ],
          ),
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Luhn validity badge.
// ---------------------------------------------------------------------------

class _LuhnBadge extends StatelessWidget {
  const _LuhnBadge({required this.isValid});
  final bool isValid;

  @override
  Widget build(BuildContext context) {
    final Color bg = isValid ? AppColors.accentSoft : AppColors.errorSoft;
    final Color fg = isValid ? AppColors.success : AppColors.error;
    final IconData icon =
        isValid ? Icons.verified_rounded : Icons.error_outline_rounded;
    final String label =
        isValid ? 'Luhn check passed' : 'Luhn check failed';

    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.md,
        vertical: AppSpacing.xs,
      ),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(AppSpacing.radiusPill),
        border: Border.all(
          color: fg.withValues(alpha: 0.2),
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Icon(icon, color: fg, size: 16),
          const SizedBox(width: AppSpacing.xs),
          Text(
            label,
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                  color: fg,
                  fontWeight: FontWeight.w600,
                ),
          ),
        ],
      ),
    );
  }
}
