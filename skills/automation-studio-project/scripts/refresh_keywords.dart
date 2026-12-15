// Maintainer: flutter test --no-pub skills/automation-studio-project/scripts/refresh_keywords.dart
import 'dart:convert';
import 'dart:io';
import 'package:flutter_test/flutter_test.dart';
import 'package:automation_studio/runtime/keywords/keyword_registry.dart';

void main() {
  test('export current keyword registry', () {
  KeywordRegistry.initialize();
  final keywords = KeywordRegistry.all.toList()
    ..sort((a, b) => a.id.compareTo(b.id));
  final output = {
    'source': 'Automation Studio canonical KeywordRegistry IDs; see runtime-notes.md for Java runner limitations',
    'keywords': {
      for (final keyword in keywords)
        keyword.id: {
          'description': keyword.description,
          'requiresObject': keyword.requiresObject,
          'returnType': keyword.returnType?.name,
          'parameters': {
            for (final param in keyword.parameters)
              param.name: {
                'type': param.type.name,
                'required': param.required,
                if (param.defaultValue != null) 'default': param.defaultValue,
              },
          },
        },
    },
  };
  File('skills/automation-studio-project/references/keywords.json')
      .writeAsStringSync('${const JsonEncoder.withIndent('  ').convert(output)}\n');
  stdout.writeln('Exported ${keywords.map((k) => k.id).toSet().length} canonical keyword IDs.');
  });
}
