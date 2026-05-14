import 'dart:io';

import '../../../../core/services/image_preprocessor_service.dart';
import '../../../../core/services/ocr_service.dart';

/// Thin data-source over [OcrService]. The repository depends on this
/// interface, not on ML Kit directly — easy to swap engines or mock.
abstract class CardOcrDataSource {
  Future<String> readText(File image);
}

/// Runs the captured image through an OCR-targeted preprocessing pass before
/// hitting ML Kit. If the preprocessed pass returns nothing useful, we fall
/// back to a raw pass so we never produce a strictly worse result than the
/// untouched image would have given.
class CardOcrDataSourceImpl implements CardOcrDataSource {
  CardOcrDataSourceImpl(this._ocr, this._preprocessor);

  final OcrService _ocr;
  final ImagePreprocessorService _preprocessor;

  @override
  Future<String> readText(File image) async {
    final File enhanced = await _preprocessor.enhanceForOcr(image);
    final String primary = await _ocr.extractText(enhanced);
    if (primary.trim().isNotEmpty) return primary;
    // Some embossing cases can confuse the contrast stretch (e.g. holographic
    // cards). Retry against the original as a safety net.
    if (identical(enhanced, image)) return primary;
    return _ocr.extractText(image);
  }
}
