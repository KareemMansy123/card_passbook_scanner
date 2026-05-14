import '../../../../core/storage/scan_record.dart';
import '../repositories/scan_history_repository_contract.dart';

class GetScanHistoryUseCase {
  GetScanHistoryUseCase(this._repository);
  final ScanHistoryRepositoryContract _repository;

  List<ScanRecord> call() => _repository.getAll();
}
