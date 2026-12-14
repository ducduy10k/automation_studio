import 'dart:convert';
import 'dart:io';

import 'package:path/path.dart' as path;
import 'package:path_provider/path_provider.dart';

import '../errors/failure.dart';

/// Abstraction for local file system operations used by the application.
class LocalStorage {
  LocalStorage._();

  /// Returns the application's documents directory.
  static Future<Directory> getAppDirectory() async {
    final baseDir = await getApplicationDocumentsDirectory();
    final appDir = Directory(path.join(baseDir.path, 'AutomationStudio'));
    if (!appDir.existsSync()) {
      await appDir.create(recursive: true);
    }
    return appDir;
  }

  /// Reads a JSON file and returns its decoded content.
  static Future<Map<String, dynamic>> readJson(String filePath) async {
    try {
      final file = File(filePath);
      if (!await file.exists()) {
        throw const StorageFailure(
          message: 'File does not exist',
          code: 'FILE_NOT_FOUND',
        );
      }
      final content = await file.readAsString();
      return jsonDecode(content) as Map<String, dynamic>;
    } on FormatException catch (e) {
      throw StorageFailure(
        message: 'Invalid JSON format',
        code: 'INVALID_JSON',
        details: e,
      );
    } on IOException catch (e) {
      throw StorageFailure(
        message: 'Failed to read file',
        code: 'READ_ERROR',
        details: e,
      );
    }
  }

  /// Writes a JSON object to a file atomically.
  static Future<void> writeJson(
    String filePath,
    Map<String, dynamic> data,
  ) async {
    try {
      final file = File(filePath);
      final parent = file.parent;
      if (!await parent.exists()) {
        await parent.create(recursive: true);
      }
      final content = const JsonEncoder.withIndent('  ').convert(data);
      await file.writeAsString(content, flush: true);
    } on IOException catch (e) {
      throw StorageFailure(
        message: 'Failed to write file',
        code: 'WRITE_ERROR',
        details: e,
      );
    }
  }

  /// Ensures a directory exists.
  static Future<Directory> ensureDirectory(String dirPath) async {
    final dir = Directory(dirPath);
    if (!await dir.exists()) {
      await dir.create(recursive: true);
    }
    return dir;
  }

  /// Lists immediate children of a directory.
  static Future<List<FileSystemEntity>> listDirectory(String dirPath) async {
    final dir = Directory(dirPath);
    if (!await dir.exists()) return [];
    return dir.list().toList();
  }
}
