import 'dart:io';

import 'package:dartz/dartz.dart';

import '../../../../core/errors/failures.dart';
import '../entities/bank_details.dart';

abstract class PassbookScannerRepository {
  Future<Either<Failure, BankDetails>> scanPassbookFromImage(File image);
}
