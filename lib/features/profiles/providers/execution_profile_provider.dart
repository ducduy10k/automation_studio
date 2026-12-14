import 'dart:convert';
import 'dart:io';

import 'package:path/path.dart' as p;
import 'package:riverpod/riverpod.dart';

import '../../project_manager/providers/project_provider.dart';
import '../models/execution_profile.dart';

/// Provider for the execution profiles of the current project.
final executionProfileListProvider = StateNotifierProvider<ExecutionProfileListNotifier, List<ExecutionProfile>>((ref) {
  return ExecutionProfileListNotifier(ref);
});

class ExecutionProfileListNotifier extends StateNotifier<List<ExecutionProfile>> {
  ExecutionProfileListNotifier(this.ref) : super(const []);

  final Ref ref;

  String get _profilesDir {
    final project = ref.read(currentProjectProvider);
    if (project == null) return '';
    return p.join(project.path, 'Profiles');
  }

  Future<void> loadProfiles() async {
    final dir = Directory(_profilesDir);
    if (!await dir.exists()) return;

    final profiles = <ExecutionProfile>[];
    await for (final entity in dir.list(recursive: false)) {
      if (entity is File && entity.path.endsWith('.json')) {
        try {
          final content = await entity.readAsString();
          final json = jsonDecode(content) as Map<String, dynamic>;
          profiles.add(ExecutionProfile.fromJson(json));
        } on Exception {
          // Ignore malformed files.
        }
      }
    }
    profiles.sort((a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()));
    state = profiles;
  }

  Future<void> saveProfile(ExecutionProfile profile) async {
    final dir = Directory(_profilesDir);
    await dir.create(recursive: true);
    final file = File(p.join(dir.path, '${profile.id}.json'));
    await file.writeAsString(
      const JsonEncoder.withIndent('  ').convert(profile.toJson()),
    );
    await loadProfiles();
  }

  Future<void> deleteProfile(String id) async {
    final file = File(p.join(_profilesDir, '$id.json'));
    if (await file.exists()) {
      await file.delete();
    }
    await loadProfiles();
  }
}
