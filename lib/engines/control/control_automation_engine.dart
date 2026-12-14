import '../../core/errors/failure.dart';
import '../../core/interfaces/automation_engine.dart';
import '../../core/interfaces/execution_context.dart';

/// No-op engine for control-flow keywords.
///
/// Control keywords (if, else, switch, case, while, forEach) are structural:
/// they are expanded into Groovy control-flow statements by the generator and
/// never executed directly by an engine.
class ControlAutomationEngine implements AutomationEngine {
  @override
  String get id => 'control';

  @override
  String get name => 'Control Flow Engine';

  @override
  List<String> get supportedPlatforms => const [];

  @override
  Future<void> initialize(ExecutionContext context) async {}

  @override
  Future<Object?> execute(String keywordId, Map<String, Object?> parameters) async {
    throw const AutomationFailure(
      message: 'Control keywords cannot be executed directly',
      code: 'CONTROL_KEYWORD_DIRECT_EXECUTION',
    );
  }

  @override
  Future<void> dispose() async {}

  @override
  Future<EngineCheckResult> checkEnvironment() async {
    return const EngineCheckResult(
      ready: true,
      items: [],
    );
  }
}
