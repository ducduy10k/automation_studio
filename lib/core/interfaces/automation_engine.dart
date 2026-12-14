import '../errors/failure.dart';
import 'execution_context.dart';

/// Abstract interface for all automation engines.
///
/// Each engine (Web, Mobile, API, Database, Desktop, Performance)
/// implements this interface so the runtime can execute keywords
/// without knowing the underlying protocol.
abstract interface class AutomationEngine {
  /// Unique engine identifier, e.g. `web`, `mobile`, `api`.
  String get id;

  /// Human-readable engine name.
  String get name;

  /// Supported platforms for this engine.
  List<String> get supportedPlatforms;

  /// Initializes the engine with the provided execution context.
  Future<void> initialize(ExecutionContext context);

  /// Executes a single keyword action.
  ///
  /// Returns a typed result or null for void actions.
  Future<Object?> execute(
    String keywordId,
    Map<String, Object?> parameters,
  );

  /// Cleans up resources and terminates the engine session.
  Future<void> dispose();

  /// Checks whether the engine environment is ready.
  Future<EngineCheckResult> checkEnvironment();
}

/// Result of an engine environment check.
final class EngineCheckResult {
  const EngineCheckResult({
    required this.ready,
    required this.items,
  });

  final bool ready;
  final List<EngineCheckItem> items;
}

/// A single environment check item for an engine.
final class EngineCheckItem {
  const EngineCheckItem({
    required this.name,
    required this.ready,
    this.message,
    this.remediation,
  });

  final String name;
  final bool ready;
  final String? message;
  final String? remediation;
}

/// Base exception for engine-specific errors.
final class EngineFailure extends Failure {
  const EngineFailure({
    required super.message,
    super.code,
    super.details,
  });
}
