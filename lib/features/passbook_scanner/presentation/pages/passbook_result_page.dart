import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';

import '../../../../core/theme/app_durations.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../shared/widgets/info_row.dart';
import '../../../../shared/widgets/primary_button.dart';
import '../../domain/entities/bank_details.dart';
import '../widgets/passbook_preview.dart';

class PassbookResultPage extends StatelessWidget {
  const PassbookResultPage({
    super.key,
    required this.details,
    this.imageFile,
  });

  final BankDetails details;
  final File? imageFile;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Passbook details'),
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
              PassbookPreview(details: details),
              const SizedBox(height: AppSpacing.xl),
              if (details.hasName) ...<Widget>[
                InfoRow(
                  icon: Icons.person_rounded,
                  label: 'Account holder',
                  value: details.accountHolderName!,
                  delayMs: 120,
                ),
                const SizedBox(height: AppSpacing.sm),
              ],
              if (details.hasAccount) ...<Widget>[
                InfoRow(
                  icon: Icons.account_balance_wallet_rounded,
                  label: 'Account number',
                  value: details.maskedAccount(),
                  delayMs: 220,
                ),
                const SizedBox(height: AppSpacing.sm),
              ],
              if (details.hasIfsc) ...<Widget>[
                InfoRow(
                  icon: Icons.tag_rounded,
                  label: 'IFSC',
                  value: details.ifscCode!,
                  delayMs: 320,
                ),
                const SizedBox(height: AppSpacing.sm),
              ],
              if (details.bankName != null) ...<Widget>[
                InfoRow(
                  icon: Icons.account_balance_rounded,
                  label: 'Bank',
                  value: details.bankName!,
                  delayMs: 420,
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
                    .fadeIn(delay: 500.ms, duration: AppDurations.medium),
              ],
              const SizedBox(height: AppSpacing.xl),
              PrimaryButton(
                label: 'Done',
                icon: Icons.check_rounded,
                onPressed: () => Navigator.of(context)
                    .popUntil((Route<dynamic> r) => r.isFirst),
              )
                  .animate()
                  .fadeIn(delay: 560.ms, duration: AppDurations.medium)
                  .slideY(begin: 0.2, end: 0, curve: AppDurations.enter),
            ],
          ),
        ),
      ),
    );
  }
}
