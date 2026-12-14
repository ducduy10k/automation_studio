import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:path/path.dart' as p;
import 'package:riverpod/riverpod.dart';
import 'package:uuid/uuid.dart';

import '../../../core/interfaces/test_case.dart';
import '../../../core/utils/slugify.dart';
import '../../../features/object_repository/models/test_object.dart';
import '../../../runtime/generators/groovy_code_generator.dart';
import '../../../runtime/parsers/groovy_script_parser.dart';
import '../../project_manager/providers/project_provider.dart';

/// Provider for the list of test cases in the current project.
final testCaseListProvider =
    StateNotifierProvider<TestCaseListNotifier, List<TestCase>>((ref) {
  return TestCaseListNotifier(ref);
});

/// Provider for the currently edited test case.
final currentTestCaseProvider =
    StateNotifierProvider<CurrentTestCaseNotifier, TestCase?>((ref) {
  return CurrentTestCaseNotifier(ref);
});

/// Per-tab editor state for a Test Case loaded from filePath.
///
/// This allows multiple test cases to be opened in different workspace tabs
/// without sharing a global singleton state.
final testCaseEditorProvider = AsyncNotifierProviderFamily<
    TestCaseEditorNotifier, TestCaseEditorState, String>(
  TestCaseEditorNotifier.new,
);

@immutable
class TestCaseEditorState {
  const TestCaseEditorState({
    this.testCase,
    this.savedTestCase,
    this.error,
  });

  final TestCase? testCase;
  final TestCase? savedTestCase;
  final String? error;

  bool get isLoaded => testCase != null;

  bool get isDirty {
    final current = testCase;
    final saved = savedTestCase;
    if (current == null || saved == null) return false;
    if (identical(current, saved)) return false;
    return const JsonEncoder().convert(current.toJson()) !=
        const JsonEncoder().convert(saved.toJson());
  }

  TestCaseEditorState copyWith({
    TestCase? testCase,
    TestCase? savedTestCase,
    String? error,
  }) {
    return TestCaseEditorState(
      testCase: testCase ?? this.testCase,
      savedTestCase: savedTestCase ?? this.savedTestCase,
      error: error ?? this.error,
    );
  }
}

class TestCaseEditorNotifier
    extends FamilyAsyncNotifier<TestCaseEditorState, String> {
  @override
  Future<TestCaseEditorState> build(String filePath) async {
    final file = File(filePath);
    if (!await file.exists()) {
      return TestCaseEditorState(error: 'File not found: $filePath');
    }
    try {
      final content = await file.readAsString();
      final json = jsonDecode(content) as Map<String, dynamic>;
      var testCase = TestCase.fromJson(json);

      // Migrate old keyword-driven files to the Groovy-first model.
      if ((testCase.scriptSource?.isEmpty ?? true) && _hasSteps(testCase)) {
        final objects = await _loadObjects();
        const generator = GroovyCodeGenerator();
        final source = generator.generate(
          testCase,
          objectRepository: objects,
        );
        testCase = testCase.copyWith(
          scriptLanguage: ScriptLanguage.groovy,
          scriptSource: source,
        );
      }

      return TestCaseEditorState(testCase: testCase, savedTestCase: testCase);
    } on Exception catch (e) {
      return TestCaseEditorState(error: 'Failed to load test case: $e');
    }
  }

  bool _hasSteps(TestCase testCase) {
    return testCase.steps.isNotEmpty;
  }

  Future<Map<String, TestObject>> _loadObjects() async {
    final project = ref.read(currentProjectProvider);
    if (project == null) return {};
    final dir = Directory(p.join(project.path, 'ObjectRepository'));
    if (!await dir.exists()) return {};

    final objects = <String, TestObject>{};
    await for (final entity in dir.list(recursive: true)) {
      if (entity is File && entity.path.endsWith('.json')) {
        try {
          final content = await entity.readAsString();
          final json = jsonDecode(content) as Map<String, dynamic>;
          final object = TestObject.fromJson(json);
          objects[object.id] = object;
        } on Exception {
          // Ignore malformed object files.
        }
      }
    }
    return objects;
  }

  /// Parses the Groovy [source] and updates both the script and the step list.
  void applyScript(String source, Map<String, TestObject> objects) {
    final current = state.valueOrNull?.testCase;
    if (current == null) return;

    final parser = GroovyScriptParser(objects: objects.values.toList());
    final result = parser.parse(source);

    updateTestCase(
      current.copyWith(
        scriptSource: source,
        scriptLanguage: ScriptLanguage.groovy,
        steps: result.steps,
        imports: result.imports,
      ),
    );
  }

  /// Regenerates the Groovy script from the current step list.
  void syncScriptFromSteps(Map<String, TestObject> objects) {
    final current = state.valueOrNull?.testCase;
    if (current == null) return;

    const generator = GroovyCodeGenerator();
    final source = generator.generate(
      current,
      objectRepository: objects,
    );

    updateTestCase(
      current.copyWith(
        scriptSource: source,
        scriptLanguage: ScriptLanguage.groovy,
      ),
    );
  }

  void updateTestCase(TestCase testCase) {
    final current = state.valueOrNull;
    if (current == null) return;
    state = AsyncValue.data(current.copyWith(testCase: testCase));
  }

  /// Adds a new step at [index] or at the end when [index] is null.
  void addStep(
    String keywordId, {
    int? index,
  }) {
    final current = state.valueOrNull?.testCase;
    if (current == null) return;
    final newStep = TestStep(
      id: const Uuid().v4(),
      keywordId: keywordId,
      parameters: const {},
    );
    final steps = List<TestStep>.from(current.steps);
    if (index == null || index < 0 || index > steps.length) {
      steps.add(newStep);
    } else {
      steps.insert(index, newStep);
    }
    updateTestCase(current.copyWith(steps: steps));
  }

  /// Removes the step matching [stepId].
  void removeStep(String stepId) {
    final current = state.valueOrNull?.testCase;
    if (current == null) return;
    final steps = current.steps.where((s) => s.id != stepId).toList();
    updateTestCase(current.copyWith(steps: steps));
  }

  /// Duplicates the step matching [stepId].
  void duplicateStep(String stepId) {
    final current = state.valueOrNull?.testCase;
    if (current == null) return;
    final steps = current.steps;
    final index = steps.indexWhere((s) => s.id == stepId);
    if (index == -1) return;
    final original = steps[index];
    final copy = TestStep(
      id: const Uuid().v4(),
      keywordId: original.keywordId,
      objectId: original.objectId,
      parameters: Map<String, Object?>.from(original.parameters),
      outputVariable: original.outputVariable,
      timeoutMs: original.timeoutMs,
      failureHandling: original.failureHandling,
      enabled: original.enabled,
      comment: original.comment,
      expectedValue: original.expectedValue,
      condition: original.condition,
    );
    final updated = List<TestStep>.from(steps)..insert(index + 1, copy);
    updateTestCase(current.copyWith(steps: updated));
  }

  /// Moves a step from [oldIndex] to [newIndex].
  void moveStep(int oldIndex, int newIndex) {
    final current = state.valueOrNull?.testCase;
    if (current == null) return;
    final steps = current.steps;
    if (oldIndex < 0 || oldIndex >= steps.length) return;
    if (newIndex < 0 || newIndex > steps.length) return;
    final updated = List<TestStep>.from(steps);
    final step = updated.removeAt(oldIndex);
    // Adjust because the list shrank after removal.
    final insertIndex = newIndex > oldIndex ? newIndex - 1 : newIndex;
    updated.insert(insertIndex, step);
    updateTestCase(current.copyWith(steps: updated));
  }

  /// Updates a single step by applying [update] to the step matching [stepId].
  void updateStep(
    String stepId,
    TestStep Function(TestStep step) update,
  ) {
    final current = state.valueOrNull?.testCase;
    if (current == null) return;
    final steps = current.steps.map((s) {
      return s.id == stepId ? update(s) : s;
    }).toList();
    updateTestCase(current.copyWith(steps: steps));
  }

  /// Toggles the enabled flag of a step.
  void setStepEnabled(String stepId, bool enabled) {
    updateStep(stepId, (s) => s.copyWith(enabled: enabled));
  }

  /// Sets the object id of a step.
  void setStepObject(String stepId, String? objectId) {
    updateStep(stepId, (s) => s.copyWith(objectId: objectId));
  }

  /// Sets a parameter value on a step.
  void setStepParameter(
    String stepId,
    String key,
    Object? value,
  ) {
    updateStep(stepId, (s) {
      final parameters = Map<String, Object?>.from(s.parameters);
      if (value == null) {
        parameters.remove(key);
      } else {
        parameters[key] = value;
      }
      return s.copyWith(parameters: parameters);
    });
  }

  /// Sets the expected value of a step for assertions.
  void setStepExpectedValue(
    String stepId,
    String? value,
  ) {
    updateStep(
      stepId,
      (s) => s.copyWith(expectedValue: value),
    );
  }

  /// Sets the assertion condition of a step.
  void setStepCondition(
    String stepId,
    AssertionCondition? condition,
  ) {
    updateStep(
      stepId,
      (s) => s.copyWith(condition: condition),
    );
  }

  Future<void> save() async {
    final current = state.valueOrNull;
    if (current == null) return;
    final testCase = current.testCase;
    if (testCase == null) return;

    try {
      final file = File(arg);
      await file.writeAsString(
        const JsonEncoder.withIndent('  ').convert(testCase.toJson()),
      );
      state = AsyncValue.data(
          current.copyWith(savedTestCase: testCase, error: null));
    } on Exception catch (e) {
      state = AsyncValue.data(current.copyWith(error: 'Failed to save: $e'));
    }
  }

  void clearError() {
    final current = state.valueOrNull;
    if (current == null) return;
    state = AsyncValue.data(current.copyWith(error: null));
  }
}

class TestCaseListNotifier extends StateNotifier<List<TestCase>> {
  TestCaseListNotifier(this.ref) : super(const []);

  final Ref ref;

  String get _testCasesDir {
    final project = ref.read(currentProjectProvider);
    if (project == null) return '';
    return p.join(project.path, 'TestCases');
  }

  Future<void> loadTestCases() async {
    final dir = Directory(_testCasesDir);
    if (!await dir.exists()) return;

    final cases = <TestCase>[];
    await for (final entity in dir.list(recursive: true)) {
      if (entity is File && entity.path.endsWith('.json')) {
        try {
          final content = await entity.readAsString();
          final json = jsonDecode(content) as Map<String, dynamic>;
          cases.add(TestCase.fromJson(json));
        } on Exception {
          // Ignore malformed files.
        }
      }
    }
    state = cases;
  }

  Future<void> saveTestCase(TestCase testCase) async {
    final dir = Directory(_testCasesDir);
    await dir.create(recursive: true);

    // Remove any existing file for this test case so renames are handled.
    await _deleteTestCaseFileById(testCase.id);

    final fileName = await _uniqueTestCaseFileName(dir, testCase);
    final file = File(p.join(dir.path, fileName));
    await file.writeAsString(
      const JsonEncoder.withIndent('  ').convert(testCase.toJson()),
    );
    await loadTestCases();
  }

  Future<String> _uniqueTestCaseFileName(Directory dir, TestCase testCase) async {
    final base = slugify(testCase.name);
    var candidate = '$base.json';
    if (!await File(p.join(dir.path, candidate)).exists()) {
      return candidate;
    }

    // If the file exists but belongs to this same test case, reuse it.
    try {
      final content = await File(p.join(dir.path, candidate)).readAsString();
      final json = jsonDecode(content) as Map<String, dynamic>;
      if ((json['id'] as String?) == testCase.id) {
        return candidate;
      }
    } on Exception {
      // Ignore and fall through to append suffix.
    }

    // Append a numeric suffix to avoid collisions.
    for (var i = 2; i < 1000; i++) {
      candidate = '${base}_$i.json';
      if (!await File(p.join(dir.path, candidate)).exists()) {
        return candidate;
      }
    }

    // Fallback should never happen in practice.
    return '${base}_${DateTime.now().millisecondsSinceEpoch}.json';
  }

  Future<void> deleteTestCase(String id) async {
    await _deleteTestCaseFileById(id);
    await loadTestCases();
  }

  Future<void> _deleteTestCaseFileById(String id) async {
    final dir = Directory(_testCasesDir);
    if (!await dir.exists()) return;

    await for (final entity in dir.list(recursive: true)) {
      if (entity is! File || !entity.path.endsWith('.json')) continue;
      try {
        final content = await entity.readAsString();
        final json = jsonDecode(content) as Map<String, dynamic>;
        if ((json['id'] as String?) == id) {
          await entity.delete();
          return;
        }
      } on Exception {
        // Ignore malformed files.
      }
    }
  }
}

class CurrentTestCaseNotifier extends StateNotifier<TestCase?> {
  CurrentTestCaseNotifier(this.ref) : super(null);

  final Ref ref;

  void createNew() {
    state = TestCase(
      id: const Uuid().v4(),
      name: 'New Test Case',
      steps: const [],
      scriptLanguage: ScriptLanguage.keywordDriven,
    );
  }

  void load(TestCase testCase) {
    state = testCase;
  }

  void update(TestCase testCase) {
    state = testCase;
  }

  Future<void> save() async {
    final testCase = state;
    if (testCase == null) return;
    await ref.read(testCaseListProvider.notifier).saveTestCase(testCase);
  }

  void close() {
    state = null;
  }
}
