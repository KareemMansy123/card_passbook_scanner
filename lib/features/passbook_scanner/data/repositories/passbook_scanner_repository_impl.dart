import 'dart:io';

import 'package:dartz/dartz.dart';

import '../../../../core/errors/failures.dart';
import '../../domain/entities/bank_details.dart';
import '../../domain/parsers/passbook_parser.dart';
import '../../domain/repositories/passbook_scanner_repository.dart';
import '../datasources/passbook_ocr_datasource.dart';

class PassbookScannerRepositoryImpl implements PassbookScannerRepository {
  PassbookScannerRepositoryImpl({
    required PassbookOcrDataSource ocrDataSource,
    required PassbookParser parser,
  })  : _ocrDataSource = ocrDataSource,
        _parser = parser;

  final PassbookOcrDataSource _ocrDataSource;
  final PassbookParser _parser;

  @override
  Future<Either<Failure, BankDetails>> scanPassbookFromImage(File image) async {
    try {
      final String text = await _ocrDataSource.readText(image);
      final BankDetails details = _parser.parse(text);
      return Right<Failure, BankDetails>(details);
    } catch (_) {
      return const Left<Failure, BankDetails>(
        OcrFailure('Failed to read text from the image.'),
      );
    }
  }
}
