import '../../core/interfaces/execution_context.dart';
import '../../features/object_repository/models/test_object.dart';
import '../variables/variable_resolver.dart';

/// Resolves object IDs to concrete locators for keyword execution.
class ObjectRepositoryResolver {
  ObjectRepositoryResolver(this._objects);

  final Map<String, TestObject> _objects;

  /// Returns the object with the given [id], or null if not found.
  TestObject? get(String id) => _objects[id];

  /// Returns the merged parameters for a step that references an object.
  ///
  /// The object's primary locator is injected as `locator` and `strategy`
  /// unless the step already provides them. All remaining locators are
  /// injected as `fallbackLocators` so the engine can try them if the
  /// primary locator fails.
  ///
  /// If [context] is provided, variable placeholders inside locator values
  /// are resolved before being returned.
  Map<String, Object?> resolveParameters(
    String? objectId,
    Map<String, Object?> parameters, {
    ExecutionContext? context,
  }) {
    final object = objectId == null ? null : _objects[objectId];
    if (object == null) return parameters;

    final locators = _sortedLocators(object);
    if (locators.isEmpty) return parameters;

    final primary = locators.first;
    final fallbacks = locators
        .skip(1)
        .map((l) => {
              'strategy': l.strategy,
              'value': _resolveValue(l.value, context),
            })
        .toList();

    final merged = Map<String, Object?>.of(parameters);
    merged.putIfAbsent('locator', () => _resolveValue(primary.value, context));
    merged.putIfAbsent('strategy', () => primary.strategy);
    if (fallbacks.isNotEmpty) {
      merged.putIfAbsent('fallbackLocators', () => fallbacks);
    }
    return merged;
  }

  String _resolveValue(String value, ExecutionContext? context) {
    if (context == null) return value;
    return VariableResolver.resolve(value, context);
  }

  List<LocatorEntry> _sortedLocators(TestObject object) {
    if (object.locators.isEmpty) return const [];
    final sorted = List<LocatorEntry>.from(object.locators)
      ..sort((a, b) => b.priority.compareTo(a.priority));
    return sorted;
  }
}
