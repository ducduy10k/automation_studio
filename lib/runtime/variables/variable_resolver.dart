import 'dart:convert';
import 'dart:io';

import 'package:path/path.dart' as p;

import '../../core/interfaces/execution_context.dart';

/// Resolves variables in test data and locators.
class VariableResolver {
  VariableResolver._();

  static final _variablePattern = RegExp(r'\$\{([^}]+)\}');

  /// Resolves all variable placeholders in a string using the execution context.
  static String resolve(String input, ExecutionContext context) {
    return input.replaceAllMapped(_variablePattern, (match) {
      final name = match.group(1)?.trim() ?? '';
      if (name.isEmpty) return match.group(0) ?? '';
      final value = context.getVariable(name);
      return value?.toString() ?? match.group(0) ?? '';
    });
  }

  /// Loads variables from a JSON profile file.
  static Future<Map<String, Object?>> loadProfile(
    String projectPath,
    String profileName,
  ) async {
    final file = File(p.join(projectPath, 'Profiles', '$profileName.json'));
    if (!await file.exists()) return {};

    final content = await file.readAsString();
    final json = jsonDecode(content) as Map<String, dynamic>;
    return json;
  }
}
