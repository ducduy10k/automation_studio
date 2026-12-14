import 'package:equatable/equatable.dart';

/// Base class for all application failures.
///
/// Used instead of raw exceptions to enforce explicit error handling
/// and to keep domain logic free from framework-specific exceptions.
abstract base class Failure extends Equatable implements Exception {
  const Failure({required this.message, this.code, this.details});

  final String message;
  final String? code;
  final Object? details;

  @override
  List<Object?> get props => [message, code, details];
}

/// Failure caused by invalid user input or business rule violation.
final class ValidationFailure extends Failure {
  const ValidationFailure({required super.message, super.code, super.details});
}

/// Failure caused by an external process or tool (e.g. Chrome, Appium).
final class ProcessFailure extends Failure {
  const ProcessFailure({required super.message, super.code, super.details});
}

/// Failure caused by network or protocol communication.
final class NetworkFailure extends Failure {
  const NetworkFailure({required super.message, super.code, super.details});

  factory NetworkFailure.fromException(Object exception, {String? code}) {
    return NetworkFailure(
      message: 'Network error: $exception',
      code: code,
      details: exception,
    );
  }
}

/// Failure caused by file system or storage operations.
final class StorageFailure extends Failure {
  const StorageFailure({required super.message, super.code, super.details});
}

/// Failure caused by automation engine execution.
final class AutomationFailure extends Failure {
  const AutomationFailure({
    required super.message,
    super.code,
    super.details,
    this.screenshotPath,
  });

  final String? screenshotPath;

  @override
  List<Object?> get props => [...super.props, screenshotPath];
}

/// Failure caused by an unexpected internal error.
final class InternalFailure extends Failure {
  const InternalFailure({required super.message, super.code, super.details});
}
