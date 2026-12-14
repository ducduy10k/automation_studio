import 'package:fluent_ui/fluent_ui.dart';
import 'package:flutter/material.dart' show Icons;
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../providers/web_driver_update_provider.dart';

/// Screen for managing downloaded web drivers (Chrome for Testing + ChromeDriver).
class WebDriversScreen extends ConsumerStatefulWidget {
  const WebDriversScreen({super.key});

  @override
  ConsumerState<WebDriversScreen> createState() => _WebDriversScreenState();
}

class _WebDriversScreenState extends ConsumerState<WebDriversScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      ref.read(webDriverUpdateProvider.notifier).checkInstalled();
    });
  }

  @override
  Widget build(BuildContext context) {
    final theme = FluentTheme.of(context);
    final state = ref.watch(webDriverUpdateProvider);

    return ScaffoldPage(
      header: const PageHeader(title: Text('Web Drivers')),
      content: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Chrome for Testing',
              style: theme.typography.title,
            ),
            const SizedBox(height: 8),
            Text(
              'Download a managed Chrome browser and matching ChromeDriver so you do not need to install them manually.',
              style: theme.typography.body,
            ),
            const SizedBox(height: 16),
            if (state.installedVersion != null)
              InfoBar(
                title: const Text('Installed'),
                content: Text('Chrome for Testing ${state.installedVersion} is ready.'),
                severity: InfoBarSeverity.success,
              )
            else
              InfoBar(
                title: const Text('Not installed'),
                content: const Text('No managed Chrome for Testing installation found.'),
                severity: InfoBarSeverity.warning,
              ),
            const SizedBox(height: 16),
            if (state.isUpdating) ...[
              ProgressBar(value: state.progress / 100),
              const SizedBox(height: 8),
              Text(state.status, style: theme.typography.body),
            ] else
              FilledButton(
                onPressed: () => _download(context),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(Icons.download_outlined, size: 16),
                    const SizedBox(width: 8),
                    Text(state.installedVersion == null ? 'Download' : 'Update'),
                  ],
                ),
              ),
            if (state.error != null) ...[
              const SizedBox(height: 16),
              Text(
                'Error: ${state.error}',
                style: theme.typography.body?.copyWith(
                      color: const Color(0xFFEF4444),
                    ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Future<void> _download(BuildContext context) async {
    try {
      await ref.read(webDriverUpdateProvider.notifier).update();
    } on Exception catch (e) {
      if (context.mounted) {
        showDialog(
          context: context,
          builder: (context) => ContentDialog(
            title: const Text('Download failed'),
            content: Text(e.toString()),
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
  }
}
