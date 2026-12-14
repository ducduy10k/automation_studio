import 'package:riverpod/riverpod.dart';

import '../../project_manager/providers/project_provider.dart';
import '../models/api_request.dart';
import '../models/api_response.dart';
import '../services/api_request_repository.dart';
import '../services/api_service.dart';

/// Provider for the API service.
final apiServiceProvider = Provider<ApiService>((ref) => ApiService());

/// Provider for the currently selected API request.
final currentApiRequestProvider = StateNotifierProvider<CurrentApiRequestNotifier, ApiRequest?>((ref) {
  return CurrentApiRequestNotifier();
});

/// Provider for the result of the last API call.
final apiResponseProvider = StateProvider<ApiResponse?>((ref) => null);

/// Provider for all saved API requests in the current project.
final apiRequestCollectionProvider =
    StateNotifierProvider<ApiRequestCollectionNotifier, List<ApiRequest>>((ref) {
  return ApiRequestCollectionNotifier(ref);
});

class CurrentApiRequestNotifier extends StateNotifier<ApiRequest?> {
  CurrentApiRequestNotifier() : super(null);

  void createNew() {
    state = ApiRequest.create(name: 'New Request', url: 'https://api.example.com');
  }

  void load(ApiRequest request) {
    state = request;
  }

  void update(ApiRequest request) {
    state = request;
  }

  void close() {
    state = null;
  }
}

class ApiRequestCollectionNotifier extends StateNotifier<List<ApiRequest>> {
  ApiRequestCollectionNotifier(this.ref) : super(const []);

  final Ref ref;

  ApiRequestRepository? get _repository {
    final project = ref.read(currentProjectProvider);
    if (project == null) return null;
    return ApiRequestRepository(projectPath: project.path);
  }

  Future<void> load() async {
    final repository = _repository;
    if (repository == null) return;
    state = await repository.loadAll();
  }

  Future<void> save(ApiRequest request) async {
    final repository = _repository;
    if (repository == null) return;
    await repository.save(request);
    await load();
  }

  Future<void> delete(String id) async {
    final repository = _repository;
    if (repository == null) return;
    await repository.delete(id);
    await load();
  }

  ApiRequest? findById(String id) {
    try {
      return state.firstWhere((r) => r.id == id);
    } on StateError {
      return null;
    }
  }
}
