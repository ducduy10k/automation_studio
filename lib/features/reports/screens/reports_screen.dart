import 'package:fluent_ui/fluent_ui.dart';
import 'package:flutter/material.dart' show Icons;
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../runtime/runner/test_runner.dart';
import '../providers/test_run_provider.dart';

/// Reports and execution history screen.
class ReportsScreen extends ConsumerWidget {
  const ReportsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final history = ref.watch(testRunHistoryProvider);
    final runningCount = ref.watch(runningTestCountProvider);

    return ScaffoldPage(
      header: PageHeader(
        title: const Text('Reports'),
        commandBar: CommandBar(
          primaryItems: [
            CommandBarButton(
              icon: const Icon(Icons.delete_outline),
              label: const Text('Clear History'),
              onPressed: history.isEmpty
                  ? null
                  : () => ref.read(testRunHistoryProvider.notifier).clear(),
            ),
          ],
        ),
      ),
      content: history.isEmpty
          ? _buildEmptyState(context)
          : ListView.builder(
              padding: const EdgeInsets.all(12),
              itemCount: history.length,
              itemBuilder: (context, index) {
                final result = history[index];
                return _RunResultCard(
                  result: result,
                  expanded: index == 0 && runningCount == 0,
                );
              },
            ),
    );
  }

  Widget _buildEmptyState(BuildContext context) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            FluentIcons.chart,
            size: 64,
            color: FluentTheme.of(context).inactiveColor,
          ),
          const SizedBox(height: 16),
          Text(
            'Execution reports will appear here',
            style: FluentTheme.of(context).typography.bodyLarge,
          ),
          const SizedBox(height: 8),
          Text(
            'Run your first test case to generate a report.',
            style: FluentTheme.of(context).typography.body,
          ),
        ],
      ),
    );
  }
}

class _RunResultCard extends StatefulWidget {
  const _RunResultCard({required this.result, this.expanded = false});

  final TestRunResult result;
  final bool expanded;

  @override
  State<_RunResultCard> createState() => _RunResultCardState();
}

class _RunResultCardState extends State<_RunResultCard> {
  late bool _expanded;

  @override
  void initState() {
    super.initState();
    _expanded = widget.expanded;
  }

  @override
  Widget build(BuildContext context) {
    final result = widget.result;
    final success = result.success;
    final duration = result.duration;

    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          ListTile(
            leading: Icon(
              success ? Icons.check_circle_outline : Icons.error_outline,
              color: success ? Colors.green : Colors.red,
              size: 24,
            ),
            title: Text('Run ${result.runId.substring(0, 8)}'),
            subtitle: Text(
              'Test case: ${result.testCaseId}\n'
              '${duration != null ? 'Duration: ${duration.inSeconds}s ${duration.inMilliseconds % 1000}ms' : 'Duration: unknown'}',
            ),
            trailing: IconButton(
              icon: Icon(
                _expanded ? Icons.expand_less : Icons.expand_more,
                size: 20,
              ),
              onPressed: () => setState(() => _expanded = !_expanded),
            ),
          ),
          if (result.error != null)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
              child: InfoBar(
                title: const Text('Run failed'),
                content: Text(result.error!.message),
                severity: InfoBarSeverity.error,
              ),
            ),
          if (_expanded) ...[
            const Divider(),
            Padding(
              padding: const EdgeInsets.all(12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: result.stepResults.isEmpty
                    ? [const Text('No step results recorded')]
                    : result.stepResults.map((step) {
                        return _buildStepRow(step);
                      }).toList(),
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildStepRow(StepRunResult step) {
    final success = step.success;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        children: [
          Icon(
            success ? Icons.check : Icons.close,
            size: 16,
            color: success ? Colors.green : Colors.red,
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              step.keywordId,
              style: FluentTheme.of(context).typography.body!,
            ),
          ),
          if (step.duration != null)
            Text(
              '${step.duration!.inMilliseconds}ms',
              style: FluentTheme.of(context).typography.caption!,
            ),
        ],
      ),
    );
  }
}
