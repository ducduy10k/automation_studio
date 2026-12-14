import '../events/event_bus.dart';
import 'automation_engine.dart';

/// Shared context available during test execution.
///
/// Holds variables, engine instances, event bus and configuration
/// so keywords can interact with the running session.
class ExecutionContext {
  ExecutionContext({
    required this.runId,
    required this.profile,
    required this.eventBus,
    Map<String, Object?>? variables,
    Map<String, AutomationEngine>? engines,
  })  : _variables = Map<String, Object?>.of(variables ?? {}),
        _engines = Map<String, AutomationEngine>.of(engines ?? {});

  final String runId;
  final String profile;
  final EventBus eventBus;

  final Map<String, Object?> _variables;
  final Map<String, AutomationEngine> _engines;

  /// Resolves a variable by name.
  Object? getVariable(String name) => _variables[name];

  /// Sets a variable value.
  void setVariable(String name, Object? value) {
    _variables[name] = value;
  }

  /// Returns all current variables as an unmodifiable view.
  Map<String, Object?> get variables => Map.unmodifiable(_variables);

  /// Registers an automation engine.
  void registerEngine(AutomationEngine engine) {
    _engines[engine.id] = engine;
  }

  /// Retrieves an engine by ID.
  AutomationEngine? getEngine(String id) => _engines[id];

  /// Disposes all registered engines.
  Future<void> dispose() async {
    for (final engine in _engines.values) {
      await engine.dispose();
    }
    _engines.clear();
  }
}
