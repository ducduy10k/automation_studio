import 'dart:convert';
import 'dart:io';

import 'package:path/path.dart' as p;
import 'package:riverpod/riverpod.dart';

import '../../project_manager/providers/project_provider.dart';
import '../models/test_suite.dart';

/// Provider for the test suites of the current project.
final testSuiteListProvider = StateNotifierProvider<TestSuiteListNotifier, List<TestSuite>>((ref) {
  return TestSuiteListNotifier(ref);
});

/// Provider for the currently edited test suite.
final currentTestSuiteProvider = StateNotifierProvider<CurrentTestSuiteNotifier, TestSuite?>((ref) {
  return CurrentTestSuiteNotifier(ref);
});

class TestSuiteListNotifier extends StateNotifier<List<TestSuite>> {
  TestSuiteListNotifier(this.ref) : super(const []);

  final Ref ref;

  String get _suitesDir {
    final project = ref.read(currentProjectProvider);
    if (project == null) return '';
    return p.join(project.path, 'TestSuites');
  }

  Future<void> loadSuites() async {
    final dir = Directory(_suitesDir);
    if (!await dir.exists()) return;

    final suites = <TestSuite>[];
    await for (final entity in dir.list(recursive: true)) {
      if (entity is File && entity.path.endsWith('.json')) {
        try {
          final content = await entity.readAsString();
          final json = jsonDecode(content) as Map<String, dynamic>;
          suites.add(TestSuite.fromJson(json));
        } on Exception {
          // Ignore malformed files.
        }
      }
    }
    suites.sort((a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()));
    state = suites;
  }

  Future<void> saveSuite(TestSuite suite) async {
    final dir = Directory(_suitesDir);
    await dir.create(recursive: true);
    final file = File(p.join(dir.path, '${suite.id}.json'));
    await file.writeAsString(
      const JsonEncoder.withIndent('  ').convert(suite.toJson()),
    );
    await loadSuites();
  }

  Future<void> deleteSuite(String id) async {
    final file = File(p.join(_suitesDir, '$id.json'));
    if (await file.exists()) {
      await file.delete();
    }
    await loadSuites();
  }

  Future<void> createFolder(String name) async {
    final dir = Directory(p.join(_suitesDir, name));
    await dir.create(recursive: true);
  }
}

class CurrentTestSuiteNotifier extends StateNotifier<TestSuite?> {
  CurrentTestSuiteNotifier(this.ref) : super(null);

  final Ref ref;

  void createNew() {
    state = TestSuite.create(
      name: 'New Test Suite',
      testCaseIds: const [],
    );
  }

  void load(TestSuite suite) {
    state = suite;
  }

  void update(TestSuite suite) {
    state = suite;
  }

  Future<void> save() async {
    final suite = state;
    if (suite == null) return;
    await ref.read(testSuiteListProvider.notifier).saveSuite(suite);
  }

  void close() {
    state = null;
  }
}
