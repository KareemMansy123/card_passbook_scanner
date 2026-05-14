import 'dart:io';

import 'package:dartz/dartz.dart';

import '../../../../core/errors/failures.dart';
import '../entities/card_details.dart';

/// Abstract repository that the domain layer depends on.
/// Concrete implementations live in `data/`.
abstract class CardScannerRepository {
  /// Reads OCR text from [image], parses it, and returns the structured
  /// [CardDetails]. Returns a [Failure] on OCR or parsing problems.
  Future<Either<Failure, CardDetails>> scanCardFromImage(File image);
}
