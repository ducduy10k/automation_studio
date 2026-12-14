import 'package:fluent_ui/fluent_ui.dart';
import 'package:flutter/material.dart' show Icons;
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../features/project_manager/providers/project_provider.dart';

/// Bottom status bar of the IDE workbench.
class StatusBar extends ConsumerWidget {
  const StatusBar({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = FluentTheme.of(context);
    final project = ref.watch(currentProjectProvider);

    return Container(
      height: 24,
      padding: const EdgeInsets.symmetric(horizontal: 12),
      decoration: BoxDecoration(
        color: theme.brightness == Brightness.light
            ? const Color(0xFFE2E8F0)
            : const Color(0xFF1E293B),
        border: Border(
          top: BorderSide(
            color: theme.brightness == Brightness.light
                ? const Color(0xFFCBD5E1)
                : const Color(0xFF334155),
          ),
        ),
      ),
      child: Row(
        children: [
          Icon(Icons.check_circle, size: 12, color: const Color(0xFF22C55E)),
          const SizedBox(width: 6),
          Text(
            'Ready',
            style: theme.typography.caption?.copyWith(fontSize: 11),
          ),
          const SizedBox(width: 16),
          if (project != null)
            Text(
              'Project: ${project.name}',
              style: theme.typography.caption?.copyWith(fontSize: 11),
            )
          else
            Text(
              'No project opened',
              style: theme.typography.caption?.copyWith(fontSize: 11),
            ),
          const Spacer(),
          Text(
            'UTF-8',
            style: theme.typography.caption?.copyWith(fontSize: 11),
          ),
          const SizedBox(width: 16),
          Text(
            'Version 1.0.0',
            style: theme.typography.caption?.copyWith(fontSize: 11),
          ),
        ],
      ),
    );
  }
}
