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
import '../../domain/usecases/scan_passbook_usecase.dart';
import '../bloc/passbook_scanner_bloc.dart';
import '../bloc/passbook_scanner_event.dart';
import '../bloc/passbook_scanner_state.dart';
import 'passbook_result_page.dart';

const double _kPassbookAspectRatio = 1.4;

class PassbookScannerPage extends StatelessWidget {
  const PassbookScannerPage({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocProvider<PassbookScannerBloc>(
      create: (_) =>
          PassbookScannerBloc(scanPassbook: sl<ScanPassbookUseCase>()),
      child: const _PassbookScannerView(),
    );
  }
}

class _PassbookScannerView extends StatefulWidget {
  const _PassbookScannerView();

  @override
  State<_PassbookScannerView> createState() => _PassbookScannerViewState();
}

class _PassbookScannerViewState extends State<_PassbookScannerView>
    with SingleTickerProviderStateMixin {
  CameraController? _controller;
  Future<void>? _initFuture;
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

    HapticFeedback.mediumImpact();
    setState(() => _showCaptureFlash = true);
    await _flashController.forward(from: 0);
    if (mounted) setState(() => _showCaptureFlash = false);

    try {
      final XFile shot = await c.takePicture();
      if (!mounted) return;
      final Rect frameRect = computeFrameRect(
        previewSize: previewSize,
        aspectRatio: _kPassbookAspectRatio,
      );
      final File cropped = await sl<ImageCropperService>().cropToFrame(
        source: File(shot.path),
        frameOnScreen: frameRect,
        previewOnScreen: previewSize,
      );
      if (!mounted) return;
      context
          .read<PassbookScannerBloc>()
          .add(PassbookScanRequested(cropped));
    } catch (_) {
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
    context
        .read<PassbookScannerBloc>()
        .add(PassbookScanRequested(File(file.path)));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.cameraBackground,
      extendBodyBehindAppBar: true,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        iconTheme: const IconThemeData(color: AppColors.cameraTextStrong),
        title: const Text(
          'Scan passbook',
          style: TextStyle(
            color: AppColors.cameraTextStrong,
            fontWeight: FontWeight.w600,
            fontSize: 17,
          ),
        ),
      ),
      body: BlocListener<PassbookScannerBloc, PassbookScannerState>(
        listenWhen: (PassbookScannerState p, PassbookScannerState n) =>
            p.status != n.status,
        listener: (BuildContext context, PassbookScannerState state) {
          if (state.status == PassbookScannerStatus.success) {
            Navigator.of(context).pushReplacement(MaterialPageRoute<void>(
              builder: (_) => PassbookResultPage(
                details: state.details!,
                imageFile: state.imageFile,
              ),
            ));
          } else if (state.status == PassbookScannerStatus.failure) {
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
                      style: TextStyle(
                        color: AppColors.cameraTextMuted,
                        fontSize: 14,
                      ),
                    ),
                  ],
                ),
              );
            }
            if (snap.hasError || _controller == null) {
              return _GalleryFallback(onPick: _pickFromGallery);
            }
            return Stack(
              fit: StackFit.expand,
              children: <Widget>[
                CameraPreview(_controller!),
                const ScannerFrame(
                  aspectRatio: _kPassbookAspectRatio,
                  label:
                      'Position the first page of your passbook in the frame',
                ),
                _CaptureBar(
                  onCapture: _capture,
                  onPickGallery: _pickFromGallery,
                ),
                if (_showCaptureFlash)
                  Positioned.fill(
                    child: AnimatedBuilder(
                      animation: _flashController,
                      builder: (BuildContext _, Widget? __) {
                        return ColoredBox(
                          color: AppColors.captureFlash.withValues(
                            alpha: (1 - _flashController.value) * 0.4,
                          ),
                        );
                      },
                    ),
                  ),
                BlocBuilder<PassbookScannerBloc, PassbookScannerState>(
                  buildWhen: (PassbookScannerState p, PassbookScannerState n) =>
                      p.status != n.status,
                  builder: (BuildContext c, PassbookScannerState s) {
                    if (s.status != PassbookScannerStatus.processing) {
                      return const SizedBox.shrink();
                    }
                    return const _ProcessingOverlay(
                      label: 'Reading passbook…',
                      aspectRatio: _kPassbookAspectRatio,
                    );
                  },
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Capture bar.
// ---------------------------------------------------------------------------

class _CaptureBar extends StatelessWidget {
  const _CaptureBar({
    required this.onCapture,
    required this.onPickGallery,
  });

  final VoidCallback onCapture;
  final VoidCallback onPickGallery;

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
              Container(
                height: 1,
                color: AppColors.cameraDivider,
                margin: const EdgeInsets.only(bottom: AppSpacing.lg),
              ),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: <Widget>[
                  _GlassIconButton(
                    icon: Icons.photo_library_rounded,
                    onTap: onPickGallery,
                  ),
                  _CaptureButton(onTap: onCapture, accent: AppColors.accent),
                  // Symmetry spacer — passbook scanner has no flash.
                  const SizedBox(width: AppSpacing.actionButtonSize),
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
  const _CaptureButton({required this.onTap, required this.accent});

  final VoidCallback onTap;
  final Color accent;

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
            gradient: LinearGradient(
              colors: AppColors.passbookGradient,
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
            boxShadow: <BoxShadow>[
              BoxShadow(
                color: AppColors.accent.withValues(alpha: 0.5),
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
              child: Icon(
                Icons.camera_alt_rounded,
                color: widget.accent,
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
  const _GlassIconButton({required this.icon, required this.onTap});

  final IconData icon;
  final VoidCallback onTap;

  @override
  State<_GlassIconButton> createState() => _GlassIconButtonState();
}

class _GlassIconButtonState extends State<_GlassIconButton> {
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
        scale: _pressed ? 0.88 : 1.0,
        duration: AppDurations.short,
        curve: AppDurations.enter,
        child: Container(
          width: AppSpacing.actionButtonSize,
          height: AppSpacing.actionButtonSize,
          decoration: BoxDecoration(
            color: AppColors.cameraGlassFill,
            shape: BoxShape.circle,
            border: Border.all(color: AppColors.glassStroke),
          ),
          child: Icon(widget.icon, color: AppColors.cameraTextStrong, size: 22),
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Processing overlay.
// ---------------------------------------------------------------------------

class _ProcessingOverlay extends StatelessWidget {
  const _ProcessingOverlay({
    required this.label,
    required this.aspectRatio,
  });

  final String label;
  final double aspectRatio;

  @override
  Widget build(BuildContext context) {
    return Positioned.fill(
      child: ColoredBox(
        color: AppColors.scrim,
        child: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              AspectRatio(
                aspectRatio: aspectRatio,
                child: Container(
                  margin:
                      const EdgeInsets.symmetric(horizontal: AppSpacing.xxl),
                  decoration: BoxDecoration(
                    color: AppColors.processingCard,
                    borderRadius:
                        BorderRadius.circular(AppSpacing.radiusXl),
                  ),
                  child: ClipRRect(
                    borderRadius:
                        BorderRadius.circular(AppSpacing.radiusXl),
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
// Gallery fallback.
// ---------------------------------------------------------------------------

class _GalleryFallback extends StatelessWidget {
  const _GalleryFallback({required this.onPick});

  final VoidCallback onPick;

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.xl),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: <Widget>[
            const Icon(Icons.image_search_rounded,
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
              'Upload an image of your passbook instead.',
              style: TextStyle(color: AppColors.cameraTextMuted),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: AppSpacing.lg),
            PrimaryButton(
              label: 'Choose from gallery',
              icon: Icons.photo_library_rounded,
              onPressed: onPick,
            ),
          ],
        ),
      ),
    );
  }
}
