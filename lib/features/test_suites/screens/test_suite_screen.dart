import 'package:fluent_ui/fluent_ui.dart';
import 'package:flutter/material.dart' show Icons;
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/providers/navigation_provider.dart';
import '../../../core/interfaces/test_case.dart';
import '../../object_repository/providers/object_repository_provider.dart';
import '../../profiles/models/execution_profile.dart';
import '../../profiles/providers/execution_profile_provider.dart';
import '../../devices/dialogs/device_picker_dialog.dart';
import '../../devices/models/device_info.dart';
import '../../project_manager/providers/project_provider.dart';
import '../../reports/providers/test_run_provider.dart';
import '../../settings/providers/settings_provider.dart';
import '../../test_cases/providers/test_case_provider.dart';
import '../models/test_suite.dart';
import '../providers/test_suite_provider.dart';

/// Test Suite explorer and editor.
class TestSuiteScreen extends ConsumerStatefulWidget {
  const TestSuiteScreen({super.key});

  @override
  ConsumerState<TestSuiteScreen> createState() => _TestSuiteScreenState();
}

class _TestSuiteScreenState extends ConsumerState<TestSuiteScreen> {
  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void didUpdateWidget(covariant TestSuiteScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    _load();
  }

  Future<void> _load() async {
    await ref.read(testSuiteListProvider.notifier).loadSuites();
    await ref.read(testCaseListProvider.notifier).loadTestCases();
  }

  @override
  Widget build(BuildContext context) {
    ref.listen(selectedPaneIndexProvider, (previous, next) {
      if (next == 3) _load();
    });

    final project = ref.watch(currentProjectProvider);
    final suites = ref.watch(testSuiteListProvider);
    final testCases = ref.watch(testCaseListProvider);

    return ScaffoldPage(
      header: PageHeader(
        title: const Text('Test Suites'),
        commandBar: CommandBar(
          primaryItems: [
            CommandBarButton(
              icon: const Icon(Icons.add_outlined),
              label: const Text('New Suite'),
              onPressed: project == null
                  ? null
                  : () => _showSuiteEditor(context, null),
            ),
            CommandBarButton(
              icon: const Icon(Icons.create_new_folder_outlined),
              label: const Text('New Folder'),
              onPressed: project == null ? null : () => _createFolder(context),
            ),
            CommandBarButton(
              icon: const Icon(Icons.refresh_outlined),
              label: const Text('Refresh'),
              onPressed: project == null ? null : _load,
            ),
          ],
        ),
      ),
      content: project == null
          ? const Center(child: Text('Open a project to manage test suites'))
          : suites.isEmpty
              ? const Center(child: Text('No test suites yet'))
              : ListView.builder(
                  padding: const EdgeInsets.all(12),
                  itemCount: suites.length,
                  itemBuilder: (context, index) {
                    final suite = suites[index];
                    return _buildSuiteCard(suite, testCases);
                  },
                ),
    );
  }

  Widget _buildSuiteCard(TestSuite suite, List<TestCase> allTestCases) {
    final selectedCases = allTestCases
        .where((tc) => suite.testCaseIds.contains(tc.id))
        .toList();

    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Icon(Icons.layers_outlined, size: 20),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    suite.name,
                    style: FluentTheme.of(context).typography.bodyStrong!,
                  ),
                ),
                IconButton(
                  icon: const Icon(Icons.play_arrow_outlined, size: 18),
                  onPressed: () => _runSuite(context, suite, allTestCases),
                ),
                IconButton(
                  icon: const Icon(Icons.edit_outlined, size: 16),
                  onPressed: () => _showSuiteEditor(context, suite),
                ),
                IconButton(
                  icon: const Icon(Icons.delete_outline, size: 16),
                  onPressed: () => _confirmDelete(context, suite),
                ),
              ],
            ),
            if (suite.description?.isNotEmpty == true) ...[
              const SizedBox(height: 6),
              Text(
                suite.description!,
                style: FluentTheme.of(context).typography.caption!,
              ),
            ],
            const SizedBox(height: 10),
            Text(
              '${selectedCases.length} test case(s)',
              style: FluentTheme.of(context).typography.body!,
            ),
            if (selectedCases.isNotEmpty)
              Padding(
                padding: const EdgeInsets.only(top: 6),
                child: Wrap(
                  spacing: 6,
                  children: selectedCases.map<Widget>((tc) {
                    return Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                      decoration: BoxDecoration(
                        color: FluentTheme.of(context).accentColor.withOpacity(0.1),
                        borderRadius: BorderRadius.circular(4),
                      ),
                      child: Text(tc.name),
                    );
                  }).toList(),
                ),
              ),
          ],
        ),
      ),
    );
  }

  Future<void> _showSuiteEditor(BuildContext context, TestSuite? suite) async {
    final result = await showDialog<TestSuite>(
      context: context,
      builder: (context) => _SuiteEditorDialog(suite: suite),
    );
    if (result != null) {
      await ref.read(testSuiteListProvider.notifier).saveSuite(result);
    }
  }

  Future<void> _confirmDelete(BuildContext context, TestSuite suite) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => ContentDialog(
        title: const Text('Delete Test Suite'),
        content: Text('Delete "${suite.name}"?'),
        actions: [
          Button(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (confirmed == true) {
      await ref.read(testSuiteListProvider.notifier).deleteSuite(suite.id);
    }
  }

  Future<void> _runSuite(
    BuildContext context,
    TestSuite suite,
    List<TestCase> allTestCases,
  ) async {
    await ref.read(executionProfileListProvider.notifier).loadProfiles();
    final profiles = ref.read(executionProfileListProvider);

    if (!context.mounted) return;
    final selectedProfile = await showDialog<ExecutionProfile?>(
      context: context,
      builder: (context) => _ProfilePickerDialog(profiles: profiles),
    );

    if (!context.mounted) return;

    await ref.read(objectRepositoryProvider.notifier).loadObjects();
    final objects = ref.read(objectRepositoryProvider);
    final objectMap = {for (final o in objects) o.id: o};

    final platform = ref.read(selectedRunPlatformProvider) ??
        ref.read(settingsProvider).defaultPlatform;

    DeviceInfo? selectedDevice;
    if (platform.toLowerCase() == 'android' || platform.toLowerCase() == 'ios') {
      selectedDevice = await showDevicePicker(context, platform: platform);
      if (!context.mounted) return;
    }

    await ref.read(testRunHistoryProvider.notifier).runSuite(
          suite,
          allTestCases,
          profile: selectedProfile,
          objectRepository: objectMap,
          selectedDevice: selectedDevice,
        );

    if (context.mounted) {
      displayInfoBar(
        context,
        builder: (context, close) => InfoBar(
          title: const Text('Suite run finished'),
          content: Text('See Reports tab for details'),
          severity: InfoBarSeverity.success,
          onClose: close,
        ),
      );
    }
  }

  Future<void> _createFolder(BuildContext context) async {
    final name = await showDialog<String>(
      context: context,
      builder: (context) => const _NewFolderDialog(),
    );
    if (name == null || name.isEmpty) return;
    await ref.read(testSuiteListProvider.notifier).createFolder(name);
  }
}

class _NewFolderDialog extends StatefulWidget {
  const _NewFolderDialog();

  @override
  State<_NewFolderDialog> createState() => _NewFolderDialogState();
}

class _NewFolderDialogState extends State<_NewFolderDialog> {
  final _controller = TextEditingController();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ContentDialog(
      title: const Text('New Folder'),
      content: TextBox(
        controller: _controller,
        placeholder: 'Folder name',
        autofocus: true,
        maxLines: 1,
      ),
      actions: [
        Button(
          onPressed: () => Navigator.pop(context),
          child: const Text('Cancel'),
        ),
        FilledButton(
          onPressed: () => Navigator.pop(context, _controller.text.trim()),
          child: const Text('Create'),
        ),
      ],
    );
  }
}

class _ProfilePickerDialog extends StatelessWidget {
  const _ProfilePickerDialog({required this.profiles});

  final List<ExecutionProfile> profiles;

  @override
  Widget build(BuildContext context) {
    return ContentDialog(
      title: const Text('Select Execution Profile'),
      content: profiles.isEmpty
          ? const Text('No profiles configured. Run will use an empty variable set.')
          : Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: profiles.map((profile) {
                return ListTile(
                  title: Text(profile.name),
                  subtitle: profile.description?.isNotEmpty == true
                      ? Text(profile.description!)
                      : null,
                  onPressed: () => Navigator.pop(context, profile),
                );
              }).toList(),
            ),
      actions: [
        Button(
          onPressed: () => Navigator.pop(context, null),
          child: const Text('Run without profile'),
        ),
      ],
    );
  }
}

class _SuiteEditorDialog extends ConsumerStatefulWidget {
  const _SuiteEditorDialog({this.suite});

  final TestSuite? suite;

  @override
  ConsumerState<_SuiteEditorDialog> createState() => _SuiteEditorDialogState();
}

class _SuiteEditorDialogState extends ConsumerState<_SuiteEditorDialog> {
  late final TextEditingController _nameController;
  late final TextEditingController _descController;
  final List<String> _selectedIds = [];

  @override
  void initState() {
    super.initState();
    final suite = widget.suite;
    _nameController = TextEditingController(text: suite?.name ?? '');
    _descController = TextEditingController(text: suite?.description ?? '');
    _selectedIds.addAll(suite?.testCaseIds ?? []);
  }

  @override
  void dispose() {
    _nameController.dispose();
    _descController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final testCases = ref.watch(testCaseListProvider);

    return ContentDialog(
      title: Text(widget.suite == null ? 'New Test Suite' : 'Edit Test Suite'),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            InfoLabel(
              label: 'Name',
              child: TextBox(controller: _nameController, placeholder: 'Suite name'),
            ),
            const SizedBox(height: 12),
            InfoLabel(
              label: 'Description',
              child: TextBox(controller: _descController, placeholder: 'Optional description'),
            ),
            const SizedBox(height: 16),
            Text('Test Cases', style: FluentTheme.of(context).typography.bodyStrong!),
            const SizedBox(height: 8),
            if (testCases.isEmpty)
              const Text('No test cases available in this project.')
            else
              Column(
                children: testCases.map((tc) {
                  final selected = _selectedIds.contains(tc.id);
                  return Checkbox(
                    checked: selected,
                    onChanged: (_) => _toggle(tc.id),
                    content: Text(tc.name),
                  );
                }).toList(),
              ),
          ],
        ),
      ),
      actions: [
        Button(
          onPressed: () => Navigator.pop(context),
          child: const Text('Cancel'),
        ),
        FilledButton(
          onPressed: _submit,
          child: const Text('Save'),
        ),
      ],
    );
  }

  void _toggle(String id) {
    setState(() {
      if (_selectedIds.contains(id)) {
        _selectedIds.remove(id);
      } else {
        _selectedIds.add(id);
      }
    });
  }

  void _submit() {
    final name = _nameController.text.trim();
    if (name.isEmpty) return;

    final suite = widget.suite == null
        ? TestSuite.create(
            name: name,
            description: _descController.text.trim(),
            testCaseIds: _selectedIds.toList(),
          )
        : widget.suite!.copyWith(
            name: name,
            description: _descController.text.trim(),
            testCaseIds: _selectedIds.toList(),
          );
    Navigator.pop(context, suite);
  }
}
