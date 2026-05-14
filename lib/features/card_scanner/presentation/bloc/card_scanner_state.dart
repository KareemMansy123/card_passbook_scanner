import 'dart:io';

import 'package:equatable/equatable.dart';

import '../../domain/entities/card_details.dart';

enum CardScannerStatus { idle, processing, success, failure }

class CardScannerState extends Equatable {
  const CardScannerState({
    this.status = CardScannerStatus.idle,
    this.details,
    this.imageFile,
    this.errorMessage,
  });

  final CardScannerStatus status;
  final CardDetails? details;
  final File? imageFile;
  final String? errorMessage;

  CardScannerState copyWith({
    CardScannerStatus? status,
    CardDetails? details,
    File? imageFile,
    String? errorMessage,
    bool clearError = false,
  }) {
    return CardScannerState(
      status: status ?? this.status,
      details: details ?? this.details,
      imageFile: imageFile ?? this.imageFile,
      errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
    );
  }

  @override
  List<Object?> get props =>
      <Object?>[status, details, imageFile?.path, errorMessage];
}
