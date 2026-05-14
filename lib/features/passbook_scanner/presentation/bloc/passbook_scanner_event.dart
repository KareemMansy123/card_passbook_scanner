import 'dart:io';

import 'package:equatable/equatable.dart';

abstract class PassbookScannerEvent extends Equatable {
  const PassbookScannerEvent();
  @override
  List<Object?> get props => const <Object?>[];
}

class PassbookScanRequested extends PassbookScannerEvent {
  const PassbookScanRequested(this.imageFile);
  final File imageFile;
  @override
  List<Object?> get props => <Object?>[imageFile.path];
}

class PassbookScanReset extends PassbookScannerEvent {
  const PassbookScanReset();
}
