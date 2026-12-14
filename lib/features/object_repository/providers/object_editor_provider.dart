import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:path/path.dart' as p;
import 'package:riverpod/riverpod.dart';

import '../../project_manager/providers/project_provider.dart';
import '../models/test_object.dart';
import 'object_repository_provider.dart';

/// Per-tab editor state for a Test Object loaded from [filePath].
final objectEditorProvider =
    AsyncNotifierProviderFamily<ObjectEditorNotifier, ObjectEditorState, String>(
  ObjectEditorNotifier.new,
);

@immutable
class ObjectEditorState {
  const ObjectEditorState({
    this.object,
    this.savedObject,
    this.error,
  });

  final TestObject? object;
  final TestObject? savedObject;
  final String? error;

  bool get isLoaded => object != null;

  bool get isDirty {
    final current = object;
    final saved = savedObject;
    if (current == null || saved == null) return false;
    if (identical(current, saved)) return false;
    return const JsonEncoder().convert(current.toJson()) !=
        const JsonEncoder().convert(saved.toJson());
  }

  ObjectEditorState copyWith({
    TestObject? object,
    TestObject? savedObject,
    String? error,
  }) {
    return ObjectEditorState(
      object: object ?? this.object,
      savedObject: savedObject ?? this.savedObject,
      error: error ?? this.error,
    );
  }
}

class ObjectEditorNotifier extends FamilyAsyncNotifier<ObjectEditorState, String> {
  @override
  Future<ObjectEditorState> build(String filePath) async {
    final file = File(filePath);
    if (!await file.exists()) {
      return ObjectEditorState(error: 'File not found: $filePath');
    }
    try {
      final content = await file.readAsString();
      final json = jsonDecode(content) as Map<String, dynamic>;
      // Derive folderPath from the file location.
      final objectsDir = await _objectsDir;
      final folderPath = _folderPathFor(filePath, objectsDir);
      final object = TestObject.fromJson({
        ...json,
        'folderPath': folderPath,
      });
      return ObjectEditorState(object: object, savedObject: object);
    } on Exception catch (e) {
      return ObjectEditorState(error: 'Failed to load object: $e');
    }
  }

  Future<String> get _objectsDir async {
    final refObj = ref;
    final project = refObj.read(currentProjectProvider);
    if (project == null) return '';
    return p.join(project.path, 'ObjectRepository');
  }

  String _folderPathFor(String filePath, String objectsDir) {
    final relative = p.relative(p.dirname(filePath), from: objectsDir);
    return relative == '.' ? '' : relative;
  }

  void updateObject(TestObject object) {
    final current = state.valueOrNull;
    if (current == null) return;
    state = AsyncValue.data(current.copyWith(object: object));
  }

  void addLocator() {
    final current = state.valueOrNull?.object;
    if (current == null) return;
    final locators = List<LocatorEntry>.from(current.locators)
      ..add(
        const LocatorEntry(
          strategy: 'cssSelector',
          value: '',
          priority: 0,
        ),
      );
    updateObject(current.copyWith(locators: locators));
  }

  void updateLocator(int index, LocatorEntry locator) {
    final current = state.valueOrNull?.object;
    if (current == null || index < 0 || index >= current.locators.length) return;
    final locators = List<LocatorEntry>.from(current.locators);
    locators[index] = locator;
    updateObject(current.copyWith(locators: locators));
  }

  void removeLocator(int index) {
    final current = state.valueOrNull?.object;
    if (current == null || index < 0 || index >= current.locators.length) return;
    final locators = List<LocatorEntry>.from(current.locators)..removeAt(index);
    updateObject(current.copyWith(locators: locators));
  }

  void setPrimaryLocator(int index) {
    final current = state.valueOrNull?.object;
    if (current == null || index < 0 || index >= current.locators.length) return;
    final locators = current.locators.asMap().entries.map((entry) {
      return entry.value.copyWith(priority: entry.key == index ? 1 : 0);
    }).toList();
    updateObject(current.copyWith(locators: locators));
  }

  void setProperty(String key, String value) {
    final current = state.valueOrNull?.object;
    if (current == null) return;
    final properties = Map<String, String>.from(current.properties);
    if (value.isEmpty) {
      properties.remove(key);
    } else {
      properties[key] = value;
    }
    updateObject(current.copyWith(properties: properties));
  }

  void removeProperty(String key) {
    final current = state.valueOrNull?.object;
    if (current == null) return;
    final properties = Map<String, String>.from(current.properties)..remove(key);
    updateObject(current.copyWith(properties: properties));
  }

  Future<void> save() async {
    final current = state.valueOrNull;
    if (current == null) return;
    final object = current.object;
    if (object == null) return;

    try {
      await ref.read(objectRepositoryProvider.notifier).saveObject(object);
      state = AsyncValue.data(current.copyWith(savedObject: object, error: null));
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
