import 'package:dartz/dartz.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/errors/failures.dart';
import '../../domain/entities/bank_details.dart';
import '../../domain/usecases/scan_passbook_usecase.dart';
import 'passbook_scanner_event.dart';
import 'passbook_scanner_state.dart';

class PassbookScannerBloc
    extends Bloc<PassbookScannerEvent, PassbookScannerState> {
  PassbookScannerBloc({required ScanPassbookUseCase scanPassbook})
      : _scanPassbook = scanPassbook,
        super(const PassbookScannerState()) {
    on<PassbookScanRequested>(_onScanRequested);
    on<PassbookScanReset>(
      (_, Emitter<PassbookScannerState> emit) =>
          emit(const PassbookScannerState()),
    );
  }

  final ScanPassbookUseCase _scanPassbook;

  Future<void> _onScanRequested(
    PassbookScanRequested event,
    Emitter<PassbookScannerState> emit,
  ) async {
    emit(state.copyWith(
      status: PassbookScannerStatus.processing,
      imageFile: event.imageFile,
      clearError: true,
    ));

    final Either<Failure, BankDetails> result =
        await _scanPassbook(event.imageFile);

    result.fold<void>(
      (Failure failure) => emit(state.copyWith(
        status: PassbookScannerStatus.failure,
        errorMessage: failure.message,
      )),
      (BankDetails details) => emit(state.copyWith(
        status: PassbookScannerStatus.success,
        details: details,
      )),
    );
  }
}
