import 'package:fluent_ui/fluent_ui.dart';
import 'package:flutter/material.dart' show Icons;
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../web_drivers/providers/web_driver_update_provider.dart';
import '../models/diagnostic_item.dart';
import '../providers/environment_doctor_provider.dart';

/// Environment Doctor screen.
class EnvironmentDoctorScreen extends ConsumerWidget {
  const EnvironmentDoctorScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final reportAsync = ref.watch(environmentDoctorProvider);
    final driverState = ref.watch(webDriverUpdateProvider);

    WidgetsBinding.instance.addPostFrameCallback((_) {
      ref.read(webDriverUpdateProvider.notifier).checkInstalled();
    });

    return ScaffoldPage(
      header: const PageHeader(title: Text('Environment Doctor')),
      content: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                FilledButton(
                  child: const Text('Run Diagnostics'),
                  onPressed: () => ref
                      .read(environmentDoctorProvider.notifier)
                      .runDiagnosis(),
                ),
                const SizedBox(width: 12),
                Button(
                  onPressed: driverState.isUpdating
                      ? null
                      : () async {
                          try {
                            await ref
                                .read(webDriverUpdateProvider.notifier)
                                .update();
                          } on Exception {
                            // Error is already captured in the provider state.
                          }
                          await ref
                              .read(environmentDoctorProvider.notifier)
                              .runDiagnosis();
                        },
                  child: Text(
                    driverState.installedVersion == null
                        ? 'Update WebDrivers'
                        : 'Update WebDrivers (${driverState.installedVersion})',
                  ),
                ),
                const SizedBox(width: 12),
                if (driverState.isUpdating) ...[
                  SizedBox(
                    width: 120,
                    child: ProgressBar(
                      value: driverState.progress / 100,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Text(driverState.status),
                ] else if (driverState.error != null)
                  Expanded(
                    child: Text(
                      'Driver update failed: ${driverState.error}',
                      style: FluentTheme.of(context).typography.body?.copyWith(
                            color: const Color(0xFFEF4444),
                          ),
                    ),
                  ),
                if (!driverState.isUpdating && driverState.error == null)
                  reportAsync.maybeWhen(
                    data: (report) => report.checkedAt != null
                        ? Text(
                            'Last check: ${report.checkedAt}',
                            style: FluentTheme.of(context).typography.body,
                          )
                        : const SizedBox.shrink(),
                    orElse: () => const SizedBox.shrink(),
                  ),
              ],
            ),
            const SizedBox(height: 16),
            Expanded(
              child: reportAsync.when(
                data: (report) {
                  if (report.items.isEmpty) {
                    return const Center(
                      child: Text('Click "Run Diagnostics" to start'),
                    );
                  }
                  return ListView.builder(
                    itemCount: report.items.length,
                    itemBuilder: (context, index) {
                      final item = report.items[index];
                      return _DiagnosticTile(item: item);
                    },
                  );
                },
                loading: () => const Center(child: ProgressRing()),
                error: (error, _) => Center(
                  child: Text('Error: $error'),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _DiagnosticTile extends StatelessWidget {
  const _DiagnosticTile({required this.item});

  final DiagnosticItem item;

  @override
  Widget build(BuildContext context) {
    final (icon, color) = _statusIcon(item.status);

    return Card(
      margin: const EdgeInsets.only(bottom: 8),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Row(
          children: [
            Icon(icon, color: color, size: 24),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    item.name,
                    style: FluentTheme.of(context).typography.bodyStrong,
                  ),
                  if (item.message != null)
                    Text(
                      item.message!,
                      style: FluentTheme.of(context).typography.body,
                    ),
                  if (item.version != null)
                    Text(
                      'Version/Path: ${item.version}',
                      style: FluentTheme.of(context).typography.caption,
                    ),
                  if (item.remediation != null)
                    Text(
                      'Fix: ${item.remediation}',
                      style: FluentTheme.of(context).typography.caption?.copyWith(
                            color: const Color(0xFFF59E0B),
                          ),
                    ),
                ],
              ),
            ),
            if (item.remediation != null)
              IconButton(
                icon: const Icon(Icons.content_copy),
                onPressed: () async {
                  await Clipboard.setData(
                    ClipboardData(text: item.remediation!),
                  );
                  if (context.mounted) {
                    await displayInfoBar(
                      context,
                      builder: (context, close) => InfoBar(
                        title: const Text('Copied to clipboard'),
                        content: Text(item.remediation!),
                        severity: InfoBarSeverity.success,
                        onClose: close,
                      ),
                    );
                  }
                },
              ),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
              decoration: BoxDecoration(
                color: color.withAlpha(25),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Text(
                item.status.name,
                style: FluentTheme.of(context).typography.caption?.copyWith(
                      color: color,
                      fontWeight: FontWeight.w600,
                    ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  (IconData, Color) _statusIcon(DiagnosticStatus status) {
    switch (status) {
      case DiagnosticStatus.ready:
        return (Icons.check_circle_outline, const Color(0xFF22C55E));
      case DiagnosticStatus.warning:
        return (Icons.warning_amber_outlined, const Color(0xFFF59E0B));
      case DiagnosticStatus.notInstalled:
      case DiagnosticStatus.misconfigured:
      case DiagnosticStatus.treatmentRequired:
        return (Icons.error_outline, const Color(0xFFEF4444));
      case DiagnosticStatus.unsupported:
        return (Icons.block_outlined, const Color(0xFF9CA3AF));
    }
  }
}
