import 'package:fluent_ui/fluent_ui.dart';
import 'package:flutter/material.dart' show Icons;
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../features/start_page/screens/start_page_screen.dart';
import '../../features/test_cases/providers/test_case_provider.dart';
import '../providers/workspace_provider.dart';

/// Main workspace with document tabs and tab content.
class WorkspaceArea extends ConsumerWidget {
  const WorkspaceArea({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(workspaceProvider);
    final theme = FluentTheme.of(context);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // Tab bar
        Container(
          height: 32,
          color: theme.brightness == Brightness.light
              ? const Color(0xFFF8FAFC)
              : const Color(0xFF0F172A),
          child: state.tabs.isEmpty
              ? const SizedBox.shrink()
              : ListView.builder(
                  scrollDirection: Axis.horizontal,
                  itemCount: state.tabs.length,
                  itemBuilder: (context, index) {
                    final tab = state.tabs[index];
                    final active = tab.id == state.activeTabId;
                    final title = _tabTitle(ref, tab);
                    return _Tab(
                      tab: tab,
                      title: title,
                      active: active,
                      onTap: () => ref.read(workspaceProvider.notifier).activateTab(tab.id),
                      onClose: () => _confirmCloseTab(context, ref, tab),
                    );
                  },
                ),
        ),
        Container(
          height: 1,
          color: theme.brightness == Brightness.light
              ? const Color(0xFFE2E8F0)
              : const Color(0xFF334155),
        ),
        // Tab content
        Expanded(
          child: state.activeTabId == null
              ? const StartPageScreen()
              : Builder(
                  builder: (context) {
                    final tab = state.tabs.firstWhere(
                      (t) => t.id == state.activeTabId,
                    );
                    return tab.content;
                  },
                ),
        ),
      ],
    );
  }

  String _tabTitle(WidgetRef ref, WorkspaceTab tab) {
    if (tab.id.startsWith('test_case:')) {
      final filePath = tab.id.substring('test_case:'.length);
      final editorAsync = ref.watch(testCaseEditorProvider(filePath));
      final state = editorAsync.valueOrNull;
      final name = state?.testCase?.name ?? tab.title;
      return state?.isDirty == true ? '$name *' : name;
    }
    return tab.title;
  }

  Future<void> _confirmCloseTab(BuildContext context, WidgetRef ref, WorkspaceTab tab) async {
    if (tab.id.startsWith('test_case:')) {
      final filePath = tab.id.substring('test_case:'.length);
      final state = ref.read(testCaseEditorProvider(filePath)).valueOrNull;
      if (state?.isDirty == true) {
        final shouldSave = await showDialog<bool?>(
          context: context,
          builder: (context) => ContentDialog(
            title: Text('Save changes to "${state!.testCase!.name}"?'),
            content: const Text('Your changes will be lost if you do not save them.'),
            actions: [
              Button(
                onPressed: () => Navigator.pop(context, false),
                child: const Text('Don\'t Save'),
              ),
              FilledButton(
                onPressed: () => Navigator.pop(context, true),
                child: const Text('Save'),
              ),
              Button(
                onPressed: () => Navigator.pop(context, null),
                child: const Text('Cancel'),
              ),
            ],
          ),
        );
        if (shouldSave == null) return; // Cancel
        if (shouldSave) {
          await ref.read(testCaseEditorProvider(filePath).notifier).save();
        }
      }
    }
    ref.read(workspaceProvider.notifier).closeTab(tab.id);
  }
}

class _Tab extends StatelessWidget {
  const _Tab({
    required this.tab,
    required this.title,
    required this.active,
    required this.onTap,
    required this.onClose,
  });

  final WorkspaceTab tab;
  final String title;
  final bool active;
  final VoidCallback onTap;
  final VoidCallback onClose;

  @override
  Widget build(BuildContext context) {
    final theme = FluentTheme.of(context);

    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10),
        margin: const EdgeInsets.only(right: 1),
        decoration: BoxDecoration(
          color: active
              ? (theme.brightness == Brightness.light
                  ? Colors.white
                  : const Color(0xFF1E293B))
              : Colors.transparent,
          border: Border(
            bottom: BorderSide(
              color: active ? theme.accentColor : Colors.transparent,
              width: 2,
            ),
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(tab.icon, size: 14),
            const SizedBox(width: 6),
            Text(
              title,
              style: theme.typography.body?.copyWith(fontSize: 12),
            ),
            const SizedBox(width: 6),
            GestureDetector(
              onTap: onClose,
              child: const Icon(Icons.close, size: 14),
            ),
          ],
        ),
      ),
    );
  }
}
