import 'package:fluent_ui/fluent_ui.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:window_manager/window_manager.dart';

import '../features/settings/providers/settings_provider.dart';
import 'theme/app_theme.dart';
import 'workbench/ide_workbench.dart';

/// Root application widget.
class AutomationStudioApp extends ConsumerWidget {
  const AutomationStudioApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final themeMode = ref.watch(settingsProvider).themeMode;

    return FluentApp(
      title: 'appTitle'.tr(),
      debugShowCheckedModeBanner: false,
      theme: AppTheme.lightTheme,
      darkTheme: AppTheme.darkTheme,
      themeMode: themeMode,
      localizationsDelegates: context.localizationDelegates,
      supportedLocales: context.supportedLocales,
      locale: context.locale,
      home: const _AppWindow(
        child: IdeWorkbench(),
      ),
    );
  }
}

/// Initializes desktop window and wraps the main workbench.
class _AppWindow extends StatefulWidget {
  const _AppWindow({required this.child});

  final Widget child;

  @override
  State<_AppWindow> createState() => _AppWindowState();
}

class _AppWindowState extends State<_AppWindow> with WindowListener {
  @override
  void initState() {
    super.initState();
    windowManager.addListener(this);
    _initWindow();
  }

  Future<void> _initWindow() async {
    await windowManager.ensureInitialized();
    await windowManager.waitUntilReadyToShow(
      const WindowOptions(
        size: Size(1440, 900),
        center: true,
        backgroundColor: Colors.transparent,
        skipTaskbar: false,
        titleBarStyle: TitleBarStyle.hidden,
        windowButtonVisibility: false,
      ),
      () async {
        await windowManager.show();
        await windowManager.focus();
      },
    );
  }

  @override
  void dispose() {
    windowManager.removeListener(this);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return widget.child;
  }
}
