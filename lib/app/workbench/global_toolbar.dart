import 'package:easy_localization/easy_localization.dart';
import 'package:file_picker/file_picker.dart';
import 'package:fluent_ui/fluent_ui.dart';
import 'package:flutter/material.dart' show Icons;
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../features/devices/utils/run_with_device.dart';
import '../../features/object_repository/providers/object_repository_provider.dart';
import '../../features/project_manager/dialogs/new_project_dialog.dart';
import '../../features/project_manager/providers/project_provider.dart';
import '../../features/project_manager/services/project_build_service.dart';
import '../../features/reports/providers/test_run_provider.dart';
import '../../features/settings/providers/settings_provider.dart';
import '../../features/settings/screens/settings_screen.dart';
import '../../features/test_cases/providers/run_log_provider.dart';
import '../../features/test_cases/providers/test_case_provider.dart';
import '../providers/workspace_provider.dart';

/// Global top toolbar with project-level IDE actions.
class GlobalToolbar extends ConsumerWidget {
  const GlobalToolbar({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = FluentTheme.of(context);
    final project = ref.watch(currentProjectProvider);
    final hasProject = project != null;
    final workspace = ref.watch(workspaceProvider);
    final activeTabId = workspace.activeTabId;
    final activeTestCasePath = activeTabId?.startsWith('test_case:') == true
        ? activeTabId!.substring('test_case:'.length)
        : null;
    final testCaseState = activeTestCasePath != null
        ? ref.watch(testCaseEditorProvider(activeTestCasePath)).valueOrNull
        : null;
    final canSave = testCaseState?.isDirty == true;

    return Container(
      height: 36,
      padding: const EdgeInsets.symmetric(horizontal: 8),
      decoration: BoxDecoration(
        color: theme.brightness == Brightness.light
            ? const Color(0xFFFFFFFF)
            : const Color(0xFF1E293B),
        border: Border(
          bottom: BorderSide(
            color: theme.brightness == Brightness.light
                ? const Color(0xFFE2E8F0)
                : const Color(0xFF334155),
          ),
        ),
      ),
      child: Row(
        children: [
          _ToolbarButton(
            icon: Icons.create_new_folder_outlined,
            tooltip: 'newProject'.tr(),
            onPressed: () => showNewProjectDialog(context),
          ),
          _ToolbarButton(
            icon: Icons.folder_open_outlined,
            tooltip: 'openProject'.tr(),
            onPressed: () => _openProject(ref),
          ),
          _ToolbarDivider(),
          _ToolbarButton(
            icon: Icons.save_outlined,
            tooltip: 'save'.tr(),
            onPressed: canSave ? () => _saveActiveTestCase(ref) : null,
          ),
          _ToolbarButton(
            icon: Icons.save_as_outlined,
            tooltip: 'saveAll'.tr(),
            onPressed: canSave ? () => _saveActiveTestCase(ref) : null,
          ),
          _ToolbarDivider(),
          _RunButton(
            enabled: activeTestCasePath != null && hasProject,
            filePath: activeTestCasePath ?? '',
          ),
          _ToolbarButton(
            icon: Icons.stop_outlined,
            tooltip: 'stop'.tr(),
            onPressed: null,
          ),
          _ToolbarDivider(),
          _ToolbarButton(
            icon: Icons.build_outlined,
            tooltip: 'buildPackage'.tr(),
            onPressed: hasProject ? () => _buildProject(context, ref) : null,
          ),
          const Spacer(),
          _ToolbarButton(
            icon: Icons.settings_outlined,
            tooltip: 'settings'.tr(),
            onPressed: () => _openSettings(ref),
          ),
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

  void _saveActiveTestCase(WidgetRef ref) {
    final workspace = ref.read(workspaceProvider);
    final activeTabId = workspace.activeTabId;
    if (activeTabId?.startsWith('test_case:') != true) return;
    final path = activeTabId!.substring('test_case:'.length);
    ref.read(testCaseEditorProvider(path).notifier).save();
  }

  Future<void> _buildProject(BuildContext context, WidgetRef ref) async {
    final project = ref.read(currentProjectProvider);
    if (project == null) return;

    try {
      final dist = await ProjectBuildService.build(
        projectPath: project.path,
        outputDir: '${project.path}/dist',
      );
      if (context.mounted) {
        await displayInfoBar(
          context,
          builder: (context, close) => InfoBar(
            title: const Text('Build complete'),
            content: Text('Package created at ${dist.path}'),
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
            title: const Text('Build failed'),
            content: Text(e.toString()),
            severity: InfoBarSeverity.error,
            onClose: close,
          ),
        );
      }
    }
  }
}

class _ToolbarButton extends StatelessWidget {
  const _ToolbarButton({
    required this.icon,
    required this.tooltip,
    this.onPressed,
  });

  final IconData icon;
  final String tooltip;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: tooltip,
      child: IconButton(
        icon: Icon(icon, size: 18),
        onPressed: onPressed,
      ),
    );
  }
}

class _ToolbarDivider extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Container(
      width: 1,
      height: 20,
      margin: const EdgeInsets.symmetric(horizontal: 6),
      color: FluentTheme.of(context).brightness == Brightness.light
          ? const Color(0xFFE2E8F0)
          : const Color(0xFF334155),
    );
  }
}

/// Run button with a platform selector dropdown.
///
/// Pressing the main play icon runs the active test case immediately using the
/// selected platform (or the default platform from settings). Pressing the
/// arrow opens a flyout to pick Android or iOS for the current run.
class _RunButton extends ConsumerStatefulWidget {
  const _RunButton({required this.enabled, required this.filePath});

  final bool enabled;
  final String filePath;

  @override
  ConsumerState<_RunButton> createState() => _RunButtonState();
}

class _RunButtonState extends ConsumerState<_RunButton> {
  final _flyoutController = FlyoutController();

  @override
  void dispose() {
    _flyoutController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final settings = ref.watch(settingsProvider);
    final selected = ref.watch(selectedRunPlatformProvider);
    final platform = selected ?? settings.defaultPlatform;

    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        _ToolbarButton(
          icon: Icons.play_arrow_outlined,
          tooltip: 'runOnPlatform'.tr(
            namedArgs: {'platform': platform.toUpperCase()},
          ),
          onPressed: widget.enabled ? () => _run(context, platform) : null,
        ),
        Container(
          width: 1,
          height: 20,
          color: FluentTheme.of(context).brightness == Brightness.light
              ? const Color(0xFFE2E8F0)
              : const Color(0xFF334155),
        ),
        FlyoutTarget(
          controller: _flyoutController,
          child: _ToolbarButton(
            icon: Icons.arrow_drop_down,
            tooltip: 'selectRunPlatform'.tr(),
            onPressed: widget.enabled ? _showPlatformMenu : null,
          ),
        ),
      ],
    );
  }

  void _showPlatformMenu() {
    _flyoutController.showFlyout(
      builder: (flyoutContext) => FlyoutContent(
        child: IntrinsicWidth(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _platformItem(flyoutContext, 'android'),
              _platformItem(flyoutContext, 'ios'),
            ],
          ),
        ),
      ),
    );
  }

  Widget _platformItem(BuildContext context, String platform) {
    final selected = ref.watch(selectedRunPlatformProvider);
    final label = platform[0].toUpperCase() + platform.substring(1);
    return ToggleButton(
      checked: selected == platform,
      onChanged: (_) {
        ref.read(selectedRunPlatformProvider.notifier).state = platform;
        Navigator.of(context).pop();
      },
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label),
          if (selected == platform) const Icon(Icons.check, size: 16),
        ],
      ),
    );
  }

  Future<void> _run(BuildContext context, String platform) async {
    final filePath = widget.filePath;
    final state = ref.read(testCaseEditorProvider(filePath)).valueOrNull;
    final testCase = state?.testCase;
    if (testCase == null) return;

    ref.read(currentRunLogProvider.notifier).clear();
    await ref.read(objectRepositoryProvider.notifier).loadObjects();
    final objects = ref.read(objectRepositoryProvider);
    final objectMap = {for (final o in objects) o.id: o};

    final result = await runTestCaseWithDevicePicker(
      context,
      ref,
      testCase: testCase,
      objectRepository: objectMap,
      platform: platform,
    );

    if (context.mounted && result != null) {
      await displayInfoBar(
        context,
        builder: (context, close) => InfoBar(
          title: Text(result.success ? 'Test run passed' : 'Test run failed'),
          content: Text(
            result.success
                ? 'All steps passed. See Run Log below for details.'
                : 'One or more steps failed. See Run Log below for details.',
          ),
          severity:
              result.success ? InfoBarSeverity.success : InfoBarSeverity.error,
          onClose: close,
        ),
      );
    }
  }
}
