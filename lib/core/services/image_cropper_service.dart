import 'dart:io';
import 'dart:ui' show Rect, Size;

import 'package:flutter/foundation.dart';
import 'package:image/image.dart' as img;
import 'package:path_provider/path_provider.dart';

/// Crops a captured photo to the area visible inside the on-screen scanner
/// frame, so OCR and the result UI only see the card / passbook — not the
/// surrounding hand, table, etc.
///
/// The math:
///   • `CameraPreview` is rendered into a screen rect (`previewSize`) that
///     may have a different aspect ratio than the actual sensor frame.
///     Plugin behaviour is BoxFit.cover-like — the preview is center-cropped
///     to fill the screen rect.
///   • The captured photo is the full sensor frame (`photoSize`).
///   • To go from a screen-space target rect (the scanner-frame window) back
///     to photo pixels we (a) compute the screen-space rect of the preview
///     under cover-fit, (b) translate the target rect to coordinates relative
///     to that preview rect, (c) scale to photo pixels.
///
/// The work runs on an isolate (`compute`) so a 12 MP decode/encode doesn't
/// jank the UI thread.
abstract class ImageCropperService {
  /// Crops [source] to the rectangle that visually corresponds to
  /// [frameOnScreen] inside [previewOnScreen]. Returns a new JPEG file under
  /// the temp directory. If the maths fails or the image can't be decoded,
  /// returns [source] unchanged so the caller falls back to the full image.
  Future<File> cropToFrame({
    required File source,
    required Rect frameOnScreen,
    required Size previewOnScreen,
  });
}

/// Computes the on-screen rectangle that an [AspectRatio] of [aspectRatio]
/// fills when centered inside a [previewSize] box (matches Flutter's
/// `Center` + `AspectRatio` layout — the same layout used by ScannerFrame).
Rect computeFrameRect({
  required Size previewSize,
  required double aspectRatio,
}) {
  double shownW = previewSize.width;
  double shownH = shownW / aspectRatio;
  if (shownH > previewSize.height) {
    shownH = previewSize.height;
    shownW = shownH * aspectRatio;
  }
  final double left = (previewSize.width - shownW) / 2.0;
  final double top = (previewSize.height - shownH) / 2.0;
  return Rect.fromLTWH(left, top, shownW, shownH);
}

/// Plain value object so [compute] can ship parameters across the isolate
/// boundary. The image package's `Rect`/`Size` aren't isolate-safe via the
/// `Flutter` types, so we pass primitives.
@immutable
class _CropParams {
  const _CropParams({
    required this.bytes,
    required this.previewWidth,
    required this.previewHeight,
    required this.frameLeft,
    required this.frameTop,
    required this.frameWidth,
    required this.frameHeight,
  });

  final Uint8List bytes;
  final double previewWidth;
  final double previewHeight;
  final double frameLeft;
  final double frameTop;
  final double frameWidth;
  final double frameHeight;
}

class ImageCropperServiceImpl implements ImageCropperService {
  const ImageCropperServiceImpl();

  @override
  Future<File> cropToFrame({
    required File source,
    required Rect frameOnScreen,
    required Size previewOnScreen,
  }) async {
    try {
      final Uint8List bytes = await source.readAsBytes();
      final Uint8List? out = await compute<_CropParams, Uint8List?>(
        _cropIsolate,
        _CropParams(
          bytes: bytes,
          previewWidth: previewOnScreen.width,
          previewHeight: previewOnScreen.height,
          frameLeft: frameOnScreen.left,
          frameTop: frameOnScreen.top,
          frameWidth: frameOnScreen.width,
          frameHeight: frameOnScreen.height,
        ),
      );
      if (out == null) return source;
      final Directory dir = await getTemporaryDirectory();
      final File dest = File(
        '${dir.path}/cropped_${DateTime.now().microsecondsSinceEpoch}.jpg',
      );
      await dest.writeAsBytes(out, flush: true);
      return dest;
    } catch (_) {
      // Crop is a "nice to have" — if anything fails, fall back to the
      // untouched original so the user still gets a result.
      return source;
    }
  }
}

/// Runs in a background isolate.
Uint8List? _cropIsolate(_CropParams p) {
  final img.Image? decoded = img.decodeImage(p.bytes);
  if (decoded == null) return null;

  // EXIF orientation can leave the raw pixel buffer rotated relative to how
  // the user saw the preview. `bakeOrientation` rewrites pixels so width/
  // height match the visual orientation.
  final img.Image oriented = img.bakeOrientation(decoded);
  final double photoW = oriented.width.toDouble();
  final double photoH = oriented.height.toDouble();
  if (photoW <= 0 || photoH <= 0) return null;

  final double previewW = p.previewWidth;
  final double previewH = p.previewHeight;
  if (previewW <= 0 || previewH <= 0) return null;

  // Cover-fit: scale the photo so it fully covers the preview rect; the side
  // that overflows is center-cropped. We invert that for the mapping.
  final double scale =
      (previewW / photoW) > (previewH / photoH)
          ? previewW / photoW
          : previewH / photoH;
  final double shownW = photoW * scale;
  final double shownH = photoH * scale;
  // Top-left of the photo within the preview rect (negative when cropped).
  final double offsetX = (previewW - shownW) / 2.0;
  final double offsetY = (previewH - shownH) / 2.0;

  // Translate the frame rect from preview space → "shown" space → photo px.
  final double frameXOnShown = p.frameLeft - offsetX;
  final double frameYOnShown = p.frameTop - offsetY;
  final double cropX = frameXOnShown / scale;
  final double cropY = frameYOnShown / scale;
  final double cropW = p.frameWidth / scale;
  final double cropH = p.frameHeight / scale;

  // Clamp to photo bounds — never crop outside the actual pixels.
  final int x = cropX.clamp(0.0, photoW - 1).round();
  final int y = cropY.clamp(0.0, photoH - 1).round();
  final int w = cropW.clamp(1.0, photoW - x).round();
  final int h = cropH.clamp(1.0, photoH - y).round();
  if (w < 32 || h < 32) return null; // Sanity: refuse a microscopic crop.

  final img.Image cropped = img.copyCrop(oriented, x: x, y: y, width: w, height: h);
  return Uint8List.fromList(img.encodeJpg(cropped, quality: 92));
}
