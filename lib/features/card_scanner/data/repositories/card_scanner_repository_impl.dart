import 'dart:io';

import 'package:dartz/dartz.dart';

import '../../../../core/errors/failures.dart';
import '../../domain/entities/card_details.dart';
import '../../domain/parsers/card_parser.dart';
import '../../domain/repositories/card_scanner_repository.dart';
import '../datasources/card_ocr_datasource.dart';

class CardScannerRepositoryImpl implements CardScannerRepository {
  CardScannerRepositoryImpl({
    required CardOcrDataSource ocrDataSource,
    required CardParser parser,
  })  : _ocrDataSource = ocrDataSource,
        _parser = parser;

  final CardOcrDataSource _ocrDataSource;
  final CardParser _parser;

  @override
  Future<Either<Failure, CardDetails>> scanCardFromImage(File image) async {
    try {
      final String text = await _ocrDataSource.readText(image);
      final CardDetails details = _parser.parse(text);
      return Right<Failure, CardDetails>(details);
    } catch (_) {
      // Intentionally swallow the underlying exception text: it can include
      // file paths or OCR buffer fragments that we don't want surfaced.
      return const Left<Failure, CardDetails>(
        OcrFailure('Failed to read text from the image.'),
      );
    }
  }
}
