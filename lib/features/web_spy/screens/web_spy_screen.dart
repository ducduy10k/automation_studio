import 'package:fluent_ui/fluent_ui.dart';
import 'package:flutter/material.dart' show Icons;
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/interfaces/test_case.dart';
import '../../object_repository/providers/object_repository_provider.dart';
import '../providers/web_spy_provider.dart';
import '../services/web_inspector_service.dart';

/// Web Spy / Object Inspector screen.
class WebSpyScreen extends ConsumerWidget {
  const WebSpyScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final session = ref.watch(webSpySessionProvider);

    return ScaffoldPage(
      header: const PageHeader(title: Text('Web Spy')),
      content: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _buildToolbar(context, ref, session),
            const SizedBox(height: 16),
            if (session.isConnecting)
              const Center(child: ProgressRing())
            else if (session.error != null)
              _buildError(context, session.error!)
            else if (session.inspector != null)
              Expanded(
                child: _buildInspector(context, ref, session),
              )
            else
              _buildStartPrompt(context, ref),
          ],
        ),
      ),
    );
  }

  Widget _buildToolbar(BuildContext context, WidgetRef ref, WebSpySessionState session) {
    final urlController = TextEditingController(text: 'https://example.com');

    return Row(
      children: [
        if (session.engine == null)
          FilledButton(
            child: const Text('Start Browser'),
            onPressed: () => ref.read(webSpySessionProvider.notifier).startSession(),
          )
        else ...[
          SizedBox(
            width: 320,
            child: TextBox(
              controller: urlController,
              placeholder: 'Enter URL',
            ),
          ),
          const SizedBox(width: 8),
          Button(
            child: const Text('Navigate'),
            onPressed: () => ref
                .read(webSpySessionProvider.notifier)
                .navigate(urlController.text),
          ),
          const SizedBox(width: 8),
          Button(
            child: const Text('Stop'),
            onPressed: () => ref.read(webSpySessionProvider.notifier).stopSession(),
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
            Icons.travel_explore,
            size: 64,
            color: FluentTheme.of(context).inactiveColor,
          ),
          const SizedBox(height: 16),
          Text(
            'Start a browser session to inspect elements',
            style: FluentTheme.of(context).typography.bodyLarge,
          ),
          const SizedBox(height: 16),
          FilledButton(
            child: const Text('Start Browser'),
            onPressed: () => ref.read(webSpySessionProvider.notifier).startSession(),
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

  Future<void> _captureElement(BuildContext context, WidgetRef ref) async {
    final name = await _askName(context, 'Object name');
    if (name == null || name.isEmpty || !context.mounted) return;

    final object = ref.read(webSpySessionProvider.notifier).createObjectFromSelection(name: name);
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

  Future<void> _recordClickStep(BuildContext context, WidgetRef ref) async {
    final name = await _askName(context, 'Object name');
    if (name == null || !context.mounted) return;

    final steps = ref.read(webSpySessionProvider.notifier).createStepsFromSelection(name: name);
    _showSteps(context, steps);
  }

  Future<void> _recordSetTextStep(BuildContext context, WidgetRef ref) async {
    final name = await _askName(context, 'Object name');
    if (name == null || !context.mounted) return;
    final text = await _askName(context, 'Text to enter');
    if (text == null || !context.mounted) return;

    final steps = ref.read(webSpySessionProvider.notifier).createStepsFromSelection(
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

  Widget _buildInspector(BuildContext context, WidgetRef ref, WebSpySessionState session) {
    return Row(
      children: [
        Expanded(
          flex: 2,
          child: Card(
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: _DomTreeView(
                inspector: session.inspector!,
                selectedNodeId: session.selectedNodeId,
                onSelect: (nodeId) => ref.read(webSpySessionProvider.notifier).selectNode(nodeId),
              ),
            ),
          ),
        ),
        const SizedBox(width: 16),
        Expanded(
          flex: 1,
          child: Card(
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: _ElementDetails(
                element: session.selectedElement,
                onAddToRepository: () => _captureElement(context, ref),
                onRecordClick: () => _recordClickStep(context, ref),
                onRecordSetText: () => _recordSetTextStep(context, ref),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _DomTreeView extends StatefulWidget {
  const _DomTreeView({
    required this.inspector,
    this.selectedNodeId,
    required this.onSelect,
  });

  final WebInspectorService inspector;
  final int? selectedNodeId;
  final ValueChanged<int> onSelect;

  @override
  State<_DomTreeView> createState() => _DomTreeViewState();
}

class _DomTreeViewState extends State<_DomTreeView> {
  Map<String, dynamic> _document = {};

  @override
  void initState() {
    super.initState();
    _loadDocument();
  }

  Future<void> _loadDocument() async {
    final doc = await widget.inspector.getDocument();
    setState(() => _document = doc);
  }

  @override
  Widget build(BuildContext context) {
    final rootNode = _document;
    if (rootNode.isEmpty) {
      return const Center(child: ProgressRing());
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('DOM Tree', style: FluentTheme.of(context).typography.bodyStrong),
        const SizedBox(height: 8),
        Expanded(
          child: SingleChildScrollView(
            child: _buildNode(rootNode, 0),
          ),
        ),
        Button(
          child: const Text('Refresh'),
          onPressed: _loadDocument,
        ),
      ],
    );
  }

  Widget _buildNode(Map<String, dynamic> node, int depth) {
    final nodeId = node['nodeId'] as int? ?? 0;
    final nodeName = (node['nodeName'] as String?)?.toLowerCase() ?? 'unknown';
    final children = (node['children'] as List<dynamic>?)?.cast<Map<String, dynamic>>() ?? [];
    final isSelected = widget.selectedNodeId == nodeId;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        GestureDetector(
          onTap: () => widget.onSelect(nodeId),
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
                Text(nodeName),
              ],
            ),
          ),
        ),
        ...children.where((c) => c['nodeType'] == 1).map((child) => _buildNode(child, depth + 1)),
      ],
    );
  }
}

class _ElementDetails extends StatelessWidget {
  const _ElementDetails({
    this.element,
    required this.onAddToRepository,
    required this.onRecordClick,
    required this.onRecordSetText,
  });

  final CapturedElement? element;
  final VoidCallback onAddToRepository;
  final VoidCallback onRecordClick;
  final VoidCallback onRecordSetText;

  @override
  Widget build(BuildContext context) {
    if (element == null) {
      return const Center(child: Text('Select an element'));
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('Element Details', style: FluentTheme.of(context).typography.bodyStrong),
        const SizedBox(height: 8),
        _detailRow('Tag', element!.nodeName),
        if (element!.text != null && element!.text!.isNotEmpty)
          _detailRow('Text', element!.text!),
        if (element!.cssSelector != null)
          _detailRow('CSS Selector', element!.cssSelector!),
        if (element!.xpath != null)
          _detailRow('XPath', element!.xpath!),
        const SizedBox(height: 12),
        Text('Attributes', style: FluentTheme.of(context).typography.bodyStrong),
        const SizedBox(height: 8),
        ...element!.attributes.entries.map((e) => _detailRow(e.key, e.value)),
        const SizedBox(height: 16),
        Button(
          child: const Text('Add to Object Repository'),
          onPressed: onAddToRepository,
        ),
        const SizedBox(height: 8),
        Button(
          child: const Text('Record Click Step'),
          onPressed: onRecordClick,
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
