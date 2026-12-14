import 'package:easy_localization/easy_localization.dart';
import 'package:fluent_ui/fluent_ui.dart';
import 'package:flutter/material.dart' show Icons;
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../features/settings/screens/settings_screen.dart';
import '../providers/navigation_provider.dart';
import '../providers/workspace_provider.dart';

/// A single item in the left activity bar.
class ActivityItem {
  const ActivityItem({
    required this.icon,
    required this.tooltip,
    required this.panelTitle,
  });

  final IconData icon;
  final String tooltip;
  final String panelTitle;
}

List<ActivityItem> _activities(BuildContext context) => [
      ActivityItem(
        icon: Icons.folder_outlined,
        tooltip: 'testsExplorer'.tr(),
        panelTitle: 'testsExplorer'.tr(),
      ),
      ActivityItem(
        icon: Icons.search_outlined,
        tooltip: 'search'.tr(),
        panelTitle: 'search'.tr(),
      ),
      ActivityItem(
        icon: Icons.source_outlined,
        tooltip: 'sourceControl'.tr(),
        panelTitle: 'sourceControl'.tr(),
      ),
      ActivityItem(
        icon: Icons.play_arrow_outlined,
        tooltip: 'testExecution'.tr(),
        panelTitle: 'testExecution'.tr(),
      ),
      ActivityItem(
        icon: Icons.assessment_outlined,
        tooltip: 'reports'.tr(),
        panelTitle: 'reports'.tr(),
      ),
      ActivityItem(
        icon: Icons.extension_outlined,
        tooltip: 'extensions'.tr(),
        panelTitle: 'extensions'.tr(),
      ),
      ActivityItem(
        icon: Icons.download_outlined,
        tooltip: 'webDrivers'.tr(),
        panelTitle: 'webDrivers'.tr(),
      ),
    ];

/// Left vertical activity bar that switches the side panel.
class ActivityBar extends ConsumerWidget {
  const ActivityBar({super.key});

  static List<ActivityItem> activities(BuildContext context) => _activities(context);

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = FluentTheme.of(context);
    final selected = ref.watch(selectedActivityIndexProvider);
    final isSidePanelVisible = ref.watch(sidePanelVisibleProvider);
    final activities = _activities(context);

    return Container(
      width: 42,
      color: theme.brightness == Brightness.light
          ? const Color(0xFFF1F5F9)
          : const Color(0xFF0F172A),
      child: Column(
        children: [
          const SizedBox(height: 4),
          for (var i = 0; i < activities.length; i++) ...[
            _ActivityButton(
              item: activities[i],
              selected: selected == i,
              onPressed: () {
                ref.read(selectedActivityIndexProvider.notifier).state = i;
                if (!isSidePanelVisible) {
                  ref.read(sidePanelVisibleProvider.notifier).state = true;
                }
              },
            ),
            const SizedBox(height: 2),
          ],
          const Spacer(),
          _ActivityButton(
            item: ActivityItem(
              icon: isSidePanelVisible
                  ? Icons.view_sidebar_outlined
                  : Icons.view_sidebar,
              tooltip: isSidePanelVisible ? 'hideSidePanel'.tr() : 'showSidePanel'.tr(),
              panelTitle: 'Side Panel',
            ),
            selected: false,
            onPressed: () => ref.read(sidePanelVisibleProvider.notifier).state = !isSidePanelVisible,
          ),
          const SizedBox(height: 2),
          _ActivityButton(
            item: ActivityItem(
              icon: Icons.settings_outlined,
              tooltip: 'settings'.tr(),
              panelTitle: 'settings'.tr(),
            ),
            selected: false,
            onPressed: () => _openSettings(ref),
          ),
          const SizedBox(height: 4),
        ],
      ),
    );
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

class _ActivityButton extends StatelessWidget {
  const _ActivityButton({
    required this.item,
    required this.selected,
    required this.onPressed,
  });

  final ActivityItem item;
  final bool selected;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final theme = FluentTheme.of(context);
    final color = selected ? theme.accentColor : theme.inactiveColor;

    return Tooltip(
      message: item.tooltip,
      child: GestureDetector(
        onTap: onPressed,
        child: Container(
          width: 34,
          height: 34,
          decoration: BoxDecoration(
            color: selected
                ? theme.accentColor.withOpacity(0.12)
                : Colors.transparent,
            borderRadius: BorderRadius.circular(4),
          ),
          child: Icon(item.icon, size: 20, color: color),
        ),
      ),
    );
  }
}
