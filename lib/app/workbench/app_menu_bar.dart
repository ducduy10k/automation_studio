import 'package:file_picker/file_picker.dart';
import 'package:fluent_ui/fluent_ui.dart';
import 'package:flutter/material.dart' show Icons;
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../features/project_manager/dialogs/new_project_dialog.dart';
import '../../features/project_manager/providers/project_provider.dart';
import '../../features/settings/screens/settings_screen.dart';
import '../providers/workspace_provider.dart';

/// Desktop-style application menu bar (File, Edit, View, Project, Run, Tools, Window, Help).
class AppMenuBar extends ConsumerWidget {
  const AppMenuBar({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final project = ref.watch(currentProjectProvider);
    final hasProject = project != null;

    return Container(
      height: 28,
      padding: const EdgeInsets.symmetric(horizontal: 8),
      decoration: BoxDecoration(
        color: FluentTheme.of(context).brightness == Brightness.light
            ? const Color(0xFFF8FAFC)
            : const Color(0xFF0F172A),
        border: Border(
          bottom: BorderSide(
            color: FluentTheme.of(context).brightness == Brightness.light
                ? const Color(0xFFE2E8F0)
                : const Color(0xFF334155),
          ),
        ),
      ),
      child: Row(
        children: [
          _Menu(label: 'File', items: [
            _menuItem(
              label: 'New Project',
              onPressed: () => showNewProjectDialog(context),
            ),
            _menuItem(
              label: 'Open Project...',
              shortcut: 'Ctrl+O',
              onPressed: () => _openProject(ref),
            ),
            _menuDivider(),
            _menuItem(
              label: 'Save',
              shortcut: 'Ctrl+S',
              onPressed: hasProject ? () {} : null,
            ),
            _menuItem(
              label: 'Save All',
              shortcut: 'Ctrl+Shift+S',
              onPressed: hasProject ? () {} : null,
            ),
            _menuDivider(),
            _menuItem(
              label: 'Exit',
              onPressed: () => _exitApp(),
            ),
          ]),
          _Menu(label: 'Edit', items: [
            _menuItem(label: 'Undo', shortcut: 'Ctrl+Z', onPressed: null),
            _menuItem(label: 'Redo', shortcut: 'Ctrl+Y', onPressed: null),
            _menuDivider(),
            _menuItem(label: 'Cut', shortcut: 'Ctrl+X', onPressed: null),
            _menuItem(label: 'Copy', shortcut: 'Ctrl+C', onPressed: null),
            _menuItem(label: 'Paste', shortcut: 'Ctrl+V', onPressed: null),
          ]),
          _Menu(label: 'View', items: [
            _menuItem(label: 'Toggle Tests Explorer', onPressed: null),
            _menuItem(label: 'Toggle Status Bar', onPressed: null),
            _menuItem(label: 'Zoom In', shortcut: 'Ctrl+=', onPressed: null),
            _menuItem(label: 'Zoom Out', shortcut: 'Ctrl+-', onPressed: null),
          ]),
          _Menu(label: 'Project', items: [
            _menuItem(
              label: 'Close Project',
              onPressed: hasProject
                  ? () => ref.read(currentProjectProvider.notifier).closeProject()
                  : null,
            ),
            _menuItem(
              label: 'Project Settings',
              onPressed: hasProject ? () {} : null,
            ),
          ]),
          _Menu(label: 'Run', items: [
            _menuItem(
              label: 'Run Test Case',
              shortcut: 'Ctrl+R',
              onPressed: hasProject ? () {} : null,
            ),
            _menuItem(
              label: 'Run Test Suite',
              onPressed: hasProject ? () {} : null,
            ),
            _menuItem(
              label: 'Stop',
              shortcut: 'Ctrl+F5',
              onPressed: hasProject ? () {} : null,
            ),
          ]),
          _Menu(label: 'Tools', items: [
            _menuItem(label: 'Web Spy', onPressed: null),
            _menuItem(label: 'Web Recorder', onPressed: null),
            _menuItem(label: 'Mobile Spy', onPressed: null),
            _menuItem(label: 'Mobile Recorder', onPressed: null),
            _menuDivider(),
            _menuItem(label: 'Environment Doctor', onPressed: null),
          ]),
          _Menu(label: 'Window', items: [
            _menuItem(label: 'New Window', onPressed: null),
            _menuItem(label: 'Close All Tabs', onPressed: null),
          ]),
          _Menu(label: 'Help', items: [
            _menuItem(label: 'Documentation', onPressed: null),
            _menuItem(label: 'Check for Updates', onPressed: null),
            _menuDivider(),
            _menuItem(
              label: 'Settings',
              onPressed: () => _openSettings(ref),
            ),
            _menuItem(label: 'About', onPressed: null),
          ]),
        ],
      ),
    );
  }

  Future<void> _openProject(WidgetRef ref) async {
    final result = await FilePicker.platform.getDirectoryPath(
      dialogTitle: 'Open Automation Studio Project',
    );
    if (result != null) {
      await ref.read(currentProjectProvider.notifier).openProject(result);
    }
  }

  void _openSettings(WidgetRef ref) {
    ref.read(workspaceProvider.notifier).openTab(
          const WorkspaceTab(
            id: 'settings',
            title: 'Settings',
            icon: Icons.settings_outlined,
            content: SettingsScreen(),
          ),
        );
  }

  void _exitApp() {
    // ignore: avoid_print
    print('Exit requested');
  }
}

class _Menu extends StatelessWidget {
  const _Menu({required this.label, required this.items});

  final String label;
  final List<MenuFlyoutItemBase> items;

  @override
  Widget build(BuildContext context) {
    return DropDownButton(
      title: Text(
        label,
        style: FluentTheme.of(context).typography.body?.copyWith(fontSize: 12),
      ),
      items: items,
    );
  }
}

MenuFlyoutItemBase _menuItem({
  required String label,
  String? shortcut,
  VoidCallback? onPressed,
}) {
  return MenuFlyoutItem(
    text: Row(
      children: [
        Text(label),
        if (shortcut != null) ...[
          const Spacer(),
          Text(
            shortcut,
            style: const TextStyle(fontSize: 11),
          ),
        ],
      ],
    ),
    onPressed: onPressed,
  );
}

MenuFlyoutItemBase _menuDivider() => const MenuFlyoutSeparator();
