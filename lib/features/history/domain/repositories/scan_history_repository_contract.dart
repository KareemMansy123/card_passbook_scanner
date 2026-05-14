import 'package:dartz/dartz.dart';

import '../../../../core/errors/failures.dart';
import '../../../../core/storage/scan_record.dart';

/// Domain-side contract for scan history persistence.
/// Hides the Hive implementation from features that consume it.
abstract class ScanHistoryRepositoryContract {
  Future<Either<Failure, Unit>> add(ScanRecord record);
  List<ScanRecord> getAll();
  Future<Either<Failure, Unit>> delete(String id);
  Future<Either<Failure, Unit>> clear();
  bool isDuplicate(String summary, {Duration within});
}
