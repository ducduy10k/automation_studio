import 'package:uuid/uuid.dart';

import '../../core/interfaces/test_case.dart';
import '../../features/object_repository/models/test_object.dart';
import '../../runtime/keywords/keyword_registry.dart';

/// Result of parsing a Groovy script back into editable test-case parts.
class GroovyParseResult {
  const GroovyParseResult({
    this.steps = const [],
    this.imports = const [],
    this.warnings = const [],
  });

  final List<TestStep> steps;
  final List<String> imports;
  final List<String> warnings;
}

/// Parses a Groovy test script back into [TestStep]s so the Manual view can
/// edit the same source of truth as the Script view.
///
/// This parser only understands the subset of Groovy produced by
/// GroovyCodeGenerator. Custom code that cannot be parsed is reported as
/// warnings and ignored by the Manual view.
class GroovyScriptParser {
  GroovyScriptParser({List<TestObject> objects = const []}) : _objects = objects {
    KeywordRegistry.initialize();
  }

  final List<TestObject> _objects;

  static const _namespaceToCategory = {
    'WebUI': 'web',
    'Mobile': 'mobile',
    'API': 'api',
  };

  /// Parameter names for each keyword in the order they appear after the
  /// object argument. This mirrors GroovyCodeGenerator so that parsed steps
  /// round-trip correctly regardless of the Dart-side keyword definitions.
  static const _keywordParameterNames = {
    'web.openBrowser': ['url', 'headless'],
    'web.navigateToUrl': ['url'],
    'web.back': <String>[],
    'web.forward': <String>[],
    'web.refresh': <String>[],
    'web.switchToWindowIndex': ['index'],
    'web.switchToWindowTitle': ['title'],
    'web.switchToWindowUrl': ['url'],
    'web.click': <String>[],
    'web.doubleClick': <String>[],
    'web.rightClick': <String>[],
    'web.setText': ['text'],
    'web.sendKeys': ['text'],
    'web.clearText': <String>[],
    'web.selectOptionByValue': ['value', 'isRegex'],
    'web.selectOptionByLabel': ['label', 'isRegex'],
    'web.selectOptionByIndex': ['index'],
    'web.check': <String>[],
    'web.uncheck': <String>[],
    'web.uploadFile': ['filePath'],
    'web.verifyElementPresent': ['timeout'],
    'web.waitForElementPresent': ['timeout'],
    'web.waitForElementVisible': ['timeout'],
    'web.waitForElementClickable': ['timeout'],
    'web.waitForElementNotPresent': ['timeout'],
    'web.waitForElementNotVisible': ['timeout'],
    'web.waitForPageLoad': ['timeout'],
    'web.delay': ['seconds'],
    'web.takeScreenshot': <String>[],
    'web.closeBrowser': <String>[],
    'mobile.startApplication': ['appPath', 'capabilities'],
    'mobile.startExistingApplication': ['bundleId', 'capabilities'],
    'mobile.closeApplication': <String>[],
    'mobile.tap': ['timeout'],
    'mobile.doubleTap': ['timeout'],
    'mobile.longPress': ['duration', 'timeout'],
    'mobile.dragAndDrop': ['destinationObjectId', 'timeout'],
    'mobile.setText': ['text', 'timeout'],
    'mobile.clearText': ['timeout'],
    'mobile.sendKeys': ['text', 'timeout'],
    'mobile.hideKeyboard': <String>[],
    'mobile.getText': ['timeout'],
    'mobile.getDeviceWidth': <String>[],
    'mobile.getDeviceHeight': <String>[],
    'mobile.getDeviceOrientation': <String>[],
    'mobile.setDeviceOrientation': ['orientation'],
    'mobile.switchToWebView': ['context'],
    'mobile.switchToNativeApp': <String>[],
    'mobile.getCurrentContext': <String>[],
    'mobile.pressBack': <String>[],
    'mobile.openNotifications': <String>[],
    'mobile.executeMobileCommand': ['command', 'arguments'],
    'mobile.verifyElementExist': ['timeout'],
    'mobile.verifyElementPresent': ['timeout'],
    'mobile.verifyElementNotExist': ['timeout'],
    'mobile.verifyElementNotPresent': ['timeout'],
    'mobile.verifyElementVisible': ['timeout'],
    'mobile.verifyElementNotVisible': ['timeout'],
    'mobile.verifyElementText': ['text', 'timeout'],
    'mobile.verifyElementChecked': ['timeout'],
    'mobile.verifyElementNotChecked': ['timeout'],
    'mobile.verifyElementHasAttribute': ['attribute', 'timeout'],
    'mobile.verifyElementNotHasAttribute': ['attribute', 'timeout'],
    'mobile.verifyElementAttributeValue': ['attribute', 'value', 'timeout'],
    'mobile.waitForElementPresent': ['timeout'],
    'mobile.waitForElementNotPresent': ['timeout'],
    'mobile.waitForElementHasAttribute': ['attribute', 'timeout'],
    'mobile.waitForElementNotHasAttribute': ['attribute', 'timeout'],
    'mobile.waitForElementAttributeValue': ['attribute', 'value', 'timeout'],
    'mobile.delay': ['seconds'],
    'mobile.scrollToText': ['text'],
    'mobile.swipe': ['startX', 'startY', 'endX', 'endY'],
    'mobile.swipeWithDuration': ['startX', 'startY', 'endX', 'endY', 'duration'],
    'mobile.takeScreenshot': <String>[],
    'mobile.closeSession': <String>[],
    'api.sendRequest': [
      'method',
      'url',
      'headers',
      'queryParams',
      'body',
      'bodyType',
      'authType',
      'authToken',
      'username',
      'password',
      'apiKeyName',
      'apiKeyValue',
      'apiKeyInHeader',
    ],
    'api.sendSavedRequest': ['requestId'],
    'api.verifyStatusCode': ['expectedStatusCode'],
    'api.verifyResponseContains': ['expectedText'],
    'api.verifyJsonPath': ['jsonPath', 'expectedValue'],
    'api.setVariableFromResponse': ['variableName', 'jsonPath'],
  };

  GroovyParseResult parse(String source) {
    final steps = <TestStep>[];
    final imports = <String>[];
    final warnings = <String>[];

    String? pendingComment;

    final lines = _preprocessLines(_splitLines(source));
    var i = 0;
    while (i < lines.length) {
      final line = lines[i];
      final trimmed = line.trim();
      if (trimmed.isEmpty) {
        i++;
        continue;
      }

      if (trimmed.startsWith('import ')) {
        imports.add(trimmed);
        i++;
        continue;
      }

      if (trimmed.startsWith('//')) {
        final comment = trimmed.substring(2).trim();
        if (!_isHeaderComment(comment)) {
          pendingComment = comment;
        }
        i++;
        continue;
      }

      // Ignore runner log helper calls.
      if (trimmed.startsWith('log.')) {
        i++;
        continue;
      }

      final parseResult = _parseStepAt(lines, i, warnings, pendingComment);
      if (parseResult != null) {
        final finalStep = parseResult.step;
        pendingComment = null;
        if (finalStep != null) {
          steps.add(finalStep);
        }
        i = parseResult.nextIndex;
      } else {
        warnings.add('Line ${i + 1}: unable to parse "$trimmed"');
        i++;
      }
    }

    return GroovyParseResult(
      steps: steps,
      imports: imports,
      warnings: warnings,
    );
  }

  _StepParseResult? _parseStepAt(
    List<String> lines,
    int index,
    List<String> warnings,
    String? pendingComment,
  ) {
    final line = lines[index].trim();

    // Standalone closing braces are consumed by control headers.
    if (line == '}') {
      return _StepParseResult(null, index + 1);
    }

    // Control-flow headers consume a braced block.
    final controlHeader = _matchControlHeader(line);
    if (controlHeader != null) {
      final endIndex = _findMatchingBrace(lines, index);
      if (endIndex == -1) {
        warnings.add('Line ${index + 1}: unclosed control block "$line"');
        return null;
      }
      final bodyLines = lines.sublist(index + 1, endIndex);
      final children = _parseBody(bodyLines, warnings);
      final step = TestStep(
        id: const Uuid().v4(),
        keywordId: controlHeader.keywordId,
        parameters: controlHeader.parameters,
        comment: pendingComment,
        children: children,
      );
      return _StepParseResult(step, endIndex + 1);
    }

    final step = _parseStatement(line, warnings);
    if (step == null) return null;
    final finalStep = pendingComment != null && (step.comment?.isEmpty ?? true)
        ? step.copyWith(comment: pendingComment)
        : step;
    return _StepParseResult(finalStep, index + 1);
  }

  List<TestStep> _parseBody(List<String> lines, List<String> warnings) {
    final steps = <TestStep>[];
    final processedLines = _preprocessLines(lines);
    var i = 0;
    String? pendingComment;
    while (i < processedLines.length) {
      final line = processedLines[i];
      final trimmed = line.trim();
      if (trimmed.isEmpty) {
        i++;
        continue;
      }
      if (trimmed.startsWith('//')) {
        final comment = trimmed.substring(2).trim();
        if (!_isHeaderComment(comment)) {
          pendingComment = comment;
        }
        i++;
        continue;
      }
      if (trimmed.startsWith('log.')) {
        i++;
        continue;
      }
      if (trimmed == 'break' || trimmed == 'continue') {
        i++;
        continue;
      }
      final parseResult = _parseStepAt(processedLines, i, warnings, pendingComment);
      if (parseResult != null) {
        if (parseResult.step != null) {
          steps.add(parseResult.step!);
        }
        pendingComment = null;
        i = parseResult.nextIndex;
      } else {
        warnings.add('Line ${i + 1}: unable to parse "$trimmed"');
        i++;
      }
    }
    return steps;
  }

  _ControlHeader? _matchControlHeader(String line) {
    final ifMatch = RegExp(r'^if\s*\((.*)\)\s*\{$').firstMatch(line);
    if (ifMatch != null) {
      return _ControlHeader(
        'control.if',
        {'condition': ifMatch.group(1)!.trim()},
      );
    }
    if (RegExp(r'^else\s*\{$').hasMatch(line)) {
      return const _ControlHeader('control.else', {});
    }
    final whileMatch = RegExp(r'^while\s*\((.*)\)\s*\{$').firstMatch(line);
    if (whileMatch != null) {
      return _ControlHeader(
        'control.while',
        {'condition': whileMatch.group(1)!.trim()},
      );
    }
    final forMatch = RegExp(r'^for\s*\(\s*(\w+)\s+in\s+(.*)\)\s*\{$')
        .firstMatch(line);
    if (forMatch != null) {
      return _ControlHeader(
        'control.forEach',
        {
          'variable': forMatch.group(1)!.trim(),
          'collection': forMatch.group(2)!.trim(),
        },
      );
    }
    final switchMatch = RegExp(r'^switch\s*\((.*)\)\s*\{$').firstMatch(line);
    if (switchMatch != null) {
      return _ControlHeader(
        'control.switch',
        {'expression': switchMatch.group(1)!.trim()},
      );
    }
    final caseMatch = RegExp(r'^case\s+(.+?):\s*\{$').firstMatch(line);
    if (caseMatch != null) {
      return _ControlHeader(
        'control.case',
        {'value': caseMatch.group(1)!.trim()},
      );
    }
    if (RegExp(r'^default:\s*\{$').hasMatch(line)) {
      return const _ControlHeader('control.default', {});
    }
    return null;
  }

  int _findMatchingBrace(
    List<String> lines,
    int startIndex, {
    int startCharOffset = 0,
  }) {
    var depth = 0;
    for (var i = startIndex; i < lines.length; i++) {
      final line = lines[i];
      final chars = line.split('');
      for (var j = 0; j < chars.length; j++) {
        if (i == startIndex && j < startCharOffset) continue;
        final ch = chars[j];
        if (ch == '{') depth++;
        if (ch == '}') {
          depth--;
          if (depth == 0) return i;
        }
      }
    }
    return -1;
  }

  bool _isHeaderComment(String comment) {
    return comment.startsWith('Generated by') ||
        comment.startsWith('Test case:') ||
        comment.startsWith('Starting:') ||
        comment.startsWith('Finished:');
  }

  List<String> _splitLines(String source) {
    final lines = <String>[];
    var start = 0;
    for (var i = 0; i < source.length; i++) {
      if (source[i] == '\n') {
        lines.add(source.substring(start, i));
        start = i + 1;
      }
    }
    if (start < source.length) {
      lines.add(source.substring(start));
    }
    return lines;
  }

  List<String> _preprocessLines(List<String> lines) {
    final result = <String>[];
    for (final line in lines) {
      final trimmed = line.trim();
      final elseMatch = RegExp(r'^(\}\s*)(else\s*(?:if\s*\([^)]*\))?\s*\{)\s*$')
          .firstMatch(trimmed);
      if (elseMatch != null) {
        result.add(elseMatch.group(1)!);
        result.add(elseMatch.group(2)!);
      } else {
        result.add(line);
      }
    }
    return result;
  }

  TestStep? _parseStatement(String line, List<String> warnings) {
    // Skip leading log.info / log.success / log.warn / log.error calls.
    if (line.startsWith('log.')) return null;

    // Output assignment: def x = WebUI.click(...) or vars.x = API.setVariableFromResponse(...)
    String? outputVariable;
    var statement = line;
    final assignmentMatch = RegExp(r'^def\s+([a-zA-Z_][a-zA-Z0-9_]*)\s*=\s*(.+)$')
        .firstMatch(statement);
    if (assignmentMatch != null) {
      outputVariable = assignmentMatch.group(1);
      statement = assignmentMatch.group(2)!;
    }
    final varsAssignmentMatch = RegExp(r'^vars\.([a-zA-Z_][a-zA-Z0-9_]*)\s*=\s*(.+)$')
        .firstMatch(statement);
    if (varsAssignmentMatch != null) {
      outputVariable = varsAssignmentMatch.group(1);
      statement = varsAssignmentMatch.group(2)!;
    }

    final callMatch =
        RegExp(r'^(WebUI|Mobile|API)\.([a-zA-Z_][a-zA-Z0-9_]*)\s*\((.*)\)\s*$')
            .firstMatch(statement);
    if (callMatch == null) return null;

    final namespace = callMatch.group(1)!;
    final methodName = callMatch.group(2)!;
    final argsString = callMatch.group(3)!;

    final category = _namespaceToCategory[namespace];
    if (category == null) return null;

    final keywordId = '$category.$methodName';
    final args = _parseArgs(argsString);

    // Extract object argument.
    String? objectId;
    final objectIndex =
        args.indexWhere((arg) => arg.trim().startsWith('findTestObject('));
    if (objectIndex != -1) {
      final objectArg = args[objectIndex];
      final objectMatch =
          RegExp("findTestObject\\(\\s*['\"]([^'\"]+)['\"]\\s*\\)")
              .firstMatch(objectArg);
      if (objectMatch != null) {
        final path = objectMatch.group(1)!;
        objectId = _resolveObjectId(path);
        if (objectId == null) {
          warnings.add('Object not found: $path');
        }
      }
      args.removeAt(objectIndex);
    }

    // Extract failure handling.
    FailureHandling? failureHandling;
    if (args.isNotEmpty && args.last.trim().startsWith('FailureHandling.')) {
      final fhName = args.last.trim().substring('FailureHandling.'.length);
      failureHandling = _parseFailureHandling(fhName);
      args.removeLast();
    }

    // Map remaining args to keyword parameters.
    final parameters = <String, Object?>{};
    var paramNames = _keywordParameterNames[keywordId];
    if (keywordId == 'mobile.startApplication' || keywordId == 'mobile.startExistingApplication') {
      final first = args.isEmpty ? null : _parseValue(args.first);
      final legacyPlatform = first is String &&
          (['android', 'ios'].contains(first.toLowerCase()) ||
              first == r'${mobilePlatform}' || first == r'${platform}');
      if (legacyPlatform || args.length >= 3) {
        // Read old scripts, but new scripts obtain the platform from the device.
        args.removeAt(0);
      }
      if (keywordId == 'mobile.startApplication' && args.length == 1 && args.first.trim().startsWith('[')) {
        paramNames = ['capabilities'];
      }
    }
    if (paramNames != null) {
      for (var i = 0; i < args.length && i < paramNames.length; i++) {
        parameters[paramNames[i]] = _parseParamValue(args[i], paramNames[i], warnings);
      }
    } else {
      final keyword = KeywordRegistry.get(keywordId);
      if (keyword != null) {
        final paramDefs = keyword.parameters;
        for (var i = 0; i < args.length && i < paramDefs.length; i++) {
          parameters[paramDefs[i].name] = _parseParamValue(args[i], paramDefs[i].name, warnings);
        }
      } else {
        for (var i = 0; i < args.length; i++) {
          parameters['arg$i'] = _parseValue(args[i]);
        }
      }
    }

    return TestStep(
      id: const Uuid().v4(),
      keywordId: keywordId,
      objectId: objectId,
      parameters: parameters,
      outputVariable: outputVariable,
      failureHandling: failureHandling,
    );
  }

  String? _resolveObjectId(String path) {
    final parts = path.split('/');
    final name = parts.last;
    final folderPath =
        parts.length > 1 ? parts.sublist(0, parts.length - 1).join('/') : '';

    for (final object in _objects) {
      if (object.name == name && object.folderPath == folderPath) {
        return object.id;
      }
    }
    // Fallback: match by name only.
    for (final object in _objects) {
      if (object.name == name) {
        return object.id;
      }
    }
    return null;
  }

  FailureHandling? _parseFailureHandling(String name) {
    return const {
      'STOP_ON_FAILURE': FailureHandling.stopOnFailure,
      'CONTINUE_ON_FAILURE': FailureHandling.continueOnFailure,
      'OPTIONAL': FailureHandling.optional,
    }[name.toUpperCase()];
  }

  List<String> _parseArgs(String argsString) {
    final args = <String>[];
    final current = StringBuffer();
    var inSingleQuote = false;
    var inDoubleQuote = false;
    var escape = false;
    var parenDepth = 0;

    for (final ch in argsString.split('')) {
      if (escape) {
        current.write(ch);
        escape = false;
        continue;
      }
      if (ch == '\\') {
        current.write(ch);
        escape = true;
        continue;
      }
      if (ch == "'" && !inDoubleQuote) {
        inSingleQuote = !inSingleQuote;
        current.write(ch);
        continue;
      }
      if (ch == '"' && !inSingleQuote) {
        inDoubleQuote = !inDoubleQuote;
        current.write(ch);
        continue;
      }
      if (!inSingleQuote && !inDoubleQuote) {
        if (ch == '(' || ch == '[' || ch == '{') {
          parenDepth++;
          current.write(ch);
          continue;
        }
        if (ch == ')' || ch == ']' || ch == '}') {
          parenDepth--;
          current.write(ch);
          continue;
        }
        if (ch == ',' && parenDepth == 0) {
          args.add(current.toString().trim());
          current.clear();
          continue;
        }
      }
      current.write(ch);
    }

    final last = current.toString().trim();
    if (last.isNotEmpty) args.add(last);
    return args;
  }

  Object? _parseValue(String raw) {
    final trimmed = raw.trim();
    if (trimmed == 'null') return null;
    if (trimmed == 'true') return true;
    if (trimmed == 'false') return false;

    if ((trimmed.startsWith("'") && trimmed.endsWith("'")) ||
        (trimmed.startsWith('"') && trimmed.endsWith('"'))) {
      final inner = trimmed.substring(1, trimmed.length - 1);
      return inner
          .replaceAll(r"\'", "'")
          .replaceAll(r'\"', '"')
          .replaceAll(r'\\', r'\');
    }

    if (trimmed.startsWith('vars.')) {
      return r'${' + trimmed.substring(5) + '}';
    }

    final number = num.tryParse(trimmed);
    if (number != null) return number;

    if (trimmed.startsWith('[') && trimmed.endsWith(']')) {
      return _parseCollection(trimmed);
    }

    return trimmed;
  }

  Object? _parseCollection(String raw) {
    final inner = raw.substring(1, raw.length - 1).trim();
    if (inner.isEmpty) return <Object?>[];

    final entries = _parseArgs(inner);
    if (entries.every((e) => e.contains(':'))) {
      final map = <String, Object?>{};
      for (final entry in entries) {
        final colonIndex = entry.indexOf(':');
        final keyRaw = entry.substring(0, colonIndex).trim();
        final valueRaw = entry.substring(colonIndex + 1).trim();
        final key = _parseValue(keyRaw) as String? ?? keyRaw;
        map[key] = _parseValue(valueRaw);
      }
      return map;
    }

    return entries.map(_parseValue).toList();
  }

  Object? _parseParamValue(String raw, String paramName, List<String> warnings) {
    final trimmed = raw.trim();
    final objectMatch =
        RegExp("findTestObject\\(\\s*['\"]([^'\"]+)['\"]\\s*\\)")
            .firstMatch(trimmed);
    if (objectMatch != null) {
      final path = objectMatch.group(1)!;
      final objectId = _resolveObjectId(path);
      if (objectId == null) {
        warnings.add('Object not found: $path');
      }
      return objectId;
    }
    return _parseValue(raw);
  }
}

class _StepParseResult {
  const _StepParseResult(this.step, this.nextIndex);

  final TestStep? step;
  final int nextIndex;
}

class _ControlHeader {
  const _ControlHeader(this.keywordId, this.parameters);

  final String keywordId;
  final Map<String, Object?> parameters;
}
