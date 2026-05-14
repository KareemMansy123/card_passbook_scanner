import 'dart:io';

import '../../../../core/services/image_preprocessor_service.dart';
import '../../../../core/services/ocr_service.dart';

abstract class PassbookOcrDataSource {
  Future<String> readText(File image);
}

class PassbookOcrDataSourceImpl implements PassbookOcrDataSource {
  PassbookOcrDataSourceImpl(this._ocr, this._preprocessor);

  final OcrService _ocr;
  final ImagePreprocessorService _preprocessor;

  @override
  Future<String> readText(File image) async {
    final File enhanced = await _preprocessor.enhanceForOcr(image);
    final String primary = await _ocr.extractText(enhanced);
    if (primary.trim().isNotEmpty) return primary;
    if (identical(enhanced, image)) return primary;
    return _ocr.extractText(image);
  }
}
