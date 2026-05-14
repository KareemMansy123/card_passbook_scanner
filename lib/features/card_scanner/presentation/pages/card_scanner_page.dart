import 'dart:io';

import 'package:camera/camera.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:image_picker/image_picker.dart';

import '../../../../core/di/injector.dart';
import '../../../../core/services/image_cropper_service.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_durations.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../shared/widgets/primary_button.dart';
import '../../../../shared/widgets/scanner_frame.dart';
import '../../domain/usecases/scan_card_usecase.dart';
import '../bloc/card_scanner_bloc.dart';
import '../bloc/card_scanner_event.dart';
import '../bloc/card_scanner_state.dart';
import 'card_result_page.dart';

const double _kCardAspectRatio = 1.586;

class CardScannerPage extends StatelessWidget {
  const CardScannerPage({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocProvider<CardScannerBloc>(
      create: (_) => CardScannerBloc(scanCard: sl<ScanCardUseCase>()),
      child: const _CardScannerView(),
    );
  }
}

class _CardScannerView extends StatefulWidget {
  const _CardScannerView();

  @override
  State<_CardScannerView> createState() => _CardScannerViewState();
}

class _CardScannerViewState extends State<_CardScannerView>
    with SingleTickerProviderStateMixin {
  CameraController? _controller;
  Future<void>? _initFuture;
  bool _flashOn = false;
  bool _showCaptureFlash = false;
  late final AnimationController _flashController;

  @override
  void initState() {
    super.initState();
    _flashController = AnimationController(
      vsync: this,
      duration: AppDurations.captureFlash,
    );
    _initFuture = _initCamera();
  }

  Future<void> _initCamera() async {
    try {
      final List<CameraDescription> cameras = await availableCameras();
      if (cameras.isEmpty) return;
      final CameraDescription back = cameras.firstWhere(
        (CameraDescription c) => c.lensDirection == CameraLensDirection.back,
        orElse: () => cameras.first,
      );
      final CameraController c = CameraController(
        back,
        ResolutionPreset.high,
        enableAudio: false,
      );
      await c.initialize();
      if (!mounted) return;
      setState(() => _controller = c);
    } catch (_) {
      rethrow;
    }
  }

  @override
  void dispose() {
    _flashController.dispose();
    _controller?.dispose();
    super.dispose();
  }

  Future<void> _capture() async {
    final CameraController? c = _controller;
    if (c == null || !c.value.isInitialized) return;
    final Size previewSize = MediaQuery.of(context).size;

    // Haptic + visual flash on tap.
    HapticFeedback.mediumImpact();
    setState(() => _showCaptureFlash = true);
    await _flashController.forward(from: 0);
    if (mounted) setState(() => _showCaptureFlash = false);

    try {
      final XFile shot = await c.takePicture();
      if (!mounted) return;
      final Rect frameRect = computeFrameRect(
        previewSize: previewSize,
        aspectRatio: _kCardAspectRatio,
      );
      final File cropped = await sl<ImageCropperService>().cropToFrame(
        source: File(shot.path),
        frameOnScreen: frameRect,
        previewOnScreen: previewSize,
      );
      if (!mounted) return;
      context.read<CardScannerBloc>().add(CardScanRequested(cropped));
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Capture failed')),
      );
    }
  }

  Future<void> _pickFromGallery() async {
    final ImagePicker picker = ImagePicker();
    final XFile? file =
        await picker.pickImage(source: ImageSource.gallery, imageQuality: 95);
    if (!mounted || file == null) return;
    context.read<CardScannerBloc>().add(CardScanRequested(File(file.path)));
  }

  Future<void> _toggleFlash() async {
    final CameraController? c = _controller;
    if (c == null) return;
    final bool next = !_flashOn;
    await c.setFlashMode(next ? FlashMode.torch : FlashMode.off);
    setState(() => _flashOn = next);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.cameraBackground,
      extendBodyBehindAppBar: true,
      appBar: _buildAppBar(),
      body: BlocListener<CardScannerBloc, CardScannerState>(
        listenWhen: (CardScannerState prev, CardScannerState next) =>
            prev.status != next.status,
        listener: (BuildContext context, CardScannerState state) {
          if (state.status == CardScannerStatus.success) {
            Navigator.of(context).pushReplacement(MaterialPageRoute<void>(
              builder: (_) => CardResultPage(
                details: state.details!,
                imageFile: state.imageFile,
              ),
            ));
          } else if (state.status == CardScannerStatus.failure) {
            ScaffoldMessenger.of(context).showSnackBar(SnackBar(
              content: Text(state.errorMessage ?? 'Scan failed'),
              backgroundColor: AppColors.error,
            ));
          }
        },
        child: FutureBuilder<void>(
          future: _initFuture,
          builder: (BuildContext context, AsyncSnapshot<void> snap) {
            if (snap.connectionState != ConnectionState.done) {
              return _buildLoadingState();
            }
            if (snap.hasError || _controller == null) {
              return _NoCameraFallback(onPickGallery: _pickFromGallery);
            }
            return Stack(
              fit: StackFit.expand,
              children: <Widget>[
                CameraPreview(_controller!),
                const ScannerFrame(
                  aspectRatio: _kCardAspectRatio,
                  label: 'Align the front of your card inside the frame',
                ),
                _CaptureBar(
                  flashOn: _flashOn,
                  onCapture: _capture,
                  onPickGallery: _pickFromGallery,
                  onToggleFlash: _toggleFlash,
                ),
                // White flash overlay on capture.
                if (_showCaptureFlash)
                  Positioned.fill(
                    child: AnimatedBuilder(
                      animation: _flashController,
                      builder: (BuildContext _, Widget? __) {
                        return ColoredBox(
                          color: AppColors.captureFlash
                              .withValues(alpha: (1 - _flashController.value) * 0.4),
                        );
                      },
                    ),
                  ),
                BlocBuilder<CardScannerBloc, CardScannerState>(
                  buildWhen: (CardScannerState p, CardScannerState n) =>
                      p.status != n.status,
                  builder: (BuildContext c, CardScannerState s) {
                    if (s.status != CardScannerStatus.processing) {
                      return const SizedBox.shrink();
                    }
                    return const _ProcessingOverlay(label: 'Reading card…');
                  },
                ),
              ],
            );
          },
        ),
      ),
    );
  }

  PreferredSizeWidget _buildAppBar() {
    return AppBar(
      backgroundColor: Colors.transparent,
      elevation: 0,
      iconTheme: const IconThemeData(color: AppColors.cameraTextStrong),
      title: const Text(
        'Scan card',
        style: TextStyle(
          color: AppColors.cameraTextStrong,
          fontWeight: FontWeight.w600,
          fontSize: 17,
        ),
      ),
    );
  }

  Widget _buildLoadingState() {
    return const Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          CircularProgressIndicator(
            color: AppColors.cameraTextStrong,
            strokeWidth: 2,
          ),
          SizedBox(height: AppSpacing.md),
          Text(
            'Starting camera…',
            style: TextStyle(color: AppColors.cameraTextMuted, fontSize: 14),
          ),
        ],
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Bottom capture bar — premium layout with clear hierarchy.
// ---------------------------------------------------------------------------

class _CaptureBar extends StatelessWidget {
  const _CaptureBar({
    required this.flashOn,
    required this.onCapture,
    required this.onPickGallery,
    required this.onToggleFlash,
  });

  final bool flashOn;
  final VoidCallback onCapture;
  final VoidCallback onPickGallery;
  final VoidCallback onToggleFlash;

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: Alignment.bottomCenter,
      child: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.xl,
            AppSpacing.lg,
            AppSpacing.xl,
            AppSpacing.xl,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              // Divider line.
              Container(
                height: 1,
                color: AppColors.cameraDivider,
                margin: const EdgeInsets.only(bottom: AppSpacing.lg),
              ),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: <Widget>[
                  // Gallery button.
                  _GlassIconButton(
                    icon: Icons.photo_library_rounded,
                    onTap: onPickGallery,
                    tooltip: 'Gallery',
                  ),
                  // Capture button — primary action.
                  _CaptureButton(onTap: onCapture),
                  // Flash toggle.
                  _GlassIconButton(
                    icon: flashOn
                        ? Icons.flash_on_rounded
                        : Icons.flash_off_rounded,
                    onTap: onToggleFlash,
                    tooltip: flashOn ? 'Flash on' : 'Flash off',
                    active: flashOn,
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    )
        .animate()
        .fadeIn(
          delay: AppDurations.medium,
          duration: AppDurations.long,
          curve: AppDurations.enter,
        )
        .slideY(begin: 0.3, end: 0, curve: AppDurations.emphasized);
  }
}

class _CaptureButton extends StatefulWidget {
  const _CaptureButton({required this.onTap});

  final VoidCallback onTap;

  @override
  State<_CaptureButton> createState() => _CaptureButtonState();
}

class _CaptureButtonState extends State<_CaptureButton> {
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
        scale: _pressed ? 0.92 : 1.0,
        duration: AppDurations.short,
        curve: AppDurations.enter,
        child: Container(
          width: AppSpacing.captureButtonSize,
          height: AppSpacing.captureButtonSize,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            // Outer ring with gradient stroke effect.
            gradient: const LinearGradient(
              colors: AppColors.cardGradient,
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
            boxShadow: <BoxShadow>[
              BoxShadow(
                color: AppColors.primary.withValues(alpha: 0.5),
                blurRadius: 24,
                spreadRadius: 2,
              ),
            ],
          ),
          child: Padding(
            padding: const EdgeInsets.all(AppSpacing.xxs),
            child: Container(
              decoration: const BoxDecoration(
                shape: BoxShape.circle,
                color: AppColors.cameraTextStrong,
              ),
              child: const Icon(
                Icons.camera_alt_rounded,
                color: AppColors.primary,
                size: 28,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _GlassIconButton extends StatefulWidget {
  const _GlassIconButton({
    required this.icon,
    required this.onTap,
    this.tooltip,
    this.active = false,
  });

  final IconData icon;
  final VoidCallback onTap;
  final String? tooltip;
  final bool active;

  @override
  State<_GlassIconButton> createState() => _GlassIconButtonState();
}

class _GlassIconButtonState extends State<_GlassIconButton> {
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    final Color iconColor = widget.active
        ? AppColors.primary
        : AppColors.cameraTextStrong;

    return GestureDetector(
      onTapDown: (_) => setState(() => _pressed = true),
      onTapUp: (_) {
        setState(() => _pressed = false);
        widget.onTap();
      },
      onTapCancel: () => setState(() => _pressed = false),
      child: AnimatedScale(
        scale: _pressed ? 0.88 : 1.0,
        duration: AppDurations.short,
        curve: AppDurations.enter,
        child: Container(
          width: AppSpacing.actionButtonSize,
          height: AppSpacing.actionButtonSize,
          decoration: BoxDecoration(
            color: widget.active
                ? AppColors.primary.withValues(alpha: 0.18)
                : AppColors.cameraGlassFill,
            shape: BoxShape.circle,
            border: Border.all(
              color: widget.active
                  ? AppColors.primary.withValues(alpha: 0.5)
                  : AppColors.glassStroke,
            ),
          ),
          child: Icon(widget.icon, color: iconColor, size: 22),
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Processing overlay — blurred card-shaped skeleton.
// ---------------------------------------------------------------------------

class _ProcessingOverlay extends StatelessWidget {
  const _ProcessingOverlay({required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    return Positioned.fill(
      child: ColoredBox(
        color: AppColors.scrim,
        child: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              // Pulsing card skeleton.
              AspectRatio(
                aspectRatio: _kCardAspectRatio,
                child: Container(
                  margin: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.xxl,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.processingCard,
                    borderRadius: BorderRadius.circular(AppSpacing.radiusXl),
                  ),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(AppSpacing.radiusXl),
                    child: Container(
                      decoration: const BoxDecoration(
                        gradient: LinearGradient(
                          colors: AppColors.cardSheen,
                          begin: Alignment.centerLeft,
                          end: Alignment.centerRight,
                        ),
                      ),
                    )
                        .animate(
                          onPlay: (AnimationController c) => c.repeat(),
                        )
                        .shimmer(
                          duration: AppDurations.sheenSweep,
                          color: AppColors.shimmerHighlight,
                        ),
                  ),
                ),
              )
                  .animate(
                    onPlay: (AnimationController c) =>
                        c.repeat(reverse: true),
                  )
                  .scaleXY(
                    begin: 0.98,
                    end: 1.0,
                    duration: AppDurations.processingPulse,
                    curve: Curves.easeInOut,
                  ),
              const SizedBox(height: AppSpacing.lg),
              // Spinner + label.
              const SizedBox(
                width: AppSpacing.lg,
                height: AppSpacing.lg,
                child: CircularProgressIndicator(
                  color: AppColors.cameraTextStrong,
                  strokeWidth: 2,
                ),
              ),
              const SizedBox(height: AppSpacing.sm),
              Text(
                label,
                style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                      color: AppColors.cameraTextMuted,
                    ),
              )
                  .animate(
                    onPlay: (AnimationController c) => c.repeat(reverse: true),
                  )
                  .fadeIn(duration: AppDurations.medium)
                  .then()
                  .fadeOut(duration: AppDurations.medium),
            ],
          ),
        ),
      ),
    )
        .animate()
        .fadeIn(duration: AppDurations.short, curve: AppDurations.enter);
  }
}

// ---------------------------------------------------------------------------
// No-camera fallback.
// ---------------------------------------------------------------------------

class _NoCameraFallback extends StatelessWidget {
  const _NoCameraFallback({required this.onPickGallery});

  final VoidCallback onPickGallery;

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.xl),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: <Widget>[
            const Icon(Icons.no_photography_rounded,
                size: 64, color: AppColors.cameraTextMuted),
            const SizedBox(height: AppSpacing.md),
            const Text(
              'Camera unavailable',
              style: TextStyle(
                color: AppColors.cameraTextStrong,
                fontSize: 18,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: AppSpacing.xs),
            const Text(
              'Pick an image from gallery instead.',
              style: TextStyle(color: AppColors.cameraTextMuted),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: AppSpacing.lg),
            PrimaryButton(
              label: 'Choose from gallery',
              icon: Icons.photo_library_rounded,
              onPressed: onPickGallery,
            ),
          ],
        ),
      ),
    );
  }
}
