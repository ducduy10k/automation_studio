import '../../core/interfaces/execution_context.dart';
import '../../core/interfaces/keyword.dart';

/// Registry of built-in control-flow keywords.
final Map<String, Keyword> controlKeywords = {
  'control.if': _IfKeyword(),
  'control.else': _ElseKeyword(),
  'control.switch': _SwitchKeyword(),
  'control.case': _CaseKeyword(),
  'control.default': _DefaultKeyword(),
  'control.while': _WhileKeyword(),
  'control.forEach': _ForEachKeyword(),
};

class _IfKeyword with KeywordDefaults implements Keyword {
  @override
  String get id => 'control.if';

  @override
  String get displayName => 'If';

  @override
  String get category => 'Control';

  @override
  String get description =>
      'Executes nested steps only when the condition is true.';

  @override
  List<KeywordParameter> get parameters => const [
        KeywordParameter(
          name: 'condition',
          type: KeywordValueType.string,
          required: true,
          description: 'Groovy boolean expression',
        ),
      ];

  @override
  KeywordValueType? get returnType => null;

  @override
  List<String> get supportedEngineIds => const ['control'];

  @override
  int get defaultTimeoutMs => 0;

  @override
  Future<Object?> execute(
    ExecutionContext context,
    Map<String, Object?> arguments,
  ) async {
    return null;
  }
}

class _ElseKeyword with KeywordDefaults implements Keyword {
  @override
  String get id => 'control.else';

  @override
  String get displayName => 'Else';

  @override
  String get category => 'Control';

  @override
  String get description => 'Executes nested steps when the preceding If is false.';

  @override
  List<KeywordParameter> get parameters => const [];

  @override
  KeywordValueType? get returnType => null;

  @override
  List<String> get supportedEngineIds => const ['control'];

  @override
  int get defaultTimeoutMs => 0;

  @override
  Future<Object?> execute(
    ExecutionContext context,
    Map<String, Object?> arguments,
  ) async {
    return null;
  }
}

class _SwitchKeyword with KeywordDefaults implements Keyword {
  @override
  String get id => 'control.switch';

  @override
  String get displayName => 'Switch';

  @override
  String get category => 'Control';

  @override
  String get description =>
      'Branches execution based on the value of an expression.';

  @override
  List<KeywordParameter> get parameters => const [
        KeywordParameter(
          name: 'expression',
          type: KeywordValueType.string,
          required: true,
          description: 'Groovy expression to evaluate',
        ),
      ];

  @override
  KeywordValueType? get returnType => null;

  @override
  List<String> get supportedEngineIds => const ['control'];

  @override
  int get defaultTimeoutMs => 0;

  @override
  Future<Object?> execute(
    ExecutionContext context,
    Map<String, Object?> arguments,
  ) async {
    return null;
  }
}

class _CaseKeyword with KeywordDefaults implements Keyword {
  @override
  String get id => 'control.case';

  @override
  String get displayName => 'Case';

  @override
  String get category => 'Control';

  @override
  String get description => 'A branch inside a Switch block.';

  @override
  List<KeywordParameter> get parameters => const [
        KeywordParameter(
          name: 'value',
          type: KeywordValueType.string,
          required: true,
          description: 'Value that matches the Switch expression',
        ),
      ];

  @override
  KeywordValueType? get returnType => null;

  @override
  List<String> get supportedEngineIds => const ['control'];

  @override
  int get defaultTimeoutMs => 0;

  @override
  Future<Object?> execute(
    ExecutionContext context,
    Map<String, Object?> arguments,
  ) async {
    return null;
  }
}

class _DefaultKeyword with KeywordDefaults implements Keyword {
  @override
  String get id => 'control.default';

  @override
  String get displayName => 'Default';

  @override
  String get category => 'Control';

  @override
  String get description => 'The fallback branch inside a Switch block.';

  @override
  List<KeywordParameter> get parameters => const [];

  @override
  KeywordValueType? get returnType => null;

  @override
  List<String> get supportedEngineIds => const ['control'];

  @override
  int get defaultTimeoutMs => 0;

  @override
  Future<Object?> execute(
    ExecutionContext context,
    Map<String, Object?> arguments,
  ) async {
    return null;
  }
}

class _WhileKeyword with KeywordDefaults implements Keyword {
  @override
  String get id => 'control.while';

  @override
  String get displayName => 'While';

  @override
  String get category => 'Control';

  @override
  String get description =>
      'Repeats nested steps while the condition remains true.';

  @override
  List<KeywordParameter> get parameters => const [
        KeywordParameter(
          name: 'condition',
          type: KeywordValueType.string,
          required: true,
          description: 'Groovy boolean expression',
        ),
      ];

  @override
  KeywordValueType? get returnType => null;

  @override
  List<String> get supportedEngineIds => const ['control'];

  @override
  int get defaultTimeoutMs => 0;

  @override
  Future<Object?> execute(
    ExecutionContext context,
    Map<String, Object?> arguments,
  ) async {
    return null;
  }
}

class _ForEachKeyword with KeywordDefaults implements Keyword {
  @override
  String get id => 'control.forEach';

  @override
  String get displayName => 'For Each';

  @override
  String get category => 'Control';

  @override
  String get description =>
      'Iterates over a collection and executes nested steps for each item.';

  @override
  List<KeywordParameter> get parameters => const [
        KeywordParameter(
          name: 'collection',
          type: KeywordValueType.string,
          required: true,
          description: 'Groovy collection expression',
        ),
        KeywordParameter(
          name: 'variable',
          type: KeywordValueType.string,
          required: true,
          description: 'Loop variable name',
        ),
      ];

  @override
  KeywordValueType? get returnType => null;

  @override
  List<String> get supportedEngineIds => const ['control'];

  @override
  int get defaultTimeoutMs => 0;

  @override
  Future<Object?> execute(
    ExecutionContext context,
    Map<String, Object?> arguments,
  ) async {
    return null;
  }
}
