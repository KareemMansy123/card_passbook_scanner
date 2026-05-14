import 'dart:io';

import 'package:dartz/dartz.dart';

import '../../../../core/errors/failures.dart';
import '../../../../core/storage/scan_record.dart';
import '../../../history/domain/repositories/scan_history_repository_contract.dart';
import '../entities/bank_details.dart';
import '../repositories/passbook_scanner_repository.dart';

class ScanPassbookUseCase {
  ScanPassbookUseCase({
    required PassbookScannerRepository repository,
    required ScanHistoryRepositoryContract history,
  })  : _repository = repository,
        _history = history;

  final PassbookScannerRepository _repository;
  final ScanHistoryRepositoryContract _history;

  Future<Either<Failure, BankDetails>> call(File image) async {
    final Either<Failure, BankDetails> result =
        await _repository.scanPassbookFromImage(image);
    return result.fold<Future<Either<Failure, BankDetails>>>(
      (Failure f) async => Left<Failure, BankDetails>(f),
      (BankDetails details) async {
        if (details.isEmpty) {
          return const Left<Failure, BankDetails>(ParseFailure(
            'No passbook fields detected. Try uploading a clearer image of the first page.',
          ));
        }
        await _persist(details);
        return Right<Failure, BankDetails>(details);
      },
    );
  }

  Future<void> _persist(BankDetails details) async {
    final String summary = details.hasAccount
        ? '${details.bankName ?? 'Account'} •••• ${details.accountNumber!.substring(details.accountNumber!.length - 4)}'
        : (details.bankName ?? 'Passbook scan');
    if (_history.isDuplicate(summary, within: const Duration(minutes: 5))) {
      return;
    }
    await _history.add(
      ScanRecord(
        id: DateTime.now().microsecondsSinceEpoch.toString(),
        type: ScanRecordType.passbook,
        createdAt: DateTime.now(),
        summary: summary,
        details: <String, String>{
          if (details.hasName) 'Holder': details.accountHolderName!,
          if (details.hasAccount) 'Account': details.maskedAccount(),
          if (details.hasIfsc) 'IFSC': details.ifscCode!,
          if (details.bankName != null) 'Bank': details.bankName!,
        },
      ),
    );
  }
}
