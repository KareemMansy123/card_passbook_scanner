import 'package:dartz/dartz.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/errors/failures.dart';
import '../../domain/entities/card_details.dart';
import '../../domain/usecases/scan_card_usecase.dart';
import 'card_scanner_event.dart';
import 'card_scanner_state.dart';

class CardScannerBloc extends Bloc<CardScannerEvent, CardScannerState> {
  CardScannerBloc({required ScanCardUseCase scanCard})
      : _scanCard = scanCard,
        super(const CardScannerState()) {
    on<CardScanRequested>(_onScanRequested);
    on<CardScanReset>((_, Emitter<CardScannerState> emit) =>
        emit(const CardScannerState()));
  }

  final ScanCardUseCase _scanCard;

  Future<void> _onScanRequested(
    CardScanRequested event,
    Emitter<CardScannerState> emit,
  ) async {
    emit(state.copyWith(
      status: CardScannerStatus.processing,
      imageFile: event.imageFile,
      clearError: true,
    ));

    final Either<Failure, CardDetails> result =
        await _scanCard(event.imageFile);

    result.fold<void>(
      (Failure failure) => emit(state.copyWith(
        status: CardScannerStatus.failure,
        errorMessage: failure.message,
      )),
      (CardDetails details) => emit(state.copyWith(
        status: CardScannerStatus.success,
        details: details,
      )),
    );
  }
}
