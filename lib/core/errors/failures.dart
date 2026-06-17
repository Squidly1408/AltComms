import 'package:equatable/equatable.dart';

sealed class Failure extends Equatable {
  final String message;
  const Failure(this.message);

  @override
  List<Object?> get props => [message];
}

final class DatabaseFailure extends Failure {
  const DatabaseFailure([super.message = 'A database error occurred.']);
}

final class NotFoundFailure extends Failure {
  const NotFoundFailure([super.message = 'The requested item was not found.']);
}

final class ValidationFailure extends Failure {
  const ValidationFailure([super.message = 'Validation failed.']);
}

final class StorageFailure extends Failure {
  const StorageFailure([super.message = 'A storage error occurred.']);
}

final class TtsFailure extends Failure {
  const TtsFailure([super.message = 'Text-to-speech is unavailable.']);
}

final class PermissionFailure extends Failure {
  const PermissionFailure([super.message = 'Permission was denied.']);
}

final class NetworkFailure extends Failure {
  const NetworkFailure([super.message = 'A network error occurred.']);
}

final class ImportFailure extends Failure {
  const ImportFailure([super.message = 'Failed to import file.']);
}

final class ExportFailure extends Failure {
  const ExportFailure([super.message = 'Failed to export file.']);
}

final class UnknownFailure extends Failure {
  const UnknownFailure([super.message = 'An unknown error occurred.']);
}
