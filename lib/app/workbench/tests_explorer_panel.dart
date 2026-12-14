import 'package:easy_localization/easy_localization.dart';
import 'package:file_picker/file_picker.dart';
import 'package:fluent_ui/fluent_ui.dart';
import 'package:flutter/material.dart' show Icons;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../features/project_manager/dialogs/new_project_dialog.dart';
import '../../features/project_manager/providers/project_provider.dart';
import '../../features/project_manager/widgets/project_explorer.dart';
import '../../features/web_drivers/screens/web_drivers_screen.dart';
import '../providers/navigation_provider.dart';
import 'activity_bar.dart';

/// Left side panel that hosts Tests Explorer, Search, Source Control, etc.
class TestsExplorerPanel extends ConsumerWidget {
  const TestsExplorerPanel({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final activityIndex = ref.watch(selectedActivityIndexProvider);
    final activities = ActivityBar.activities(context);
    if (activityIndex >= activities.length) {
      return const SizedBox.shrink();
    }

    if (activityIndex == 6) {
      return const WebDriversScreen();
    }

    if (activityIndex != 0) {
      return _PlaceholderPanel(
        title: activities[activityIndex].panelTitle,
      );
    }

    return const _TestsExplorerContent();
  }
}

class _TestsExplorerContent extends ConsumerWidget {
  const _TestsExplorerContent();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final project = ref.watch(currentProjectProvider);

    if (project != null) {
      return const ProjectExplorer();
    }

    return const _WelcomePanel();
  }
}

class _WelcomePanel extends ConsumerWidget {
  const _WelcomePanel();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = FluentTheme.of(context);
    final recent = ref.watch(recentProjectsProvider);

    return SingleChildScrollView(
      padding: const EdgeInsets.all(12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'testsExplorer'.tr(),
            style: theme.typography.bodyStrong,
          ),
          const SizedBox(height: 16),

          // START
          _SectionTitle('START'),
          const SizedBox(height: 6),
          _ActionButton(
            icon: Icons.create_new_folder_outlined,
            label: 'newProject'.tr(),
            primary: true,
            onPressed: () => showNewProjectDialog(context),
          ),
          const SizedBox(height: 6),
          _ActionButton(
            icon: Icons.folder_open_outlined,
            label: 'openProject'.tr(),
            onPressed: () => _openProject(ref),
          ),
          const SizedBox(height: 6),
          // Clone Git Project is hidden until the feature is implemented.
          // _ActionButton(
          //   icon: Icons.cloud_download_outlined,
          //   label: 'Clone Git Project',
          //   onPressed: () => _showCloneDialog(context),
          // ),

          // Recent Projects
          if (recent.isNotEmpty) ...[
            const SizedBox(height: 20),
            _SectionTitle('RECENT PROJECTS'),
            const SizedBox(height: 6),
            ...recent.map((project) {
              return _RecentProjectTile(
                name: project.name,
                path: project.path,
                onTap: () => ref.read(currentProjectProvider.notifier).openProject(project.path),
                onRemove: () => ref.read(recentProjectsProvider.notifier).removeProject(project.path),
                onReveal: () => _reveal(project.path),
              );
            }),
          ],

          // Sample Projects are hidden until templates can be created on tap.
          // const SizedBox(height: 20),
          // _SectionTitle('SAMPLE PROJECTS'),
          // const SizedBox(height: 6),
          // _SampleTile(
          //   icon: Icons.web_outlined,
          //   label: 'Web UI Testing',
          //   onTap: () {},
          // ),
          // _SampleTile(
          //   icon: Icons.api_outlined,
          //   label: 'API Testing',
          //   onTap: () {},
          // ),
          // _SampleTile(
          //   icon: Icons.android_outlined,
          //   label: 'Android Testing',
          //   onTap: () {},
          // ),
          // _SampleTile(
          //   icon: Icons.phone_iphone_outlined,
          //   label: 'iOS Testing',
          //   onTap: () {},
          // ),
          // _SampleTile(
          //   icon: Icons.speed_outlined,
          //   label: 'Performance Testing',
          //   onTap: () {},
          // ),
          // _SampleTile(
          //   icon: Icons.description_outlined,
          //   label: 'BDD Cucumber Testing',
          //   onTap: () {},
          // ),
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

  Future<void> _reveal(String path) async {
    final uri = Uri.directory(path);
    if (await canLaunchUrl(uri)) {
      await launchUrl(uri);
    }
  }

  void _showCloneDialog(BuildContext context) {
    showDialog(
      context: context,
      builder: (context) => ContentDialog(
        title: const Text('Clone Git Project'),
        content: const Text('Git clone integration is not implemented yet.'),
        actions: [
          Button(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Close'),
          ),
        ],
      ),
    );
  }
}

class _SectionTitle extends StatelessWidget {
  const _SectionTitle(this.title);

  final String title;

  @override
  Widget build(BuildContext context) {
    return Text(
      title,
      style: FluentTheme.of(context).typography.caption?.copyWith(
            fontWeight: FontWeight.w600,
            letterSpacing: 0.5,
          ),
    );
  }
}

class _ActionButton extends StatelessWidget {
  const _ActionButton({
    required this.icon,
    required this.label,
    this.primary = false,
    required this.onPressed,
  });

  final IconData icon;
  final String label;
  final bool primary;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    if (primary) {
      return FilledButton(
        onPressed: onPressed,
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, size: 16),
            const SizedBox(width: 6),
            Text(label),
          ],
        ),
      );
    }
    return Button(
      onPressed: onPressed,
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(icon, size: 16),
          const SizedBox(width: 6),
          Text(label),
        ],
      ),
    );
  }
}

class _RecentProjectTile extends StatelessWidget {
  const _RecentProjectTile({
    required this.name,
    required this.path,
    required this.onTap,
    required this.onRemove,
    required this.onReveal,
  });

  final String name;
  final String path;
  final VoidCallback onTap;
  final VoidCallback onRemove;
  final VoidCallback onReveal;

  @override
  Widget build(BuildContext context) {
    final theme = FluentTheme.of(context);

    return GestureDetector(
      onTap: onTap,
      onSecondaryTapUp: (details) => _showContextMenu(context, details.globalPosition),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
        margin: const EdgeInsets.only(bottom: 4),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(2),
          color: theme.brightness == Brightness.light
              ? Colors.white
              : const Color(0xFF1E293B),
          border: Border.all(
            color: theme.brightness == Brightness.light
                ? const Color(0xFFE2E8F0)
                : const Color(0xFF334155),
          ),
        ),
        child: Row(
          children: [
            const Icon(Icons.folder_outlined, size: 16),
            const SizedBox(width: 8),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(name, style: theme.typography.body?.copyWith(fontSize: 12)),
                  Text(
                    path,
                    style: theme.typography.caption,
                    overflow: TextOverflow.ellipsis,
                    maxLines: 1,
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _showContextMenu(BuildContext context, Offset position) {
    final overlay = Overlay.of(context);
    late final OverlayEntry entry;
    void close() => entry.remove();

    entry = OverlayEntry(
      builder: (menuContext) => Stack(
        children: [
          Positioned.fill(
            child: GestureDetector(
              behavior: HitTestBehavior.translucent,
              onTap: close,
              child: const ColoredBox(color: Colors.transparent),
            ),
          ),
          Positioned(
            left: position.dx,
            top: position.dy,
            child: Acrylic(
              child: Card(
                padding: EdgeInsets.zero,
                child: IntrinsicWidth(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      _ContextMenuItem(
                        icon: Icons.open_in_new_outlined,
                        label: 'Open Project',
                        onTap: () {
                          close();
                          onTap();
                        },
                      ),
                      _ContextMenuItem(
                        icon: Icons.folder_open_outlined,
                        label: 'Reveal in Finder',
                        onTap: () {
                          close();
                          onReveal();
                        },
                      ),
                      const Divider(),
                      _ContextMenuItem(
                        icon: Icons.delete_outline_outlined,
                        label: 'Remove from Recent',
                        onTap: () {
                          close();
                          onRemove();
                        },
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );

    overlay.insert(entry);
  }
}

class _SampleTile extends StatelessWidget {
  const _SampleTile({
    required this.icon,
    required this.label,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = FluentTheme.of(context);

    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
        margin: const EdgeInsets.only(bottom: 4),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(2),
          color: theme.brightness == Brightness.light
              ? Colors.white
              : const Color(0xFF1E293B),
          border: Border.all(
            color: theme.brightness == Brightness.light
                ? const Color(0xFFE2E8F0)
                : const Color(0xFF334155),
          ),
        ),
        child: Row(
          children: [
            Icon(icon, size: 16, color: theme.accentColor),
            const SizedBox(width: 8),
            Text(
              label,
              style: theme.typography.body?.copyWith(fontSize: 12),
            ),
          ],
        ),
      ),
    );
  }
}

class _ContextMenuItem extends StatelessWidget {
  const _ContextMenuItem({
    required this.icon,
    required this.label,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = FluentTheme.of(context);

    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        child: Row(
          children: [
            Icon(icon, size: 16, color: theme.inactiveColor),
            const SizedBox(width: 8),
            Text(label, style: theme.typography.body?.copyWith(fontSize: 12)),
          ],
        ),
      ),
    );
  }
}

class _PlaceholderPanel extends StatelessWidget {
  const _PlaceholderPanel({required this.title});

  final String title;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Text(
        '$title\ncoming soon',
        textAlign: TextAlign.center,
        style: FluentTheme.of(context).typography.body,
      ),
    );
  }
}
