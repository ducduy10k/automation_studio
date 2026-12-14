import 'package:riverpod/riverpod.dart';

import '../../project_manager/providers/project_provider.dart';
import '../../../runtime/keywords/keyword_registry.dart';
import '../models/loaded_plugin.dart';
import '../models/plugin_manifest.dart';
import '../models/plugin_type.dart';
import '../services/dart_plugin_runner.dart';
import '../services/java_plugin_runner.dart';
import '../services/native_plugin_loader.dart';
import '../services/plugin_discovery_service.dart';
import '../services/plugin_keyword_bridge.dart';

/// Provider for discovered plugin manifests.
final discoveredPluginsProvider = FutureProvider<List<PluginManifest>>((ref) async {
  final project = ref.watch(currentProjectProvider);
  return PluginDiscoveryService.discoverAll(projectPath: project?.path);
});

/// Provider for the plugin manager state.
final pluginManagerProvider =
    StateNotifierProvider<PluginManagerNotifier, PluginManagerState>((ref) {
  return PluginManagerNotifier(ref);
});

class PluginManagerState {
  const PluginManagerState({
    this.loadedPlugins = const {},
    this.isLoading = false,
    this.error,
  });

  final Map<String, LoadedPlugin> loadedPlugins;
  final bool isLoading;
  final String? error;

  PluginManagerState copyWith({
    Map<String, LoadedPlugin>? loadedPlugins,
    bool? isLoading,
    String? error,
  }) {
    return PluginManagerState(
      loadedPlugins: loadedPlugins ?? this.loadedPlugins,
      isLoading: isLoading ?? this.isLoading,
      error: error,
    );
  }
}

class PluginManagerNotifier extends StateNotifier<PluginManagerState> {
  PluginManagerNotifier(this.ref) : super(const PluginManagerState());

  final Ref ref;

  Future<void> loadPlugin(PluginManifest manifest, String directoryPath) async {
    state = state.copyWith(isLoading: true, error: null);
    try {
      LoadedPlugin loaded;
      switch (manifest.type) {
        case PluginType.java:
          loaded = await JavaPluginRunner.start(manifest, directoryPath);
          break;
        case PluginType.native:
          final library = NativePluginLoader.load(manifest, directoryPath);
          loaded = NativePluginLoader.loaded(manifest, directoryPath, library);
          break;
        case PluginType.dart:
          await DartPluginRunner.start(manifest, directoryPath);
          loaded = LoadedPlugin(
            manifest: manifest,
            directoryPath: directoryPath,
          );
          break;
      }

      final keywords = PluginKeywordBridge.createKeywords(manifest, directoryPath);
      for (final keyword in keywords) {
        KeywordRegistry.register(keyword);
      }

      final updated = Map<String, LoadedPlugin>.of(state.loadedPlugins)
        ..[manifest.id] = loaded;
      state = state.copyWith(loadedPlugins: updated, isLoading: false);
    } on Exception catch (e) {
      state = state.copyWith(isLoading: false, error: e.toString());
    }
  }

  Future<void> unloadPlugin(String pluginId) async {
    final loaded = state.loadedPlugins[pluginId];
    if (loaded == null) return;

    if (loaded.isJava) {
      await JavaPluginRunner.stop(loaded);
    } else if (loaded.isDart) {
      await DartPluginRunner.stop(pluginId);
    }

    for (final keyword in loaded.manifest.keywords) {
      KeywordRegistry.unregister(keyword.id);
    }

    final updated = Map<String, LoadedPlugin>.of(state.loadedPlugins)
      ..remove(pluginId);
    state = state.copyWith(loadedPlugins: updated);
  }

  Future<Map<String, dynamic>> invokeJavaPlugin(
    String pluginId,
    String method, {
    Map<String, dynamic>? params,
  }) async {
    final loaded = state.loadedPlugins[pluginId];
    if (loaded == null || !loaded.isJava) {
      throw StateError('Java plugin $pluginId is not loaded');
    }
    return JavaPluginRunner.invoke(loaded, method, params: params);
  }

  void refresh() {
    ref.invalidate(discoveredPluginsProvider);
  }
}
