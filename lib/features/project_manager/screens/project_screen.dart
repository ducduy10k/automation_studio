import 'package:file_picker/file_picker.dart';
import 'package:fluent_ui/fluent_ui.dart';
import 'package:flutter/material.dart' show Icons;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

import '../models/project.dart';
import '../models/project_template.dart';
import '../providers/project_provider.dart';
import '../widgets/project_explorer.dart';

/// Project management screen with explorer and recent projects.
class ProjectScreen extends ConsumerWidget {
  const ProjectScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final currentProject = ref.watch(currentProjectProvider);

    return ScaffoldPage(
      header: const PageHeader(title: Text('Project')),
      content: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 280,
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  CommandBar(
                    primaryItems: [
                      CommandBarButton(
                        icon: const Icon(Icons.create_new_folder_outlined),
                        label: const Text('New'),
                        onPressed: () => _createProject(context, ref),
                      ),
                      CommandBarButton(
                        icon: const Icon(Icons.folder_open_outlined),
                        label: const Text('Open'),
                        onPressed: () => _openProject(context, ref),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  const Expanded(child: ProjectExplorer()),
                ],
              ),
            ),
          ),
          const Divider(direction: Axis.vertical),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: _ProjectDetailPanel(currentProject: currentProject),
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _createProject(BuildContext context, WidgetRef ref) async {
    final choice = await showDialog<_CreateProjectChoice>(
      context: context,
      builder: (dialogContext) => _CreateProjectDialog(
        onSubmit: (choice) => Navigator.of(dialogContext).pop(choice),
      ),
    );
    if (choice == null || !context.mounted) return;

    try {
      await ref.read(currentProjectProvider.notifier).createProject(
            name: choice.name,
            parentPath: choice.parentPath,
            template: choice.template,
          );
      if (context.mounted) {
        await displayInfoBar(
          context,
          builder: (context, close) => InfoBar(
            title: const Text('Project created'),
            content: Text('Created "${choice.name}" at ${choice.parentPath}'),
            severity: InfoBarSeverity.success,
            onClose: close,
          ),
        );
      }
    } on Exception catch (e) {
      if (context.mounted) {
        await displayInfoBar(
          context,
          builder: (context, close) => InfoBar(
            title: const Text('Failed to create project'),
            content: Text(e.toString()),
            severity: InfoBarSeverity.error,
            onClose: close,
          ),
        );
      }
    }
  }

  Future<void> _openProject(BuildContext context, WidgetRef ref) async {
    final result = await FilePicker.platform.getDirectoryPath();
    if (result == null || !context.mounted) return;

    try {
      await ref.read(currentProjectProvider.notifier).openProject(result);
      if (context.mounted) {
        await displayInfoBar(
          context,
          builder: (context, close) => InfoBar(
            title: const Text('Project opened'),
            content: Text('Opened project at $result'),
            severity: InfoBarSeverity.success,
            onClose: close,
          ),
        );
      }
    } on Exception catch (e) {
      if (context.mounted) {
        await displayInfoBar(
          context,
          builder: (context, close) => InfoBar(
            title: const Text('Failed to open project'),
            content: Text(e.toString()),
            severity: InfoBarSeverity.error,
            onClose: close,
          ),
        );
      }
    }
  }
}

class _CreateProjectChoice {
  const _CreateProjectChoice(this.name, this.parentPath, this.template);

  final String name;
  final String parentPath;
  final ProjectTemplate template;
}

class _CreateProjectDialog extends StatefulWidget {
  const _CreateProjectDialog({required this.onSubmit});

  final ValueChanged<_CreateProjectChoice> onSubmit;

  @override
  State<_CreateProjectDialog> createState() => _CreateProjectDialogState();
}

class _CreateProjectDialogState extends State<_CreateProjectDialog> {
  final _nameController = TextEditingController(text: 'New Project');
  final _locationController = TextEditingController();
  ProjectTemplate _template = ProjectTemplate.all.first;

  @override
  void initState() {
    super.initState();
    _setDefaultLocation();
  }

  Future<void> _setDefaultLocation() async {
    final documents = await getApplicationDocumentsDirectory();
    final defaultDir = p.join(documents.path, 'AutomationStudio', 'Projects');
    _locationController.text = defaultDir;
  }

  @override
  void dispose() {
    _nameController.dispose();
    _locationController.dispose();
    super.dispose();
  }

  Future<void> _pickLocation() async {
    final selected = await FilePicker.platform.getDirectoryPath(
      initialDirectory: _locationController.text,
    );
    if (selected != null) {
      setState(() => _locationController.text = selected);
    }
  }

  void _onCreate() {
    final name = _nameController.text.trim();
    final parentPath = _locationController.text.trim();
    if (name.isEmpty || parentPath.isEmpty) return;
    widget.onSubmit(_CreateProjectChoice(name, parentPath, _template));
  }

  @override
  Widget build(BuildContext context) {
    return ContentDialog(
      title: const Text('Create New Project'),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            InfoLabel(
              label: 'Project Name',
              child: TextBox(
                controller: _nameController,
                placeholder: 'Project name',
              ),
            ),
            const SizedBox(height: 16),
            InfoLabel(
              label: 'Location',
              child: Row(
                children: [
                  Expanded(
                    child: TextBox(
                      controller: _locationController,
                      placeholder: 'Project parent folder',
                    ),
                  ),
                  const SizedBox(width: 8),
                  Button(
                    onPressed: _pickLocation,
                    child: const Text('Browse'),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            Text('Template',
                style: FluentTheme.of(context).typography.bodyStrong),
            const SizedBox(height: 8),
            RadioGroup<ProjectTemplate>(
              groupValue: _template,
              onChanged: (value) {
                if (value != null) setState(() => _template = value);
              },
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: ProjectTemplate.all.map((template) {
                  return RadioButton<ProjectTemplate>(
                    value: template,
                    content: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(template.name,
                            style:
                                const TextStyle(fontWeight: FontWeight.w600)),
                        Text(template.description,
                            style: FluentTheme.of(context).typography.caption),
                      ],
                    ),
                  );
                }).toList(),
              ),
            ),
          ],
        ),
      ),
      actions: [
        Row(
          mainAxisAlignment: MainAxisAlignment.end,
          children: [
            Button(
              onPressed: () => Navigator.of(context).pop(),
              child: const Text('Cancel'),
            ),
            const SizedBox(width: 8),
            FilledButton(
              onPressed: _onCreate,
              child: const Text('Create'),
            ),
          ],
        ),
      ],
    );
  }
}

class _ProjectDetailPanel extends ConsumerWidget {
  const _ProjectDetailPanel({this.currentProject});

  final Project? currentProject;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final recentProjects = ref.watch(recentProjectsProvider);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (currentProject != null) ...[
          Text(
            'Current Project',
            style: FluentTheme.of(context).typography.subtitle,
          ),
          const SizedBox(height: 8),
          Card(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Name: ${currentProject!.name}'),
                Text('Path: ${currentProject!.path}'),
                if (currentProject!.description != null)
                  Text('Description: ${currentProject!.description}'),
                Text('Platforms: ${currentProject!.platforms.join(', ')}'),
              ],
            ),
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Button(
                child: const Text('Close Project'),
                onPressed: () =>
                    ref.read(currentProjectProvider.notifier).closeProject(),
              ),
            ],
          ),
          const SizedBox(height: 24),
        ] else ...[
          Text(
            'Welcome to Automation Studio',
            style: FluentTheme.of(context).typography.title,
          ),
          const SizedBox(height: 8),
          Text(
            'Create a new project or open an existing one to get started.',
            style: FluentTheme.of(context).typography.body,
          ),
          const SizedBox(height: 24),
        ],
        Text(
          'Recent Projects',
          style: FluentTheme.of(context).typography.subtitle,
        ),
        const SizedBox(height: 8),
        Expanded(
          child: recentProjects.isEmpty
              ? const Center(child: Text('No recent projects'))
              : ListView.builder(
                  itemCount: recentProjects.length,
                  itemBuilder: (context, index) {
                    final project = recentProjects[index];
                    return ListTile(
                      title: Text(project.name),
                      subtitle: Text(project.path),
                      trailing: IconButton(
                        icon: const Icon(Icons.delete_outline),
                        onPressed: () => ref
                            .read(recentProjectsProvider.notifier)
                            .removeProject(project.path),
                      ),
                      onPressed: () => ref
                          .read(currentProjectProvider.notifier)
                          .openProject(project.path),
                    );
                  },
                ),
        ),
      ],
    );
  }
}
