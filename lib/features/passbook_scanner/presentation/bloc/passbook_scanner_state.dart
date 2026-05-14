import 'dart:io';

import 'package:equatable/equatable.dart';

import '../../domain/entities/bank_details.dart';

enum PassbookScannerStatus { idle, processing, success, failure }

class PassbookScannerState extends Equatable {
  const PassbookScannerState({
    this.status = PassbookScannerStatus.idle,
    this.details,
    this.imageFile,
    this.errorMessage,
  });

  final PassbookScannerStatus status;
  final BankDetails? details;
  final File? imageFile;
  final String? errorMessage;

  PassbookScannerState copyWith({
    PassbookScannerStatus? status,
    BankDetails? details,
    File? imageFile,
    String? errorMessage,
    bool clearError = false,
  }) {
    return PassbookScannerState(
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
