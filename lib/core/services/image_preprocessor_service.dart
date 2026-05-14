import 'dart:io';
import 'dart:ui' show Size;

import 'package:flutter/foundation.dart';
import 'package:image/image.dart' as img;
import 'package:path_provider/path_provider.dart';

/// Pre-processes a card / passbook crop to maximise OCR recognition.
///
/// Real-world card photos suffer from:
///   • Low contrast — embossed digits on glossy patterned backgrounds.
///   • Mixed colour casts — chip, bank logo, hologram.
///   • Low effective resolution — useful digit height after cropping is often
///     20–30 px, below ML Kit's sweet spot.
///
/// The pipeline below addresses each in turn:
///   1. Decode + bake EXIF orientation.
///   2. Resize so the longer edge is ≥ 1600 px (upscale small crops, downscale
///      huge ones to avoid wasted work).
///   3. Convert to grayscale.
///   4. Contrast stretch (per-channel min/max → 0/255).
///   5. Light unsharp mask for edge clarity.
///
/// Returns a JPEG file in temp storage. On any failure returns [source]
/// untouched — preprocessing is a "best effort" boost, not a hard requirement.
abstract class ImagePreprocessorService {
  Future<File> enhanceForOcr(File source);
}

class ImagePreprocessorServiceImpl implements ImagePreprocessorService {
  const ImagePreprocessorServiceImpl();

  @override
  Future<File> enhanceForOcr(File source) async {
    try {
      final Uint8List bytes = await source.readAsBytes();
      final Uint8List? out =
          await compute<Uint8List, Uint8List?>(_enhanceIsolate, bytes);
      if (out == null) return source;
      final Directory dir = await getTemporaryDirectory();
      final File dest = File(
        '${dir.path}/ocr_${DateTime.now().microsecondsSinceEpoch}.jpg',
      );
      await dest.writeAsBytes(out, flush: true);
      return dest;
    } catch (_) {
      return source;
    }
  }
}

/// Visible for tests — runs the pipeline on raw pixels and returns the
/// processed image. Not a behavioural API; only used to assert pipeline
/// invariants (dimensions, channel mode, contrast envelope).
@visibleForTesting
img.Image debugEnhance(img.Image source) => _enhance(source);

Uint8List? _enhanceIsolate(Uint8List bytes) {
  final img.Image? decoded = img.decodeImage(bytes);
  if (decoded == null) return null;
  final img.Image oriented = img.bakeOrientation(decoded);
  final img.Image processed = _enhance(oriented);
  return Uint8List.fromList(img.encodeJpg(processed, quality: 92));
}

img.Image _enhance(img.Image source) {
  // 1. Upscale or downscale so the longer edge sits in a Goldilocks zone.
  //    Going too small makes embossed digits unreadable; going too large
  //    just wastes CPU on the device.
  const int target = 1600;
  final int longer = source.width > source.height ? source.width : source.height;
  img.Image scaled = source;
  if (longer < target || longer > target * 2) {
    final double scale = target / longer;
    final int newW = (source.width * scale).round();
    final int newH = (source.height * scale).round();
    scaled = img.copyResize(
      source,
      width: newW,
      height: newH,
      interpolation: img.Interpolation.cubic,
    );
  }

  // 2. Grayscale removes chroma noise. Embossed PAN digits are dark/light
  //    luminance edges; colour is mostly noise.
  final img.Image gray = img.grayscale(scaled);

  // 3. Contrast stretch — find the 2nd / 98th percentile luminance and
  //    rescale to [0,255]. This is robust to a few specular highlights or
  //    deep shadows that would distort a true min/max stretch.
  _percentileStretch(gray, lowPct: 0.02, highPct: 0.98);

  // 4. A light unsharp mask sharpens digit edges without amplifying noise too
  //    much. Aggressive sharpening hurts OCR more than it helps.
  return _unsharp(gray, amount: 0.6, radius: 1.0);
}

/// In-place contrast stretch between two luminance percentiles.
void _percentileStretch(img.Image gray, {required double lowPct, required double highPct}) {
  // Histogram on the red channel — for a grayscale image r == g == b.
  final List<int> hist = List<int>.filled(256, 0);
  final int total = gray.width * gray.height;
  for (final img.Pixel p in gray) {
    hist[p.r.toInt()] += 1;
  }
  final int lowTarget = (total * lowPct).round();
  final int highTarget = (total * highPct).round();
  int cum = 0;
  int lo = 0;
  int hi = 255;
  for (int v = 0; v < 256; v++) {
    cum += hist[v];
    if (cum >= lowTarget) {
      lo = v;
      break;
    }
  }
  cum = 0;
  for (int v = 0; v < 256; v++) {
    cum += hist[v];
    if (cum >= highTarget) {
      hi = v;
      break;
    }
  }
  if (hi <= lo) return; // Flat image — leave alone.
  final double span = (hi - lo).toDouble();
  for (final img.Pixel p in gray) {
    final double v = ((p.r - lo) * 255.0 / span).clamp(0.0, 255.0);
    final num iv = v.round();
    p
      ..r = iv
      ..g = iv
      ..b = iv;
  }
}

/// Standard unsharp mask: result = src + amount * (src − blur(src)).
img.Image _unsharp(img.Image src, {required double amount, required double radius}) {
  final img.Image blurred = img.gaussianBlur(src.clone(), radius: radius.round());
  final img.Image out = img.Image.from(src);
  for (int y = 0; y < src.height; y++) {
    for (int x = 0; x < src.width; x++) {
      final img.Pixel s = src.getPixel(x, y);
      final img.Pixel b = blurred.getPixel(x, y);
      final double lum = s.r.toDouble();
      final double bl = b.r.toDouble();
      final double sharpened = (lum + amount * (lum - bl)).clamp(0.0, 255.0);
      final int iv = sharpened.round();
      out.setPixelRgba(x, y, iv, iv, iv, 255);
    }
  }
  return out;
}

/// Convenience for tests — assert the processed image has the expected dims.
@visibleForTesting
Size debugSizeOf(img.Image image) => Size(image.width.toDouble(), image.height.toDouble());
