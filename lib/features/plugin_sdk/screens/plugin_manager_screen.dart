import 'dart:convert';
import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:fluent_ui/fluent_ui.dart';
import 'package:flutter/material.dart' show Icons;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path/path.dart' as p;

import '../../project_manager/providers/project_provider.dart';
import '../models/plugin_manifest.dart';
import '../providers/plugin_provider.dart';
import '../services/plugin_discovery_service.dart';

/// Plugin Manager screen for discovering, loading and unloading plugins.
class PluginManagerScreen extends ConsumerWidget {
  const PluginManagerScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final discoveredAsync = ref.watch(discoveredPluginsProvider);
    final manager = ref.watch(pluginManagerProvider);

    return ScaffoldPage(
      header: const PageHeader(title: Text('Plugin Manager')),
      content: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _buildToolbar(context, ref),
            const SizedBox(height: 16),
            if (manager.isLoading) const Center(child: ProgressRing()),
            if (manager.error != null)
              Card(
                backgroundColor: const Color(0xFFFFF5F5),
                child: Padding(
                  padding: const EdgeInsets.all(12),
                  child: Text('Error: ${manager.error}'),
                ),
              ),
            Expanded(
              child: discoveredAsync.when(
                data: (manifests) => _buildPluginList(context, ref, manifests, manager),
                loading: () => const Center(child: ProgressRing()),
                error: (e, _) => Center(child: Text('Error: $e')),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildToolbar(BuildContext context, WidgetRef ref) {
    return Wrap(
      spacing: 12,
      runSpacing: 8,
      children: [
        Button(
          child: const Text('Open Global Plugin Folder'),
          onPressed: () async {
            final dir = await PluginDiscoveryService.getGlobalPluginDirectory();
            try {
              await Process.run('open', [dir.path]);
            } on Exception {
              // Ignore failures to open the folder.
            }
          },
        ),
        Button(
          child: const Text('Install Plugin Folder'),
          onPressed: () => _installPluginFolder(context, ref),
        ),
        Button(
          child: const Text('Refresh'),
          onPressed: () => ref.read(pluginManagerProvider.notifier).refresh(),
        ),
      ],
    );
  }

  Future<void> _installPluginFolder(BuildContext context, WidgetRef ref) async {
    final sourcePath = await FilePicker.platform.getDirectoryPath();
    if (sourcePath == null) return;

    final manifestFile = File(p.join(sourcePath, 'plugin.json'));
    if (!await manifestFile.exists()) {
      if (context.mounted) {
        await displayInfoBar(
          context,
          builder: (context, close) => InfoBar(
            title: const Text('Invalid plugin folder'),
            content: const Text('The selected folder does not contain a plugin.json file.'),
            severity: InfoBarSeverity.error,
            onClose: close,
          ),
        );
      }
      return;
    }

    final content = await manifestFile.readAsString();
    final manifest = PluginManifest.fromJson(
      jsonDecode(content) as Map<String, dynamic>,
    );

    final globalDir = await PluginDiscoveryService.getGlobalPluginDirectory();
    final targetDir = Directory(p.join(globalDir.path, manifest.id));
    await _copyDirectory(Directory(sourcePath), targetDir);

    ref.read(pluginManagerProvider.notifier).refresh();
  }

  Future<void> _copyDirectory(Directory source, Directory target) async {
    if (!await target.exists()) {
      await target.create(recursive: true);
    }
    await for (final entity in source.list(recursive: false)) {
      final name = p.basename(entity.path);
      final targetPath = p.join(target.path, name);
      if (entity is Directory) {
        await _copyDirectory(entity, Directory(targetPath));
      } else if (entity is File) {
        await entity.copy(targetPath);
      }
    }
  }

  Widget _buildPluginList(
    BuildContext context,
    WidgetRef ref,
    List<PluginManifest> manifests,
    PluginManagerState manager,
  ) {
    if (manifests.isEmpty) {
      return const Center(
        child: Text('No plugins found. Place plugin folders under Plugins/.'),
      );
    }

    return ListView.separated(
      itemCount: manifests.length,
      separatorBuilder: (_, __) => const SizedBox(height: 8),
      itemBuilder: (context, index) {
        final manifest = manifests[index];
        final isLoaded = manager.loadedPlugins.containsKey(manifest.id);
        return _PluginCard(
          manifest: manifest,
          isLoaded: isLoaded,
          onToggle: () async {
            final notifier = ref.read(pluginManagerProvider.notifier);
            final project = ref.read(currentProjectProvider);
            final directory = await _pluginDirectory(manifest.id, project?.path);
            if (isLoaded) {
              await notifier.unloadPlugin(manifest.id);
            } else {
              await notifier.loadPlugin(manifest, directory);
            }
          },
        );
      },
    );
  }

  Future<String> _pluginDirectory(String pluginId, String? projectPath) async {
    if (projectPath != null) {
      final projectDir = PluginDiscoveryService.getProjectPluginDirectory(projectPath);
      final dir = Directory(p.join(projectDir.path, pluginId));
      if (await dir.exists()) return dir.path;
    }
    final globalDir = await PluginDiscoveryService.getGlobalPluginDirectory();
    return p.join(globalDir.path, pluginId);
  }
}

class _PluginCard extends StatelessWidget {
  const _PluginCard({
    required this.manifest,
    required this.isLoaded,
    required this.onToggle,
  });

  final PluginManifest manifest;
  final bool isLoaded;
  final VoidCallback onToggle;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          children: [
            Icon(
              Icons.extension,
              size: 40,
              color: FluentTheme.of(context).accentColor,
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    '${manifest.name} v${manifest.version}',
                    style: FluentTheme.of(context).typography.bodyStrong,
                  ),
                  Text('ID: ${manifest.id} • Type: ${manifest.type.name}'),
                  if (manifest.description != null && manifest.description!.isNotEmpty)
                    Text(manifest.description!),
                  if (manifest.keywords.isNotEmpty)
                    Text(
                      'Keywords: ${manifest.keywords.map((k) => k.id).join(', ')}',
                      style: FluentTheme.of(context).typography.caption,
                    ),
                ],
              ),
            ),
            ToggleButton(
              checked: isLoaded,
              onChanged: (_) => onToggle(),
              child: Text(isLoaded ? 'Unload' : 'Load'),
            ),
          ],
        ),
      ),
    );
  }
}
