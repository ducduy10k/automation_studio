import 'dart:convert';
import 'dart:io';

import 'package:path/path.dart' as p;

import '../models/api_request.dart';

/// Repository that persists API requests under `<project>/APIRequests/`.
class ApiRequestRepository {
  ApiRequestRepository({required this.projectPath});

  final String projectPath;

  String get _requestsDir => p.join(projectPath, 'APIRequests');

  /// Loads all saved API requests from the project.
  Future<List<ApiRequest>> loadAll() async {
    final dir = Directory(_requestsDir);
    if (!await dir.exists()) return const [];

    final requests = <ApiRequest>[];
    await for (final entity in dir.list(recursive: true)) {
      if (entity is! File || !entity.path.endsWith('.json')) continue;
      try {
        final content = await entity.readAsString();
        final json = jsonDecode(content) as Map<String, dynamic>;
        requests.add(ApiRequest.fromJson(json));
      } on Exception {
        // Ignore malformed request files.
      }
    }
    return requests;
  }

  /// Saves an API request to `<project>/APIRequests/<name>.json`.
  Future<void> save(ApiRequest request) async {
    final dir = Directory(_requestsDir);
    await dir.create(recursive: true);

    final file = File(p.join(_requestsDir, '${request.name}.json'));
    await file.writeAsString(
      const JsonEncoder.withIndent('  ').convert(request.toJson()),
    );
  }

  /// Deletes a saved API request by id.
  Future<void> delete(String id) async {
    final request = await findById(id);
    if (request == null) return;

    final file = File(p.join(_requestsDir, '${request.name}.json'));
    if (await file.exists()) {
      await file.delete();
    }
  }

  /// Finds a request by id.
  Future<ApiRequest?> findById(String id) async {
    final requests = await loadAll();
    try {
      return requests.firstWhere((r) => r.id == id);
    } on StateError {
      return null;
    }
  }

  /// Returns all requests as a map keyed by id.
  Future<Map<String, ApiRequest>> toMap() async {
    final requests = await loadAll();
    return {for (final request in requests) request.id: request};
  }
}
