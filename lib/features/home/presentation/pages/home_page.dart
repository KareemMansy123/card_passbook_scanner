import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:permission_handler/permission_handler.dart';

import '../../../../core/di/injector.dart';
import '../../../../core/storage/scan_record.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_durations.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../card_scanner/presentation/pages/card_scanner_page.dart';
import '../../../history/domain/usecases/delete_scan.dart';
import '../../../history/domain/usecases/get_scan_history.dart';
import '../../../passbook_scanner/presentation/pages/passbook_scanner_page.dart';
import '../widgets/scanner_tile.dart';

class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  Future<void> _openCardScanner() async {
    if (!await _ensureCameraPermission()) return;
    if (!mounted) return;
    await Navigator.of(context).push(MaterialPageRoute<void>(
      builder: (_) => const CardScannerPage(),
    ));
    if (mounted) setState(() {}); // refresh history list after return
  }

  Future<void> _openPassbookScanner() async {
    if (!await _ensureCameraPermission()) return;
    if (!mounted) return;
    await Navigator.of(context).push(MaterialPageRoute<void>(
      builder: (_) => const PassbookScannerPage(),
    ));
    if (mounted) setState(() {});
  }

  Future<bool> _ensureCameraPermission() async {
    final PermissionStatus s = await Permission.camera.request();
    if (s.isGranted) return true;
    if (!mounted) return false;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      content: const Text('Camera permission denied'),
      backgroundColor: AppColors.error,
      action: SnackBarAction(
        label: 'Settings',
        textColor: AppColors.textInverse,
        onPressed: openAppSettings,
      ),
    ));
    return false;
  }

  @override
  Widget build(BuildContext context) {
    final List<ScanRecord> history = sl<GetScanHistoryUseCase>()();
    final int scanCount = history.length;

    return Scaffold(
      backgroundColor: AppColors.background,
      body: CustomScrollView(
        physics: const BouncingScrollPhysics(),
        slivers: <Widget>[
          // ── Hero ──────────────────────────────────────────────────────────
          SliverPersistentHeader(
            pinned: true,
            delegate: _HeroHeaderDelegate(
              expandedHeight: AppSpacing.heroExpandedHeight,
              collapsedHeight: AppSpacing.heroCollapsedHeight,
              scanCount: scanCount,
            ),
          ),
          // ── Body ──────────────────────────────────────────────────────────
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.xl,
              AppSpacing.lg,
              AppSpacing.xl,
              AppSpacing.xl,
            ),
            sliver: SliverList(
              delegate: SliverChildListDelegate(<Widget>[
                ScannerTile(
                  title: 'Scan a card',
                  subtitle: 'Credit / debit card — auto-detect number & expiry',
                  icon: Icons.credit_card_rounded,
                  gradient: AppColors.cardGradient,
                  onTap: _openCardScanner,
                ),
                const SizedBox(height: AppSpacing.md),
                ScannerTile(
                  title: 'Scan a passbook',
                  subtitle: 'Extract account number, IFSC & holder name',
                  icon: Icons.account_balance_rounded,
                  gradient: AppColors.passbookGradient,
                  onTap: _openPassbookScanner,
                  delayMs: 80,
                ),
                const SizedBox(height: AppSpacing.xxl),
                _RecentScansHeader(history: history),
                const SizedBox(height: AppSpacing.sm),
                if (history.isEmpty)
                  _EmptyHistory()
                      .animate(delay: 200.ms)
                      .fadeIn(duration: AppDurations.medium)
                else
                  ...history.take(8).toList().asMap().entries.map(
                        (MapEntry<int, ScanRecord> e) => Padding(
                          padding: const EdgeInsets.only(bottom: AppSpacing.sm),
                          child: _HistoryTile(
                            record: e.value,
                            onDeleted: () => setState(() {}),
                          )
                              .animate(
                                delay: Duration(
                                  milliseconds: 200 +
                                      e.key *
                                          AppDurations.staggerStep.inMilliseconds,
                                ),
                              )
                              .fadeIn(duration: AppDurations.medium)
                              .slideY(
                                begin: 0.1,
                                end: 0,
                                curve: AppDurations.enter,
                              ),
                        ),
                      ),
                const SizedBox(height: AppSpacing.huge),
              ]),
            ),
          ),
        ],
      ),
    );
  }
}

// ── Hero header ─────────────────────────────────────────────────────────────

class _HeroHeaderDelegate extends SliverPersistentHeaderDelegate {
  _HeroHeaderDelegate({
    required this.expandedHeight,
    required this.collapsedHeight,
    required this.scanCount,
  });

  final double expandedHeight;
  final double collapsedHeight;
  final int scanCount;

  @override
  double get minExtent => collapsedHeight;

  @override
  double get maxExtent => expandedHeight;

  @override
  bool shouldRebuild(_HeroHeaderDelegate old) =>
      old.scanCount != scanCount ||
      old.expandedHeight != expandedHeight ||
      old.collapsedHeight != collapsedHeight;

  @override
  Widget build(
    BuildContext context,
    double shrinkOffset,
    bool overlapsContent,
  ) {
    final double progress =
        (shrinkOffset / (expandedHeight - collapsedHeight)).clamp(0.0, 1.0);
    final double expandedProgress = 1.0 - progress;

    return Container(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          colors: AppColors.heroGradient,
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
      ),
      child: Stack(
        clipBehavior: Clip.none,
        children: <Widget>[
          // Parallax decorative blobs — shift upward as header collapses
          Positioned(
            right: -20 + shrinkOffset * 0.15,
            top: -30 + shrinkOffset * 0.3,
            child: Opacity(
              opacity: expandedProgress,
              child: _Blob(
                size: AppSpacing.heroBlobLarge,
                color: AppColors.heroBlob1,
              ),
            ),
          ),
          Positioned(
            left: -16 + shrinkOffset * 0.08,
            bottom: 10 - shrinkOffset * 0.2,
            child: Opacity(
              opacity: expandedProgress,
              child: _Blob(
                size: AppSpacing.heroBlobMedium,
                color: AppColors.heroBlob2,
              ),
            ),
          ),
          Positioned(
            right: 60 - shrinkOffset * 0.05,
            bottom: 30 - shrinkOffset * 0.25,
            child: Opacity(
              opacity: expandedProgress,
              child: _Blob(
                size: AppSpacing.heroBlobSmall,
                color: AppColors.heroBlob3,
              ),
            ),
          ),
          // Collapsed app bar strip — fades in as hero shrinks
          Positioned(
            top: 0,
            left: 0,
            right: 0,
            child: Opacity(
              opacity: progress,
              child: _CollapsedBar(scanCount: scanCount),
            ),
          ),
          // Expanded hero content — fades out as header collapses
          Positioned(
            bottom: 0,
            left: 0,
            right: 0,
            child: Opacity(
              opacity: expandedProgress,
              child: _ExpandedHeroContent(scanCount: scanCount),
            ),
          ),
        ],
      ),
    );
  }
}

class _Blob extends StatelessWidget {
  const _Blob({required this.size, required this.color});

  final double size;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: color,
      ),
    );
  }
}

// Compact strip shown when the hero is fully collapsed.
class _CollapsedBar extends StatelessWidget {
  const _CollapsedBar({required this.scanCount});

  final int scanCount;

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      bottom: false,
      child: SizedBox(
        height: AppSpacing.heroCollapsedHeight,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.xl),
          child: Row(
            children: <Widget>[
              Expanded(
                child: Text(
                  'Scan & extract',
                  style: Theme.of(context).textTheme.titleMedium,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              if (scanCount > 0)
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.sm,
                    vertical: AppSpacing.xxs,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.primarySoft,
                    borderRadius:
                        BorderRadius.circular(AppSpacing.radiusPill),
                  ),
                  child: Text(
                    '$scanCount saved',
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                          color: AppColors.primary,
                          fontWeight: FontWeight.w600,
                        ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

// Full hero content shown when header is expanded.
class _ExpandedHeroContent extends StatelessWidget {
  const _ExpandedHeroContent({required this.scanCount});

  final int scanCount;

  @override
  Widget build(BuildContext context) {
    final TextTheme t = Theme.of(context).textTheme;
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(
          AppSpacing.xl,
          AppSpacing.lg,
          AppSpacing.xl,
          AppSpacing.xl,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            // Greeting with wave-emoji bob
            Row(
              children: <Widget>[
                Text(
                  'Hello there ',
                  style: t.bodyMedium?.copyWith(color: AppColors.textSecondary),
                ),
                // Wave emoji has a gentle tilt wiggle on load
                Text('👋', style: t.bodyMedium)
                    .animate(
                      onPlay: (AnimationController c) => c.repeat(
                        reverse: true,
                        count: 4,
                      ),
                    )
                    .rotate(
                      begin: -0.05,
                      end: 0.15,
                      duration: AppDurations.waveWiggle,
                      curve: Curves.easeInOut,
                    ),
              ],
            )
                .animate()
                .fadeIn(duration: AppDurations.medium)
                .slideY(begin: -0.15, end: 0, curve: AppDurations.enter),
            const SizedBox(height: 6),
            // Main headline — staggered word reveal via shimmer then settle
            Text(
              'Scan & extract\ncard and passbook data',
              style: t.headlineLarge?.copyWith(
                fontSize: 26,
                color: AppColors.textPrimary,
                height: 1.25,
              ),
            )
                .animate(delay: 80.ms)
                .fadeIn(duration: AppDurations.long)
                .slideY(
                  begin: 0.15,
                  end: 0,
                  curve: AppDurations.enter,
                ),
            const SizedBox(height: AppSpacing.md),
            // Stats chip — only rendered when there are scans to show
            if (scanCount > 0)
              _StatsChip(count: scanCount)
                  .animate(delay: 200.ms)
                  .fadeIn(duration: AppDurations.medium)
                  .scale(
                    begin: const Offset(0.90, 0.90),
                    end: const Offset(1, 1),
                    curve: AppDurations.emphasized,
                  ),
          ],
        ),
      ),
    );
  }
}

class _StatsChip extends StatelessWidget {
  const _StatsChip({required this.count});

  final int count;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: AppSpacing.statsChipHeight,
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.sm,
        vertical: AppSpacing.xxs,
      ),
      decoration: BoxDecoration(
        color: AppColors.statsChipBg,
        borderRadius: BorderRadius.circular(AppSpacing.radiusPill),
        border: Border.all(color: AppColors.statsChipBorder),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          const Icon(
            Icons.check_circle_outline_rounded,
            color: AppColors.statsChipText,
            size: 14,
          ),
          const SizedBox(width: AppSpacing.xxs),
          Text(
            '$count ${count == 1 ? 'scan' : 'scans'} saved',
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  color: AppColors.statsChipText,
                  fontWeight: FontWeight.w600,
                ),
          ),
        ],
      ),
    );
  }
}

// ── Recent scans header ──────────────────────────────────────────────────────

class _RecentScansHeader extends StatelessWidget {
  const _RecentScansHeader({required this.history});

  final List<ScanRecord> history;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: <Widget>[
        Text(
          'Recent scans',
          style: Theme.of(context)
              .textTheme
              .titleLarge
              ?.copyWith(fontSize: 20),
        )
            .animate(delay: 160.ms)
            .fadeIn(duration: AppDurations.medium),
        const Spacer(),
        // "View all" affordance only visible when capped at 8 but there's more
        if (history.length > 8)
          Text(
            'View all',
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                  color: AppColors.primary,
                  fontWeight: FontWeight.w600,
                ),
          )
              .animate(delay: 180.ms)
              .fadeIn(duration: AppDurations.medium),
      ],
    );
  }
}

// ── Empty history ────────────────────────────────────────────────────────────

class _EmptyHistory extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(AppSpacing.xl),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(AppSpacing.radiusLg),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        children: <Widget>[
          // Pulsing icon with concentric rings
          SizedBox(
            width: 72,
            height: 72,
            child: Stack(
              alignment: Alignment.center,
              children: <Widget>[
                // Outer pulse ring
                Container(
                  width: 72,
                  height: 72,
                  decoration: const BoxDecoration(
                    shape: BoxShape.circle,
                    color: AppColors.emptyPulse,
                  ),
                )
                    .animate(
                      onPlay: (AnimationController c) =>
                          c.repeat(reverse: true),
                    )
                    .scale(
                      begin: const Offset(0.85, 0.85),
                      end: const Offset(1.0, 1.0),
                      duration: AppDurations.emptyPulseCycle,
                      curve: Curves.easeInOut,
                    )
                    .fade(
                      begin: 0.4,
                      end: 1.0,
                      duration: AppDurations.emptyPulseCycle,
                      curve: Curves.easeInOut,
                    ),
                // Icon in the center
                Container(
                  width: 48,
                  height: 48,
                  decoration: BoxDecoration(
                    color: AppColors.primarySoft,
                    borderRadius:
                        BorderRadius.circular(AppSpacing.radiusMd),
                  ),
                  child: const Icon(
                    Icons.history_rounded,
                    color: AppColors.primary,
                    size: 24,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          Text(
            'No scans yet',
            style: Theme.of(context).textTheme.titleMedium,
          ),
          const SizedBox(height: 4),
          Text(
            'Your scanned cards and passbooks will appear here.',
            style: Theme.of(context).textTheme.bodySmall,
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }
}

// ── History tile ─────────────────────────────────────────────────────────────

class _HistoryTile extends StatefulWidget {
  const _HistoryTile({required this.record, required this.onDeleted});

  final ScanRecord record;
  final VoidCallback onDeleted;

  @override
  State<_HistoryTile> createState() => _HistoryTileState();
}

class _HistoryTileState extends State<_HistoryTile> {
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    final bool isCard = widget.record.type == ScanRecordType.card;
    final Color dotColor =
        isCard ? AppColors.cardDot : AppColors.passbookDot;

    return Dismissible(
      key: ValueKey<String>(widget.record.id),
      direction: DismissDirection.endToStart,
      background: _SwipeDeleteBackground(),
      onDismissed: (_) async {
        await sl<DeleteScanUseCase>()(widget.record.id);
        widget.onDeleted();
      },
      child: GestureDetector(
        onTapDown: (_) => setState(() => _pressed = true),
        onTapUp: (_) => setState(() => _pressed = false),
        onTapCancel: () => setState(() => _pressed = false),
        child: AnimatedScale(
          scale: _pressed ? 0.98 : 1.0,
          duration: AppDurations.short,
          curve: AppDurations.enter,
          child: Container(
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.md,
              vertical: AppSpacing.sm,
            ),
            decoration: BoxDecoration(
              color: AppColors.surface,
              borderRadius: BorderRadius.circular(AppSpacing.radiusMd),
              border: Border.all(color: AppColors.border),
              boxShadow: <BoxShadow>[
                BoxShadow(
                  color: AppColors.textPrimary.withValues(alpha: 0.03),
                  blurRadius: 8,
                  offset: const Offset(0, 2),
                ),
              ],
            ),
            child: Row(
              children: <Widget>[
                // Type indicator dot
                Container(
                  width: 6,
                  height: 6,
                  margin: const EdgeInsets.only(right: AppSpacing.sm),
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: dotColor,
                  ),
                ),
                // Icon badge
                Container(
                  width: 42,
                  height: 42,
                  decoration: BoxDecoration(
                    color: isCard ? AppColors.primarySoft : AppColors.accentSoft,
                    borderRadius:
                        BorderRadius.circular(AppSpacing.radiusSm),
                  ),
                  child: Icon(
                    isCard
                        ? Icons.credit_card_rounded
                        : Icons.account_balance_rounded,
                    color: isCard ? AppColors.primary : AppColors.accent,
                    size: 22,
                  ),
                ),
                const SizedBox(width: AppSpacing.sm),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Text(
                        widget.record.summary,
                        style: Theme.of(context).textTheme.titleMedium,
                      ),
                      const SizedBox(height: 2),
                      Text(
                        _formatDate(widget.record.createdAt),
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                    ],
                  ),
                ),
                // Swipe hint icon (static, small — signals dismissible)
                const Icon(
                  Icons.chevron_left_rounded,
                  color: AppColors.textMuted,
                  size: 16,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  String _formatDate(DateTime d) {
    final DateTime now = DateTime.now();
    final Duration diff = now.difference(d);
    if (diff.inMinutes < 1) return 'Just now';
    if (diff.inMinutes < 60) return '${diff.inMinutes}m ago';
    if (diff.inHours < 24) return '${diff.inHours}h ago';
    return '${d.day}/${d.month}/${d.year}';
  }
}

class _SwipeDeleteBackground extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Container(
      alignment: Alignment.centerRight,
      padding: const EdgeInsets.only(right: AppSpacing.lg),
      decoration: BoxDecoration(
        color: AppColors.errorSoft,
        borderRadius: BorderRadius.circular(AppSpacing.radiusMd),
      ),
      child: const Icon(
        Icons.delete_outline_rounded,
        color: AppColors.error,
      ),
    );
  }
}
