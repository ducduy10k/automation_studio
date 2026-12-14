import 'dart:convert';

import 'package:file_picker/file_picker.dart';
import 'package:fluent_ui/fluent_ui.dart';
import 'package:flutter/material.dart' show Icons;
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/interfaces/test_case.dart';
import '../../object_repository/providers/object_repository_provider.dart';
import '../providers/mobile_spy_provider.dart';
import '../services/mobile_inspector_service.dart';

/// Mobile Spy / Object Inspector screen.
class MobileSpyScreen extends ConsumerWidget {
  const MobileSpyScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final session = ref.watch(mobileSpySessionProvider);

    return ScaffoldPage(
      header: const PageHeader(title: Text('Mobile Spy')),
      content: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _buildToolbar(context, ref, session),
            const SizedBox(height: 16),
            if (session.isConnecting)
              const Expanded(child: Center(child: ProgressRing()))
            else if (session.error != null)
              _buildError(context, session.error!)
            else if (session.service != null)
              Expanded(child: _buildInspector(context, ref, session))
            else
              Expanded(child: _buildStartPrompt(context, ref)),
          ],
        ),
      ),
    );
  }

  Widget _buildToolbar(
    BuildContext context,
    WidgetRef ref,
    MobileSpySessionState session,
  ) {
    final devicesAsync = ref.watch(androidDevicesProvider);

    return Wrap(
      spacing: 12,
      runSpacing: 8,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        ComboBox<String>(
          value: session.platformName,
          items: const [
            ComboBoxItem(value: 'Android', child: Text('Android')),
            ComboBoxItem(value: 'iOS', child: Text('iOS')),
          ],
          onChanged: (value) {
            if (value != null) {
              ref.read(mobileSpySessionProvider.notifier).setPlatform(value);
            }
          },
        ),
        if (session.platformName == 'Android')
          SizedBox(
            width: 240,
            child: devicesAsync.when(
              data: (devices) {
                final items = devices
                    .map(
                      (d) => ComboBoxItem(
                        value: d.serial,
                        child: Text('${d.model} (${d.serial})'),
                      ),
                    )
                    .toList();
                return ComboBox<String>(
                  value: session.deviceName,
                  items: items,
                  placeholder: const Text('Select device'),
                  onChanged: (value) => ref
                      .read(mobileSpySessionProvider.notifier)
                      .setDevice(value),
                );
              },
              loading: () => const SizedBox(
                height: 32,
                child: Center(child: ProgressRing()),
              ),
              error: (_, __) => const Text('Unable to list devices'),
            ),
          )
        else
          SizedBox(
            width: 200,
            child: TextBox(
              placeholder: 'Device name / UDID',
              onChanged: (value) => ref
                  .read(mobileSpySessionProvider.notifier)
                  .setDevice(value),
            ),
          ),
        Button(
          child: const Text('Choose App'),
          onPressed: () async {
            final result = await FilePicker.platform.pickFiles(
              type: FileType.any,
              allowMultiple: false,
            );
            final path = result?.files.single.path;
            if (path != null) {
              ref.read(mobileSpySessionProvider.notifier).setAppPath(path);
            }
          },
        ),
        if (session.appPath != null)
          Text('App: ${session.appPath!.split('/').last}'),
        if (session.service == null)
          FilledButton(
            child: const Text('Start Session'),
            onPressed: () =>
                ref.read(mobileSpySessionProvider.notifier).startSession(),
          )
        else ...[
          Button(
            child: const Text('Refresh'),
            onPressed: () => ref.read(mobileSpySessionProvider.notifier).refresh(),
          ),
          Button(
            child: const Text('Stop'),
            onPressed: () =>
                ref.read(mobileSpySessionProvider.notifier).stopSession(),
          ),
        ],
      ],
    );
  }

  Widget _buildStartPrompt(BuildContext context, WidgetRef ref) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            Icons.phone_android,
            size: 64,
            color: FluentTheme.of(context).inactiveColor,
          ),
          const SizedBox(height: 16),
          Text(
            'Start a mobile session to inspect elements',
            style: FluentTheme.of(context).typography.bodyLarge,
          ),
        ],
      ),
    );
  }

  Widget _buildError(BuildContext context, String error) {
    return Card(
      backgroundColor: const Color(0xFFFFF5F5),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Text('Error: $error'),
      ),
    );
  }

  Future<void> _captureNode(BuildContext context, WidgetRef ref) async {
    final name = await _askName(context, 'Object name');
    if (name == null || name.isEmpty || !context.mounted) return;

    final object = ref.read(mobileSpySessionProvider.notifier).createObjectFromSelection(name: name);
    if (object == null) return;

    await ref.read(objectRepositoryProvider.notifier).saveObject(object);
    if (context.mounted) {
      await displayInfoBar(
        context,
        builder: (context, close) => InfoBar(
          title: const Text('Object saved'),
          content: Text('${object.name} added to Object Repository'),
          severity: InfoBarSeverity.success,
          onClose: close,
        ),
      );
    }
  }

  Future<void> _recordTapStep(BuildContext context, WidgetRef ref) async {
    final name = await _askName(context, 'Object name');
    if (name == null || !context.mounted) return;

    final steps = ref.read(mobileSpySessionProvider.notifier).createStepsFromSelection(name: name);
    _showSteps(context, steps);
  }

  Future<void> _recordSetTextStep(BuildContext context, WidgetRef ref) async {
    final name = await _askName(context, 'Object name');
    if (name == null || !context.mounted) return;
    final text = await _askName(context, 'Text to enter');
    if (text == null || !context.mounted) return;

    final steps = ref.read(mobileSpySessionProvider.notifier).createStepsFromSelection(
          name: name,
          textToEnter: text,
        );
    _showSteps(context, steps);
  }

  Future<String?> _askName(BuildContext context, String label) async {
    final controller = TextEditingController();
    return showDialog<String>(
      context: context,
      builder: (context) => ContentDialog(
        title: Text(label),
        content: TextBox(
          controller: controller,
          placeholder: label,
        ),
        actions: [
          Button(
            child: const Text('Cancel'),
            onPressed: () => Navigator.of(context).pop(),
          ),
          FilledButton(
            child: const Text('OK'),
            onPressed: () => Navigator.of(context).pop(controller.text.trim()),
          ),
        ],
      ),
    );
  }

  void _showSteps(BuildContext context, List<TestStep> steps) {
    showDialog(
      context: context,
      builder: (context) => ContentDialog(
        title: const Text('Recorded Steps'),
        content: SizedBox(
          width: 400,
          height: 200,
          child: ListView.builder(
            itemCount: steps.length,
            itemBuilder: (context, index) {
              final step = steps[index];
              return ListTile(
                title: Text(step.keywordId),
                subtitle: Text(step.comment ?? ''),
              );
            },
          ),
        ),
        actions: [
          Button(
            child: const Text('Close'),
            onPressed: () => Navigator.of(context).pop(),
          ),
        ],
      ),
    );
  }

  Widget _buildInspector(
    BuildContext context,
    WidgetRef ref,
    MobileSpySessionState session,
  ) {
    return Row(
      children: [
        Expanded(
          flex: 3,
          child: Card(
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Screenshot',
                    style: FluentTheme.of(context).typography.bodyStrong,
                  ),
                  const SizedBox(height: 8),
                  Expanded(
                    child: Center(
                      child: session.screenshotBase64 != null
                          ? Image.memory(
                              base64Decode(session.screenshotBase64!),
                              fit: BoxFit.contain,
                            )
                          : const Text('No screenshot available'),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
        const SizedBox(width: 16),
        Expanded(
          flex: 2,
          child: Card(
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Element Tree',
                    style: FluentTheme.of(context).typography.bodyStrong,
                  ),
                  const SizedBox(height: 8),
                  Expanded(
                    child: SingleChildScrollView(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: session.nodes
                            .map((node) => _buildNode(context, ref, node, 0))
                            .toList(),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
        const SizedBox(width: 16),
        Expanded(
          flex: 2,
          child: Card(
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: _ElementDetails(
                node: session.selectedNode,
                onTap: () {
                  final node = session.selectedNode;
                  if (node != null) {
                    ref.read(mobileSpySessionProvider.notifier).tapNode(node);
                  }
                },
                onAddToRepository: () => _captureNode(context, ref),
                onRecordTap: () => _recordTapStep(context, ref),
                onRecordSetText: () => _recordSetTextStep(context, ref),
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildNode(
    BuildContext context,
    WidgetRef ref,
    MobileNode node,
    int depth,
  ) {
    final isSelected = ref.watch(mobileSpySessionProvider).selectedNode == node;
    final label = node.attributes['resource-id'] ??
        node.attributes['content-desc'] ??
        node.attributes['text'] ??
        node.tag;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        GestureDetector(
          onTap: () => ref.read(mobileSpySessionProvider.notifier).selectNode(node),
          child: Container(
            padding: EdgeInsets.only(left: depth * 16.0, top: 2, bottom: 2),
            color: isSelected ? const Color(0xFFDBEAFE) : Colors.transparent,
            child: Row(
              children: [
                Icon(
                  Icons.code,
                  size: 16,
                  color: FluentTheme.of(context).accentColor,
                ),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    '${node.tag}: $label',
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ],
            ),
          ),
        ),
        ...node.children.map(
          (child) => _buildNode(context, ref, child, depth + 1),
        ),
      ],
    );
  }
}

class _ElementDetails extends StatelessWidget {
  const _ElementDetails({
    this.node,
    required this.onTap,
    required this.onAddToRepository,
    required this.onRecordTap,
    required this.onRecordSetText,
  });

  final MobileNode? node;
  final VoidCallback onTap;
  final VoidCallback onAddToRepository;
  final VoidCallback onRecordTap;
  final VoidCallback onRecordSetText;

  @override
  Widget build(BuildContext context) {
    if (node == null) {
      return const Center(child: Text('Select an element'));
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Element Details',
          style: FluentTheme.of(context).typography.bodyStrong,
        ),
        const SizedBox(height: 8),
        _detailRow('Tag', node!.tag),
        _detailRow('Strategy', node!.strategy),
        _detailRow('Locator', node!.locator ?? '-'),
        const SizedBox(height: 12),
        Text(
          'Attributes',
          style: FluentTheme.of(context).typography.bodyStrong,
        ),
        const SizedBox(height: 8),
        ...node!.attributes.entries.map((e) => _detailRow(e.key, e.value)),
        const SizedBox(height: 16),
        Button(
          child: const Text('Tap Element'),
          onPressed: onTap,
        ),
        const SizedBox(height: 8),
        Button(
          child: const Text('Add to Object Repository'),
          onPressed: onAddToRepository,
        ),
        const SizedBox(height: 8),
        Button(
          child: const Text('Record Tap Step'),
          onPressed: onRecordTap,
        ),
        const SizedBox(height: 8),
        Button(
          child: const Text('Record Set Text Step'),
          onPressed: onRecordSetText,
        ),
      ],
    );
  }

  Widget _detailRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 2),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 100,
            child: Text(
              '$label:',
              style: const TextStyle(fontWeight: FontWeight.w600),
            ),
          ),
          Expanded(child: SelectableText(value)),
        ],
      ),
    );
  }
}
