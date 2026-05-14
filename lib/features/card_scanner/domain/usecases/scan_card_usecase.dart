import 'dart:io';

import 'package:dartz/dartz.dart';

import '../../../../core/errors/failures.dart';
import '../../../../core/storage/scan_record.dart';
import '../../../history/domain/repositories/scan_history_repository_contract.dart';
import '../entities/card_details.dart';
import '../repositories/card_scanner_repository.dart';

/// Scans an image, returns parsed [CardDetails], and persists a *masked*
/// history record. The full PAN is never written to disk.
class ScanCardUseCase {
  ScanCardUseCase({
    required CardScannerRepository repository,
    required ScanHistoryRepositoryContract history,
  })  : _repository = repository,
        _history = history;

  final CardScannerRepository _repository;
  final ScanHistoryRepositoryContract _history;

  Future<Either<Failure, CardDetails>> call(File image) async {
    final Either<Failure, CardDetails> result =
        await _repository.scanCardFromImage(image);
    return result.fold<Future<Either<Failure, CardDetails>>>(
      (Failure f) async => Left<Failure, CardDetails>(f),
      (CardDetails details) async {
        if (details.isEmpty) {
          return const Left<Failure, CardDetails>(ParseFailure(
            'We couldn’t read any card details. Try a sharper, fully-lit shot of the front of the card.',
          ));
        }
        await _persist(details);
        return Right<Failure, CardDetails>(details);
      },
    );
  }

  Future<void> _persist(CardDetails details) async {
    final String summary = details.hasNumber
        ? '${_brandLabel(details.brand)} •••• ${details.cardNumber!.substring(details.cardNumber!.length - 4)}'
        : 'Card scan';
    if (_history.isDuplicate(summary, within: const Duration(minutes: 5))) {
      return;
    }
    await _history.add(
      ScanRecord(
        id: DateTime.now().microsecondsSinceEpoch.toString(),
        type: ScanRecordType.card,
        createdAt: DateTime.now(),
        summary: summary,
        details: <String, String>{
          if (details.hasNumber) 'Number': details.maskedNumber(),
          if (details.hasExpiry) 'Expiry': details.formattedExpiry,
          if (details.holderName != null) 'Holder': details.holderName!,
          'Brand': _brandLabel(details.brand),
          'Luhn': details.isLuhnValid ? 'Valid' : 'Invalid',
        },
      ),
    );
  }

  String _brandLabel(CardBrand brand) {
    switch (brand) {
      case CardBrand.visa:
        return 'Visa';
      case CardBrand.mastercard:
        return 'Mastercard';
      case CardBrand.amex:
        return 'Amex';
      case CardBrand.discover:
        return 'Discover';
      case CardBrand.rupay:
        return 'RuPay';
      case CardBrand.dinersClub:
        return 'Diners';
      case CardBrand.jcb:
        return 'JCB';
      case CardBrand.unknown:
        return 'Card';
    }
  }
}
