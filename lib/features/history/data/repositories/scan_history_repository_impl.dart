import 'package:dartz/dartz.dart';

import '../../../../core/errors/failures.dart';
import '../../../../core/storage/scan_history_repository.dart' as storage;
import '../../../../core/storage/scan_record.dart';
import '../../domain/repositories/scan_history_repository_contract.dart';

/// Adapts the storage-level Hive repository to the domain contract,
/// converting raw exceptions into [Failure]s.
class ScanHistoryRepositoryImpl implements ScanHistoryRepositoryContract {
  ScanHistoryRepositoryImpl(this._storage);
  final storage.ScanHistoryRepository _storage;

  @override
  Future<Either<Failure, Unit>> add(ScanRecord record) async {
    try {
      await _storage.add(record);
      return const Right<Failure, Unit>(unit);
    } catch (_) {
      return const Left<Failure, Unit>(
          StorageFailure('Failed to save scan to history.'));
    }
  }

  @override
  List<ScanRecord> getAll() => _storage.getAll();

  @override
  Future<Either<Failure, Unit>> delete(String id) async {
    try {
      await _storage.delete(id);
      return const Right<Failure, Unit>(unit);
    } catch (_) {
      return const Left<Failure, Unit>(
          StorageFailure('Failed to delete scan from history.'));
    }
  }

  @override
  Future<Either<Failure, Unit>> clear() async {
    try {
      await _storage.clear();
      return const Right<Failure, Unit>(unit);
    } catch (_) {
      return const Left<Failure, Unit>(
          StorageFailure('Failed to clear history.'));
    }
  }

  @override
  bool isDuplicate(String summary,
          {Duration within = const Duration(minutes: 5)}) =>
      _storage.isDuplicate(summary, within: within);
}
