import 'package:fluent_ui/fluent_ui.dart';
import 'package:flutter/material.dart' show Icons;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:multi_split_view/multi_split_view.dart';
import 'package:window_manager/window_manager.dart';

import '../providers/navigation_provider.dart';
import 'activity_bar.dart';
import 'app_menu_bar.dart';
import 'global_toolbar.dart';
import 'status_bar.dart';
import 'tests_explorer_panel.dart';
import 'workspace_area.dart';

/// Root IDE workbench with menu bar, toolbar, activity bar, resizable panels,
/// tab-based workspace and status bar.
class IdeWorkbench extends StatelessWidget {
  const IdeWorkbench({super.key});

  @override
  Widget build(BuildContext context) {
    return NavigationView(
      // We keep the custom title bar from the original shell.
      titleBar: const TitleBar(
        title: Text('Automation Studio'),
        isBackButtonVisible: false,
      ),
      content: const _WorkbenchBody(),
    );
  }
}

class _WorkbenchBody extends StatefulWidget {
  const _WorkbenchBody();

  @override
  State<_WorkbenchBody> createState() => _WorkbenchBodyState();
}

class _WorkbenchBodyState extends State<_WorkbenchBody> with WindowListener {
  final _splitController = MultiSplitViewController(
    areas: [
      Area(size: 280, min: 180),
      Area(flex: 1),
    ],
  );

  @override
  void initState() {
    super.initState();
    windowManager.addListener(this);
  }

  @override
  void dispose() {
    windowManager.removeListener(this);
    _splitController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        const AppMenuBar(),
        const GlobalToolbar(),
        Expanded(
          child: Row(
            children: [
              const ActivityBar(),
              Expanded(
                child: Consumer(
                  builder: (context, ref, child) {
                    final sidePanelVisible = ref.watch(sidePanelVisibleProvider);
                    if (!sidePanelVisible) {
                      return const WorkspaceArea();
                    }
                    return MultiSplitView(
                      controller: _splitController,
                      builder: (context, area) {
                        // area index 0 => left panel, index 1 => workspace
                        return area.index == 0
                            ? const TestsExplorerPanel()
                            : const WorkspaceArea();
                      },
                    );
                  },
                ),
              ),
            ],
          ),
        ),
        const StatusBar(),
      ],
    );
  }

  @override
  void onWindowClose() async {
    await windowManager.destroy();
  }
}
