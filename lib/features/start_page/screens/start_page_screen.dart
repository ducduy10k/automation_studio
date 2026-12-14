import 'package:fluent_ui/fluent_ui.dart';
import 'package:flutter/material.dart' show Icons;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../project_manager/dialogs/new_project_dialog.dart';
import '../../project_manager/providers/project_provider.dart';
import '../../../app/providers/workspace_provider.dart';
import '../../settings/screens/settings_screen.dart';

/// The IDE Start Page / Welcome screen shown when no document is open.
class StartPageScreen extends ConsumerWidget {
  const StartPageScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = FluentTheme.of(context);

    return ScaffoldPage(
      content: SingleChildScrollView(
        padding: const EdgeInsets.all(32),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Logo / version header
            Row(
              children: [
                Icon(Icons.auto_awesome, size: 40, color: theme.accentColor),
                const SizedBox(width: 12),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Automation Studio',
                      style: theme.typography.title?.copyWith(fontSize: 28),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      'Version 1.0.0 | Check for updates',
                      style: theme.typography.caption,
                    ),
                  ],
                ),
              ],
            ),
            const SizedBox(height: 32),

            // Compact welcome banner
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
              decoration: BoxDecoration(
                color: theme.brightness == Brightness.light
                    ? const Color(0xFFEEF2FF)
                    : const Color(0xFF1E293B),
                borderRadius: BorderRadius.circular(4),
                border: Border.all(
                  color: theme.brightness == Brightness.light
                      ? const Color(0xFFDCE6FF)
                      : const Color(0xFF334155),
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Chào mừng đến Automation Studio',
                    style: theme.typography.title,
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Tạo dự án mới hoặc mở dự án đã có để bắt đầu.',
                    style: theme.typography.body,
                  ),
                  const SizedBox(height: 12),
                  FilledButton(
                    onPressed: () => showNewProjectDialog(context),
                    child: const Text('Tạo dự án mới'),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 32),

            // Recent projects quick list
            Consumer(
              builder: (context, ref, child) {
                final recent = ref.watch(recentProjectsProvider);
                if (recent.isEmpty) return const SizedBox.shrink();
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Recent Projects', style: theme.typography.bodyStrong),
                    const SizedBox(height: 8),
                    ...recent.take(5).map((project) {
                      return GestureDetector(
                        onTap: () async {
                          await ref.read(currentProjectProvider.notifier).openProject(project.path);
                        },
                        child: Container(
                          width: double.infinity,
                          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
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
                              const Icon(Icons.folder_outlined, size: 18),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(project.name, style: theme.typography.bodyStrong),
                                    Text(project.path, style: theme.typography.caption),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                      );
                    }),
                    const SizedBox(height: 24),
                  ],
                );
              },
            ),

            // Helpful links
            Text('Resources', style: theme.typography.bodyStrong),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                _LinkButton(
                  icon: Icons.menu_book_outlined,
                  label: 'Documentation',
                  onPressed: () => _openDocumentation(context),
                ),
                _LinkButton(
                  icon: Icons.settings_outlined,
                  label: 'Settings',
                  onPressed: () => _openSettings(ref),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _openDocumentation(BuildContext context) async {
    final uri = Uri.file(
      '/home/coder/duynd11/automation_studio/docs/README.md',
    );
    if (await canLaunchUrl(uri)) {
      await launchUrl(uri);
    } else {
      if (context.mounted) {
        showDialog(
          context: context,
          builder: (context) => ContentDialog(
            title: const Text('Documentation'),
            content: const Text('Không thể mở tài liệu. Vui lòng kiểm tra file docs/README.md.'),
            actions: [
              Button(
                onPressed: () => Navigator.of(context).pop(),
                child: const Text('Đóng'),
              ),
            ],
          ),
        );
      }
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
}

class _LinkButton extends StatelessWidget {
  const _LinkButton({
    required this.icon,
    required this.label,
    required this.onPressed,
  });

  final IconData icon;
  final String label;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return Button(
      onPressed: onPressed,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 16),
          const SizedBox(width: 6),
          Text(label),
        ],
      ),
    );
  }
}
