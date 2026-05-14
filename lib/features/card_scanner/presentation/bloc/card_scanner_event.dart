import 'dart:io';

import 'package:equatable/equatable.dart';

abstract class CardScannerEvent extends Equatable {
  const CardScannerEvent();
  @override
  List<Object?> get props => const <Object?>[];
}

class CardScanRequested extends CardScannerEvent {
  const CardScanRequested(this.imageFile);
  final File imageFile;
  @override
  List<Object?> get props => <Object?>[imageFile.path];
}

class CardScanReset extends CardScannerEvent {
  const CardScanReset();
}
