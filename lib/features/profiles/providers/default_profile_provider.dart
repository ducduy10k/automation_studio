import 'dart:io';

import 'package:path/path.dart' as p;
import 'package:riverpod/riverpod.dart';

import '../../project_manager/providers/project_provider.dart';

/// Provider for the id of the default execution profile in the current project.
///
/// The default id is stored in a small text file under `<project>/Profiles/.default`.
final defaultProfileProvider =
    StateNotifierProvider<DefaultProfileNotifier, String?>((ref) {
  return DefaultProfileNotifier(ref);
});

class DefaultProfileNotifier extends StateNotifier<String?> {
  DefaultProfileNotifier(this.ref) : super(null);

  final Ref ref;

  String get _markerFile {
    final project = ref.read(currentProjectProvider);
    if (project == null) return '';
    return p.join(project.path, 'Profiles', '.default');
  }

  Future<void> load() async {
    final file = File(_markerFile);
    if (!await file.exists()) {
      state = null;
      return;
    }
    try {
      final id = (await file.readAsString()).trim();
      state = id.isEmpty ? null : id;
    } on Exception {
      state = null;
    }
  }

  Future<void> setDefault(String id) async {
    final file = File(_markerFile);
    final dir = Directory(p.dirname(file.path));
    await dir.create(recursive: true);
    await file.writeAsString(id);
    state = id;
  }

  Future<void> clear() async {
    final file = File(_markerFile);
    if (await file.exists()) {
      await file.delete();
    }
    state = null;
  }
}
