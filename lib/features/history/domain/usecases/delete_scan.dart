import 'package:dartz/dartz.dart';

import '../../../../core/errors/failures.dart';
import '../repositories/scan_history_repository_contract.dart';

class DeleteScanUseCase {
  DeleteScanUseCase(this._repository);
  final ScanHistoryRepositoryContract _repository;

  Future<Either<Failure, Unit>> call(String id) => _repository.delete(id);
}
