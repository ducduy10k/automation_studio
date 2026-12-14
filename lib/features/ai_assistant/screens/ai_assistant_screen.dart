import 'package:fluent_ui/fluent_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../providers/ai_assistant_provider.dart';

/// AI Assistant panel for test generation and analysis.
class AiAssistantScreen extends ConsumerWidget {
  const AiAssistantScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(aiAssistantProvider);
    final promptController = TextEditingController();

    return ScaffoldPage(
      header: const PageHeader(title: Text('AI Assistant')),
      content: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _buildConfigPanel(context, ref, state),
            const SizedBox(height: 16),
            TextBox(
              controller: promptController,
              placeholder: 'Describe the test case you want to generate...',
              maxLines: 5,
            ),
            const SizedBox(height: 8),
            FilledButton(
              child: state.isLoading
                  ? const ProgressRing()
                  : const Text('Generate Test Case'),
              onPressed: state.isLoading
                  ? null
                  : () => ref
                      .read(aiAssistantProvider.notifier)
                      .generateTestCase(promptController.text),
            ),
            if (state.error != null)
              Padding(
                padding: const EdgeInsets.only(top: 12),
                child: Text(
                  'Error: ${state.error}',
                  style: TextStyle(color: Colors.errorPrimaryColor),
                ),
              ),
            if (state.lastResponse != null) ...[
              const SizedBox(height: 16),
              Text('Response', style: FluentTheme.of(context).typography.bodyStrong),
              const SizedBox(height: 8),
              Expanded(
                child: Card(
                  child: Padding(
                    padding: const EdgeInsets.all(12),
                    child: SingleChildScrollView(
                      child: SelectableText(state.lastResponse!),
                    ),
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildConfigPanel(BuildContext context, WidgetRef ref, AiAssistantState state) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Configuration', style: FluentTheme.of(context).typography.bodyStrong),
            const SizedBox(height: 8),
            ComboBox<AiProvider>(
              value: state.provider,
              items: AiProvider.values
                  .map((p) => ComboBoxItem(value: p, child: Text(p.name)))
                  .toList(),
              onChanged: (provider) {
                if (provider != null) {
                  ref.read(aiAssistantProvider.notifier).setProvider(provider);
                }
              },
            ),
            const SizedBox(height: 8),
            TextBox(
              placeholder: 'API Key',
              obscureText: true,
              onChanged: (value) => ref.read(aiAssistantProvider.notifier).setApiKey(value),
            ),
            const SizedBox(height: 8),
            TextBox(
              placeholder: 'Model (e.g. gpt-4o)',
              controller: TextEditingController(text: state.model),
              onChanged: (value) => ref.read(aiAssistantProvider.notifier).setModel(value),
            ),
          ],
        ),
      ),
    );
  }
}
