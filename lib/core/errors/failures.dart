import 'package:equatable/equatable.dart';

/// Domain-level error type. Presentation maps these to user-facing copy.
abstract class Failure extends Equatable {
  const Failure(this.message);
  final String message;

  @override
  List<Object?> get props => <Object?>[message];
}

class OcrFailure extends Failure {
  const OcrFailure(super.message);
}

class CameraFailure extends Failure {
  const CameraFailure(super.message);
}

class ParseFailure extends Failure {
  const ParseFailure(super.message);
}

class StorageFailure extends Failure {
  const StorageFailure(super.message);
}

class PermissionFailure extends Failure {
  const PermissionFailure(super.message);
}
