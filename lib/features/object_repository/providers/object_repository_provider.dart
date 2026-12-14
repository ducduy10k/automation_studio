import 'dart:convert';
import 'dart:io';

import 'package:path/path.dart' as p;
import 'package:riverpod/riverpod.dart';

import '../../project_manager/providers/project_provider.dart';
import '../models/test_object.dart';

/// Provider for the object repository of the current project.
///
/// Objects are stored as a real directory tree under `<project>/ObjectRepository/`,
/// e.g. `ObjectRepository/Web/Login Page/btn_login.json`. The [folderPath] of each
/// object is derived from its file location.
final objectRepositoryProvider = StateNotifierProvider<ObjectRepositoryNotifier, List<TestObject>>((ref) {
  return ObjectRepositoryNotifier(ref);
});

class ObjectRepositoryNotifier extends StateNotifier<List<TestObject>> {
  ObjectRepositoryNotifier(this.ref) : super(const []);

  final Ref ref;

  String get _objectsDir {
    final project = ref.read(currentProjectProvider);
    if (project == null) return '';
    return p.join(project.path, 'ObjectRepository');
  }

  /// Loads all objects recursively from the `ObjectRepository` directory tree.
  Future<void> loadObjects() async {
    final dir = Directory(_objectsDir);
    if (!await dir.exists()) return;

    final objects = <TestObject>[];
    await for (final entity in dir.list(recursive: true)) {
      if (entity is! File || !entity.path.endsWith('.json')) continue;

      try {
        final content = await entity.readAsString();
        final json = jsonDecode(content) as Map<String, dynamic>;
        final folderPath = _folderPathFor(entity.path);
        objects.add(
          TestObject.fromJson({
            ...json,
            'folderPath': folderPath,
          }),
        );
      } on Exception {
        // Ignore malformed object files.
      }
    }
    state = objects;
  }

  /// Derives the repository folder path from a file's directory.
  String _folderPathFor(String filePath) {
    final relative = p.relative(p.dirname(filePath), from: _objectsDir);
    return relative == '.' ? '' : relative;
  }

  /// Saves an object to `<ObjectRepository>/<folderPath>/<name>.json`.
  Future<void> saveObject(TestObject object) async {
    final dirPath = p.join(_objectsDir, object.folderPath);
    final dir = Directory(dirPath);
    await dir.create(recursive: true);

    // Remove the old file when the object was renamed.
    final oldObject = findById(object.id);
    if (oldObject != null && oldObject.name != object.name) {
      final oldFile = File(p.join(dirPath, '${oldObject.name}.json'));
      if (await oldFile.exists()) {
        await oldFile.delete();
      }
    }

    // folderPath is derived from the file location, so we do not store it.
    final json = object.toJson()..remove('folderPath');
    final fileName = _uniqueFileName(object);
    final file = File(p.join(dirPath, fileName));
    await file.writeAsString(
      const JsonEncoder.withIndent('  ').convert(json),
    );
    await loadObjects();
  }

  /// Derives a unique file name for [object] based on its display name.
  ///
  /// If another object already occupies `<name>.json`, a numeric suffix is
  /// appended (e.g. `btn_login_2.json`).
  String _uniqueFileName(TestObject object) {
    final base = '${object.name}.json';
    final baseFile = File(p.join(_objectsDir, object.folderPath, base));
    if (!baseFile.existsSync()) return base;

    try {
      final content = baseFile.readAsStringSync();
      final json = jsonDecode(content) as Map<String, dynamic>;
      if (json['id'] == object.id) return base;
    } on Exception {
      // Treat unreadable files as occupied.
    }

    var index = 2;
    while (true) {
      final candidate = '${object.name}_$index.json';
      final candidateFile =
          File(p.join(_objectsDir, object.folderPath, candidate));
      if (!candidateFile.existsSync()) return candidate;

      try {
        final content = candidateFile.readAsStringSync();
        final json = jsonDecode(content) as Map<String, dynamic>;
        if (json['id'] == object.id) return candidate;
      } on Exception {
        // Treat unreadable files as occupied.
      }
      index++;
    }
  }

  /// Deletes the backing file for the object with [id].
  Future<void> deleteObject(String id) async {
    final object = findById(id);
    if (object == null) return;

    final file = File(p.join(_objectsDir, object.folderPath, '${object.name}.json'));
    if (await file.exists()) {
      await file.delete();
    }
    await loadObjects();
  }

  /// Creates a new empty folder inside the repository.
  Future<void> createFolder(String folderPath) async {
    final dir = Directory(p.join(_objectsDir, folderPath));
    await dir.create(recursive: true);
  }

  /// Moves an object to a different folder.
  Future<void> moveObject(String id, String newFolderPath) async {
    final object = findById(id);
    if (object == null) return;

    final oldFile = File(p.join(_objectsDir, object.folderPath, '${object.name}.json'));
    if (!await oldFile.exists()) return;

    final newDir = Directory(p.join(_objectsDir, newFolderPath));
    await newDir.create(recursive: true);
    final fileName = _uniqueFileName(object.copyWith(folderPath: newFolderPath));
    final newFile = File(p.join(newDir.path, fileName));
    await oldFile.rename(newFile.path);

    await saveObject(object.copyWith(folderPath: newFolderPath));
  }

  TestObject? findById(String id) {
    try {
      return state.firstWhere((o) => o.id == id);
    } on StateError {
      return null;
    }
  }

  /// Returns the first object with the same name, folder path and type as
  /// [object], excluding [object] itself. Used for duplicate detection.
  TestObject? findDuplicate(TestObject object) {
    try {
      return state.firstWhere((o) {
        return o.id != object.id &&
            o.name == object.name &&
            o.folderPath == object.folderPath &&
            o.type == object.type;
      });
    } on StateError {
      return null;
    }
  }

  /// Returns the repository as a map keyed by object id.
  Map<String, TestObject> toMap() {
    return {for (final object in state) object.id: object};
  }
}
