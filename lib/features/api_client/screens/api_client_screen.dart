import 'package:fluent_ui/fluent_ui.dart';
import 'package:flutter/material.dart' show Icons;
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/api_request.dart';
import '../models/api_response.dart';
import '../providers/api_client_provider.dart';

/// API Client screen inspired by Postman.
class ApiClientScreen extends ConsumerStatefulWidget {
  const ApiClientScreen({super.key});

  @override
  ConsumerState<ApiClientScreen> createState() => _ApiClientScreenState();
}

class _ApiClientScreenState extends ConsumerState<ApiClientScreen> {
  @override
  void initState() {
    super.initState();
    Future.microtask(() {
      ref.read(apiRequestCollectionProvider.notifier).load();
    });
  }

  @override
  Widget build(BuildContext context) {
    final request = ref.watch(currentApiRequestProvider);

    return ScaffoldPage(
      header: const PageHeader(title: Text('API Client')),
      content: Padding(
        padding: const EdgeInsets.all(16),
        child: request == null
            ? _buildEmptyState(context, ref)
            : _buildRequestEditor(context, ref, request),
      ),
    );
  }

  Widget _buildEmptyState(BuildContext context, WidgetRef ref) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            Icons.send,
            size: 64,
            color: FluentTheme.of(context).inactiveColor,
          ),
          const SizedBox(height: 16),
          Text(
            'Create a request to get started',
            style: FluentTheme.of(context).typography.bodyLarge,
          ),
          const SizedBox(height: 16),
          FilledButton(
            child: const Text('New Request'),
            onPressed: () => ref.read(currentApiRequestProvider.notifier).createNew(),
          ),
        ],
      ),
    );
  }

  Widget _buildRequestEditor(BuildContext context, WidgetRef ref, ApiRequest request) {
    final response = ref.watch(apiResponseProvider);
    final savedRequests = ref.watch(apiRequestCollectionProvider);
    final urlController = TextEditingController(text: request.url);
    final bodyController = TextEditingController(text: request.body ?? '');
    final nameController = TextEditingController(text: request.name);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            SizedBox(
              width: 120,
              child: ComboBox<ApiMethod>(
                value: request.method,
                items: ApiMethod.values
                    .map((m) => ComboBoxItem(value: m, child: Text(m.name.toUpperCase())))
                    .toList(),
                onChanged: (method) {
                  if (method != null) {
                    ref.read(currentApiRequestProvider.notifier).update(request.copyWith(method: method));
                  }
                },
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: TextBox(
                controller: urlController,
                placeholder: 'Enter request URL',
                onChanged: (value) {
                  ref.read(currentApiRequestProvider.notifier).update(request.copyWith(url: value));
                },
              ),
            ),
            const SizedBox(width: 8),
            FilledButton(
              child: const Text('Send'),
              onPressed: () async {
                final service = ref.read(apiServiceProvider);
                final result = await service.send(request);
                ref.read(apiResponseProvider.notifier).state = result;
              },
            ),
          ],
        ),
        const SizedBox(height: 16),
        TextBox(
          controller: bodyController,
          placeholder: 'Request body',
          maxLines: 8,
          onChanged: (value) {
            ref.read(currentApiRequestProvider.notifier).update(request.copyWith(body: value));
          },
        ),
        const SizedBox(height: 16),
        Row(
          children: [
            Expanded(
              child: TextBox(
                controller: nameController,
                placeholder: 'Request name',
                onChanged: (value) {
                  ref.read(currentApiRequestProvider.notifier).update(request.copyWith(name: value));
                },
              ),
            ),
            const SizedBox(width: 8),
            Button(
              child: const Text('Save Request'),
              onPressed: () async {
                await ref.read(apiRequestCollectionProvider.notifier).save(request);
                if (context.mounted) {
                  await displayInfoBar(
                    context,
                    builder: (context, close) => InfoBar(
                      title: const Text('Request saved'),
                      severity: InfoBarSeverity.success,
                      onClose: close,
                    ),
                  );
                }
              },
            ),
          ],
        ),
        const SizedBox(height: 16),
        Text('Saved Requests', style: FluentTheme.of(context).typography.bodyStrong),
        const SizedBox(height: 8),
        SizedBox(
          height: 120,
          child: ListView.builder(
            itemCount: savedRequests.length,
            itemBuilder: (context, index) {
              final saved = savedRequests[index];
              return ListTile(
                title: Text(saved.name),
                subtitle: Text('${saved.method.name.toUpperCase()} ${saved.url}'),
                onPressed: () {
                  ref.read(currentApiRequestProvider.notifier).load(saved);
                },
              );
            },
          ),
        ),
        const SizedBox(height: 16),
        if (response != null)
          Expanded(
            child: _buildResponsePanel(context, response),
          ),
      ],
    );
  }

  Widget _buildResponsePanel(BuildContext context, ApiResponse response) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Text(
                  'Status: ${response.statusCode}',
                  style: FluentTheme.of(context).typography.bodyStrong,
                ),
                const SizedBox(width: 16),
                Text(
                  'Time: ${response.duration?.inMilliseconds ?? 0} ms',
                  style: FluentTheme.of(context).typography.body,
                ),
              ],
            ),
            if (response.error != null)
              Text(
                'Error: ${response.error}',
                style: TextStyle(color: Colors.errorPrimaryColor),
              ),
            const SizedBox(height: 8),
            Expanded(
              child: SingleChildScrollView(
                child: SelectableText(response.body),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
