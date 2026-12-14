import 'package:uuid/uuid.dart';

/// Language used to author the test case script.
enum ScriptLanguage { keywordDriven, groovy }

/// A test case composed of ordered steps, metadata and configuration.
class TestCase {
  const TestCase({
    required this.id,
    required this.name,
    this.description,
    this.tags = const [],
    this.profile,
    this.steps = const [],
    this.timeoutMs,
    this.failureHandling = FailureHandling.stopOnFailure,
    this.scriptLanguage = ScriptLanguage.keywordDriven,
    this.scriptSource,
    this.imports = const [],
  });

  final String id;
  final String name;
  final String? description;
  final List<String> tags;
  final String? profile;
  final List<TestStep> steps;
  final int? timeoutMs;
  final FailureHandling failureHandling;
  final ScriptLanguage scriptLanguage;
  final String? scriptSource;

  /// Groovy import statements prepended to [scriptSource] before execution.
  /// When empty, the built-in runner does not add any imports.
  /// Use this when targeting an external runtime that requires imports.
  final List<String> imports;

  factory TestCase.create({
    required String name,
    String? description,
    List<String> tags = const [],
    String? profile,
    List<TestStep> steps = const [],
    ScriptLanguage scriptLanguage = ScriptLanguage.keywordDriven,
    String? scriptSource,
    List<String> imports = const [],
  }) {
    return TestCase(
      id: const Uuid().v4(),
      name: name,
      description: description,
      tags: tags,
      profile: profile,
      steps: steps,
      scriptLanguage: scriptLanguage,
      scriptSource: scriptSource,
      imports: imports,
    );
  }

  TestCase copyWith({
    String? name,
    String? description,
    List<String>? tags,
    String? profile,
    List<TestStep>? steps,
    int? timeoutMs,
    FailureHandling? failureHandling,
    ScriptLanguage? scriptLanguage,
    Object? scriptSource = _sentinel,
    List<String>? imports,
  }) {
    return TestCase(
      id: id,
      name: name ?? this.name,
      description: description ?? this.description,
      tags: tags ?? this.tags,
      profile: profile ?? this.profile,
      steps: steps ?? this.steps,
      timeoutMs: timeoutMs ?? this.timeoutMs,
      failureHandling: failureHandling ?? this.failureHandling,
      scriptLanguage: scriptLanguage ?? this.scriptLanguage,
      scriptSource: scriptSource == _sentinel
          ? this.scriptSource
          : scriptSource as String?,
      imports: imports ?? this.imports,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'description': description,
        'tags': tags,
        'profile': profile,
        'steps': steps.map((s) => s.toJson()).toList(),
        'timeoutMs': timeoutMs,
        'failureHandling': failureHandling.name,
        'scriptLanguage': scriptLanguage.name,
        'scriptSource': scriptSource,
        'imports': imports,
      };

  factory TestCase.fromJson(Map<String, dynamic> json) => TestCase(
        id: json['id'] as String,
        name: json['name'] as String,
        description: json['description'] as String?,
        tags: (json['tags'] as List<dynamic>?)?.cast<String>() ?? const [],
        profile: json['profile'] as String?,
        steps: _parseSteps(json['steps']),
        timeoutMs: json['timeoutMs'] as int?,
        failureHandling: FailureHandling.values.byName(
          (json['failureHandling'] as String?) ?? 'stopOnFailure',
        ),
        scriptLanguage: ScriptLanguage.values.byName(
          (json['scriptLanguage'] as String?) ?? 'keywordDriven',
        ),
        scriptSource: json['scriptSource'] as String?,
        imports: (json['imports'] as List<dynamic>?)
                ?.map((e) => e as String)
                .toList() ??
            const [],
      );

  static List<TestStep> _parseSteps(dynamic value) {
    if (value == null) return const [];
    return (value as List<dynamic>)
        .map((e) => TestStep.fromJson(e as Map<String, dynamic>))
        .toList();
  }
}

/// A single step inside a test case.
class TestStep {
  const TestStep({
    required this.id,
    required this.keywordId,
    this.objectId,
    this.parameters = const {},
    this.outputVariable,
    this.timeoutMs,
    this.failureHandling,
    this.enabled = true,
    this.comment,
    this.expectedValue,
    this.condition,
    this.children = const [],
  });

  final String id;
  final String keywordId;
  final String? objectId;
  final Map<String, Object?> parameters;
  final String? outputVariable;
  final int? timeoutMs;
  final FailureHandling? failureHandling;
  final bool enabled;
  final String? comment;

  /// Expected value for assertions / validations attached to this step.
  final String? expectedValue;

  /// Comparison condition used when [expectedValue] is provided.
  final AssertionCondition? condition;

  /// Nested steps for control-flow keywords (if, else, switch, case, while, ...).
  final List<TestStep> children;

  Map<String, dynamic> toJson() => {
        'id': id,
        'keywordId': keywordId,
        'objectId': objectId,
        'parameters': parameters,
        'outputVariable': outputVariable,
        'timeoutMs': timeoutMs,
        'failureHandling': failureHandling?.name,
        'enabled': enabled,
        'comment': comment,
        'expectedValue': expectedValue,
        'condition': condition?.name,
        'children': children.map((s) => s.toJson()).toList(),
      };

  factory TestStep.fromJson(Map<String, dynamic> json) => TestStep(
        id: json['id'] as String,
        keywordId: json['keywordId'] as String,
        objectId: json['objectId'] as String?,
        parameters: (json['parameters'] as Map<String, dynamic>?)?.map(
              (k, v) => MapEntry(k, v as Object?),
            ) ??
            const {},
        outputVariable: json['outputVariable'] as String?,
        timeoutMs: json['timeoutMs'] as int?,
        failureHandling: json['failureHandling'] == null
            ? null
            : FailureHandling.values.byName(json['failureHandling'] as String),
        enabled: (json['enabled'] as bool?) ?? true,
        comment: json['comment'] as String?,
        expectedValue: json['expectedValue'] as String?,
        condition: json['condition'] == null
            ? null
            : AssertionCondition.values.byName(json['condition'] as String),
        children: TestCase._parseSteps(json['children']),
      );

  TestStep copyWith({
    String? id,
    String? keywordId,
    Object? objectId = _sentinel,
    Map<String, Object?>? parameters,
    Object? outputVariable = _sentinel,
    Object? timeoutMs = _sentinel,
    Object? failureHandling = _sentinel,
    bool? enabled,
    Object? comment = _sentinel,
    Object? expectedValue = _sentinel,
    Object? condition = _sentinel,
    List<TestStep>? children,
  }) {
    return TestStep(
      id: id ?? this.id,
      keywordId: keywordId ?? this.keywordId,
      objectId: objectId == _sentinel ? this.objectId : objectId as String?,
      parameters: parameters ?? this.parameters,
      outputVariable: outputVariable == _sentinel
          ? this.outputVariable
          : outputVariable as String?,
      timeoutMs: timeoutMs == _sentinel ? this.timeoutMs : timeoutMs as int?,
      failureHandling: failureHandling == _sentinel
          ? this.failureHandling
          : failureHandling as FailureHandling?,
      enabled: enabled ?? this.enabled,
      comment: comment == _sentinel ? this.comment : comment as String?,
      expectedValue: expectedValue == _sentinel
          ? this.expectedValue
          : expectedValue as String?,
      condition: condition == _sentinel
          ? this.condition
          : condition as AssertionCondition?,
      children: children ?? this.children,
    );
  }
}

const Object _sentinel = Object();

/// How the runner should behave when a step fails.
enum FailureHandling {
  stopOnFailure,
  continueOnFailure,
  optional,
}

/// Comparison condition for step-level assertions / validations.
enum AssertionCondition {
  equals,
  notEquals,
  contains,
  notContains,
  greaterThan,
  lessThan,
  matchesRegex,
  isEmpty,
  isNotEmpty,
}
