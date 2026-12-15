import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:fluent_ui/fluent_ui.dart';
import 'package:flutter/material.dart'
    show Icons, Material, ReorderableDragStartListener, ReorderableListView;
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:multi_split_view/multi_split_view.dart';
import 'package:path/path.dart' as p;
import 'package:re_editor/re_editor.dart';

import '../../../core/events/event_bus.dart';
import '../../../core/interfaces/test_case.dart';
import '../../../core/interfaces/keyword.dart';
import '../../../features/api_client/providers/api_client_provider.dart';
import '../../../features/object_repository/models/test_object.dart';
import '../../../features/object_repository/providers/object_repository_provider.dart';
import '../../../features/object_repository/widgets/object_selector_dialog.dart';
import '../../../features/profiles/models/execution_profile.dart';
import '../../../features/project_manager/providers/project_provider.dart';
import '../../../features/devices/utils/run_with_device.dart';
import '../../../features/reports/providers/test_run_provider.dart';
import '../../../features/settings/providers/settings_provider.dart';
import '../../../runtime/generators/groovy_code_generator.dart';
import '../../../runtime/keywords/keyword_registry.dart';
import '../providers/run_log_provider.dart';
import '../providers/test_case_provider.dart';
import '../widgets/groovy_autocomplete.dart';

/// Test case designer with manual drag-drop and script modes.
///
/// [filePath] is the absolute path to the test case JSON file. The editor
/// maintains its own state per file path so multiple test cases can be opened
/// in different workspace tabs without sharing a global singleton.
class TestCaseDesignerScreen extends ConsumerWidget {
  const TestCaseDesignerScreen({super.key, required this.filePath});

  final String filePath;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final editorAsync = ref.watch(testCaseEditorProvider(filePath));

    return ScaffoldPage(
      header: PageHeader(
        title: Text(
          editorAsync.valueOrNull?.testCase?.name ?? 'Test Cases',
        ),
      ),
      content: editorAsync.when(
        loading: () => const Center(child: ProgressRing()),
        error: (err, stack) => Center(child: Text('Error: $err')),
        data: (state) {
          if (state.error != null) {
            return Center(child: Text('Error: ${state.error}'));
          }
          final testCase = state.testCase;
          if (testCase == null) {
            return const Center(child: Text('Select or create a test case'));
          }
          return _TestCaseEditor(filePath: filePath);
        },
      ),
    );
  }
}

class _TestCaseEditor extends ConsumerStatefulWidget {
  const _TestCaseEditor({required this.filePath});

  final String filePath;

  @override
  ConsumerState<_TestCaseEditor> createState() => _TestCaseEditorState();
}

class _TestCaseEditorState extends ConsumerState<_TestCaseEditor> {
  bool _scriptMode = false;
  bool _showRunLog = true;
  StreamSubscription<Object>? _eventSubscription;

  late final MultiSplitViewController _editorLogController;

  @override
  void initState() {
    super.initState();
    KeywordRegistry.initialize();
    _subscribeToEvents();
    _editorLogController = MultiSplitViewController(
      areas: [
        Area(flex: 3, min: 100),
        Area(flex: 1, min: 80),
      ],
    );
    Future.microtask(() {
      ref.read(apiRequestCollectionProvider.notifier).load();
    });
  }

  void _subscribeToEvents() {
    final eventBus = ref.read(eventBusProvider);
    _eventSubscription = eventBus.on<AppEvent>().listen((event) {
      final log = ref.read(currentRunLogProvider.notifier);
      if (event is TestRunStartedEvent) {
        log.clear();
        log.info('Test run started');
        if (mounted && !_showRunLog) {
          setState(() => _showRunLog = true);
        }
      } else if (event is TestRunLogEvent) {
        log.add(event.level, event.message);
      } else if (event is StepRunStartedEvent) {
        // Detailed logging is handled by TestRunLogEvent.
      } else if (event is StepRunFinishedEvent) {
        // Detailed logging is handled by TestRunLogEvent.
      } else if (event is TestRunFinishedEvent) {
        // Summary logging is handled by TestRunLogEvent.
      }
    });
  }

  @override
  void dispose() {
    _eventSubscription?.cancel();
    _editorLogController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final editorAsync = ref.watch(testCaseEditorProvider(widget.filePath));
    final state = editorAsync.valueOrNull;
    final testCase = state?.testCase;

    if (testCase == null) {
      return const Center(child: Text('Loading test case...'));
    }

    return Padding(
      padding: const EdgeInsets.all(12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildToolbar(testCase),
          const SizedBox(height: 8),
          Expanded(
            child: _showRunLog
                ? MultiSplitView(
                    axis: Axis.vertical,
                    controller: _editorLogController,
                    builder: (context, area) {
                      if (area.index == 0) {
                        return _scriptMode
                            ? _ScriptEditor(filePath: widget.filePath)
                            : _ManualEditor(filePath: widget.filePath);
                      }
                      return _RunLogPanel(
                        onClose: () => setState(() => _showRunLog = false),
                      );
                    },
                  )
                : _scriptMode
                    ? _ScriptEditor(filePath: widget.filePath)
                    : _ManualEditor(filePath: widget.filePath),
          ),
        ],
      ),
    );
  }

  Widget _buildToolbar(TestCase testCase) {
    final isDirty = ref
            .watch(testCaseEditorProvider(widget.filePath))
            .valueOrNull
            ?.isDirty ??
        false;
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        !_scriptMode
            ? FilledButton(
                child: const Text('Thiết kế'),
                onPressed: () {},
              )
            : Button(
                child: const Text('Thiết kế'),
                onPressed: () => setState(() => _scriptMode = false),
              ),
        _scriptMode
            ? FilledButton(
                child: const Text('Mã nguồn'),
                onPressed: () {},
              )
            : Button(
                child: const Text('Mã nguồn'),
                onPressed: () => setState(() => _scriptMode = true),
              ),
        const SizedBox(width: 8),
        FilledButton(
          onPressed: () => _runCurrentTestCase(testCase),
          child: const Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.play_arrow, size: 16),
              SizedBox(width: 6),
              Text('Chạy'),
            ],
          ),
        ),
        Button(
          onPressed: isDirty ? () => _saveCurrentTestCase() : null,
          child: const Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.save, size: 16),
              SizedBox(width: 6),
              Text('Lưu'),
            ],
          ),
        ),
      ],
    );
  }

  Future<void> _saveCurrentTestCase() async {
    await ref.read(testCaseEditorProvider(widget.filePath).notifier).save();
    if (!mounted) return;
    displayInfoBar(
      context,
      builder: (context, close) => const InfoBar(
        title: Text('Đã lưu'),
        content: Text('Test case đã được lưu.'),
        severity: InfoBarSeverity.success,
        onClose: null,
      ),
    );
  }

  Future<void> _runCurrentTestCase(TestCase testCase) async {
    try {
      await _saveCurrentTestCase();
      final project = ref.read(currentProjectProvider);
      if (project == null) return;

      await ref.read(objectRepositoryProvider.notifier).loadObjects();
      final objects = ref.read(objectRepositoryProvider);
      final objectMap = {for (final o in objects) o.id: o};

      ExecutionProfile? profile;
      final profileFile =
          File(p.join(project.path, 'Profiles', 'default.json'));
      if (await profileFile.exists()) {
        profile = ExecutionProfile.fromJson(
          jsonDecode(await profileFile.readAsString()) as Map<String, dynamic>,
        );
      }

      final selectedPlatform = ref.read(selectedRunPlatformProvider) ??
          ref.read(settingsProvider).defaultPlatform;

      final result = await runTestCaseWithDevicePicker(
        context,
        ref,
        testCase: testCase,
        profile: profile?.name,
        platform: selectedPlatform,
        variables: profile?.variables.cast<String, Object?>(),
        objectRepository: objectMap,
      );

      if (!mounted || result == null) return;
      displayInfoBar(
        context,
        builder: (context, close) => InfoBar(
          title: Text(result.success ? 'Chạy thành công' : 'Chạy thất bại'),
          content: Text(result.error?.toString() ?? 'Hoàn thành'),
          severity:
              result.success ? InfoBarSeverity.success : InfoBarSeverity.error,
          onClose: close,
        ),
      );
    } on Exception catch (e) {
      if (!mounted) return;
      displayInfoBar(
        context,
        builder: (context, close) => InfoBar(
          title: const Text('Lỗi khi chạy test case'),
          content: Text(e.toString()),
          severity: InfoBarSeverity.error,
          onClose: close,
        ),
      );
    }
  }
}

class _RunLogPanel extends ConsumerStatefulWidget {
  const _RunLogPanel({required this.onClose});

  final VoidCallback onClose;

  @override
  ConsumerState<_RunLogPanel> createState() => _RunLogPanelState();
}

class _RunLogPanelState extends ConsumerState<_RunLogPanel> {
  final _scrollController = ScrollController();

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  void _scrollToBottom() {
    if (!_scrollController.hasClients) return;
    _scrollController.animateTo(
      _scrollController.position.maxScrollExtent,
      duration: const Duration(milliseconds: 150),
      curve: Curves.easeOut,
    );
  }

  Future<void> _copyAllLogs(List<RunLogEntry> logs) async {
    final buffer = StringBuffer();
    for (final entry in logs) {
      final ts = entry.timestamp;
      final time =
          '${ts.hour.toString().padLeft(2, '0')}:${ts.minute.toString().padLeft(2, '0')}:${ts.second.toString().padLeft(2, '0')}.${ts.millisecond.toString().padLeft(3, '0')}';
      buffer.writeln(
          '[$time] ${entry.level.name.toUpperCase()}: ${entry.message}');
    }
    await Clipboard.setData(ClipboardData(text: buffer.toString()));
    if (mounted) {
      await displayInfoBar(
        context,
        builder: (context, close) => const InfoBar(
          title: Text('Đã sao chép'),
          content: Text('Toàn bộ nhật ký đã được sao chép'),
          severity: InfoBarSeverity.success,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    ref.listen(currentRunLogProvider, (previous, next) {
      if ((previous?.length ?? 0) < next.length) {
        WidgetsBinding.instance.addPostFrameCallback((_) => _scrollToBottom());
      }
    });

    final logs = ref.watch(currentRunLogProvider);

    return Card(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.all(12),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      'Nhật ký chạy',
                      style: FluentTheme.of(context).typography.bodyStrong!,
                    ),
                    if (logs.isNotEmpty) ...[
                      const SizedBox(width: 8),
                      Tooltip(
                        message: 'Sao chép toàn bộ',
                        child: IconButton(
                          icon: const Icon(Icons.copy_all, size: 18),
                          onPressed: () async => _copyAllLogs(logs),
                        ),
                      ),
                      Tooltip(
                        message: 'Xóa nhật ký',
                        child: IconButton(
                          icon: const Icon(Icons.clear_all, size: 18),
                          onPressed: () =>
                              ref.read(currentRunLogProvider.notifier).clear(),
                        ),
                      ),
                    ],
                  ],
                ),
                IconButton(
                  icon: const Icon(Icons.close, size: 16),
                  onPressed: widget.onClose,
                ),
              ],
            ),
          ),
          const Divider(),
          Expanded(
            child: logs.isEmpty
                ? const Center(
                    child: Text('Chạy test case để xem nhật ký tại đây'))
                : ListView.builder(
                    controller: _scrollController,
                    itemCount: logs.length,
                    itemBuilder: (context, index) {
                      final entry = logs[index];
                      return _LogEntryTile(entry: entry);
                    },
                  ),
          ),
        ],
      ),
    );
  }
}

class _LogEntryTile extends StatelessWidget {
  const _LogEntryTile({required this.entry});

  final RunLogEntry entry;

  @override
  Widget build(BuildContext context) {
    final color = _colorForLevel(context, entry.level);
    final ts = entry.timestamp;
    final time =
        '${ts.hour.toString().padLeft(2, '0')}:${ts.minute.toString().padLeft(2, '0')}:${ts.second.toString().padLeft(2, '0')}.${ts.millisecond.toString().padLeft(3, '0')}';

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
      decoration: BoxDecoration(
        border: Border(
          left: BorderSide(color: color, width: 3),
        ),
      ),
      child: Wrap(
        spacing: 8,
        runSpacing: 4,
        crossAxisAlignment: WrapCrossAlignment.start,
        children: [
          SizedBox(
            width: 80,
            child: Text(
              time,
              style: FluentTheme.of(context).typography.caption!.copyWith(
                    color: FluentTheme.of(context).inactiveColor,
                  ),
            ),
          ),
          SelectableText(
            entry.message,
            style: FluentTheme.of(context).typography.body!.copyWith(
                  color: color,
                ),
          ),
          IconButton(
            icon: const Icon(Icons.copy, size: 14),
            onPressed: () async {
              await _copySingleLog(entry);
            },
          ),
        ],
      ),
    );
  }

  Future<void> _copySingleLog(RunLogEntry entry) async {
    await Clipboard.setData(ClipboardData(text: entry.message));
  }

  Color _colorForLevel(BuildContext context, RunLogLevel level) {
    final theme = FluentTheme.of(context);
    switch (level) {
      case RunLogLevel.success:
        return Colors.green;
      case RunLogLevel.warning:
        return Colors.orange;
      case RunLogLevel.error:
        return Colors.red;
      case RunLogLevel.info:
        return theme.accentColor;
    }
  }
}

class _ManualEditor extends ConsumerStatefulWidget {
  const _ManualEditor({required this.filePath});

  final String filePath;

  @override
  ConsumerState<_ManualEditor> createState() => _ManualEditorState();
}

class _ManualEditorState extends ConsumerState<_ManualEditor> {
  String? _hoveredKeywordId;
  String? _selectedStepId;
  String _searchQuery = '';
  bool _showKeywords = false;
  bool _detailPanelOpen = false;

  late final TextEditingController _keywordSearchController;

  @override
  void initState() {
    super.initState();
    _keywordSearchController = TextEditingController();
  }

  @override
  void dispose() {
    _keywordSearchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final editorAsync = ref.watch(testCaseEditorProvider(widget.filePath));
    final testCase = editorAsync.valueOrNull?.testCase;
    if (testCase == null) {
      return const Center(child: ProgressRing());
    }

    return DragTarget<String>(
      onAcceptWithDetails: (details) => _addStep(ref, testCase, details.data),
      builder: (context, candidateData, rejectedData) {
        return Container(
          color: candidateData.isNotEmpty
              ? FluentTheme.of(context).accentColor.withValues(alpha: 0.05)
              : null,
          child: Row(
            children: [
              AnimatedContainer(
                duration: const Duration(milliseconds: 220),
                curve: Curves.easeOut,
                width: _showKeywords ? 260 : 0,
                child: _showKeywords
                    ? ClipRect(child: _buildKeywordsPanel())
                    : const SizedBox.shrink(),
              ),
              Expanded(
                child: _buildCenterPanel(testCase),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildKeywordsPanel() {
    final keywords = KeywordRegistry.all;
    final categories = KeywordRegistry.categories;
    final query = _keywordSearchController.text.toLowerCase();

    return Card(
      margin: const EdgeInsets.only(right: 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.all(12),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    'Thư viện keyword',
                    style: FluentTheme.of(context).typography.bodyStrong!,
                  ),
                ),
                IconButton(
                  icon: const Icon(Icons.close, size: 14),
                  onPressed: () => setState(() => _showKeywords = false),
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 0, 12, 8),
            child: TextBox(
              controller: _keywordSearchController,
              placeholder: 'Tìm keyword...',
              prefix: const Icon(Icons.search, size: 14),
              onChanged: (_) => setState(() {}),
            ),
          ),
          const Divider(),
          Expanded(
            child: ListView.builder(
              itemCount: categories.length,
              itemBuilder: (context, catIndex) {
                final category = categories[catIndex];
                final categoryKeywords = keywords
                    .where((k) =>
                        k.category == category &&
                        (query.isEmpty ||
                            k.displayName.toLowerCase().contains(query) ||
                            k.description.toLowerCase().contains(query)))
                    .toList();
                if (categoryKeywords.isEmpty) {
                  return const SizedBox.shrink();
                }
                return Expander(
                  header: Row(
                    children: [
                      Icon(
                        _keywordCategoryIcon(category),
                        size: 14,
                        color: _keywordCategoryColor(context, category),
                      ),
                      const SizedBox(width: 8),
                      Text(category),
                    ],
                  ),
                  initiallyExpanded: query.isNotEmpty ||
                      category.toLowerCase().contains('web'),
                  content: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: categoryKeywords.map((keyword) {
                      return _KeywordDraggable(
                        keyword: keyword,
                        onHover: (id) => setState(() => _hoveredKeywordId = id),
                        onHoverEnd: () =>
                            setState(() => _hoveredKeywordId = null),
                        isHovered: _hoveredKeywordId == keyword.id,
                      );
                    }).toList(),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCenterPanel(TestCase testCase) {
    return Row(
      children: [
        Expanded(
          child: Card(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _buildToolbar(),
                const Divider(),
                Expanded(
                  child: _buildStepList(),
                ),
              ],
            ),
          ),
        ),
        AnimatedContainer(
          duration: const Duration(milliseconds: 220),
          curve: Curves.easeOut,
          width: _detailPanelOpen && _selectedStepId != null ? 380 : 0,
          child: _selectedStepId != null
              ? ClipRect(
                  child: Card(
                    margin: const EdgeInsets.only(left: 8),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _buildDetailHeader(testCase),
                        const Divider(),
                        Expanded(
                          child: _StepDetailEditor(
                            filePath: widget.filePath,
                            stepId: _selectedStepId!,
                            onChanged: _syncScript,
                          ),
                        ),
                      ],
                    ),
                  ),
                )
              : const SizedBox.shrink(),
        ),
      ],
    );
  }

  Widget _buildDetailHeader(TestCase testCase) {
    final theme = FluentTheme.of(context);
    final step = testCase.steps.cast<TestStep?>().firstWhere(
          (s) => s?.id == _selectedStepId,
          orElse: () => null,
        );
    final keyword = step != null ? KeywordRegistry.get(step.keywordId) : null;
    final categoryColor = _keywordCategoryColor(context, keyword?.category);

    return Padding(
      padding: const EdgeInsets.all(12),
      child: Row(
        children: [
          Icon(
            _keywordCategoryIcon(keyword?.category),
            size: 16,
            color: categoryColor,
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              keyword?.displayName ?? 'Chi tiết bước',
              style: theme.typography.bodyStrong,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ),
          IconButton(
            icon: const Icon(Icons.close, size: 14),
            onPressed: _closeDetailPanel,
          ),
        ],
      ),
    );
  }

  void _closeDetailPanel() {
    setState(() {
      _detailPanelOpen = false;
      _selectedStepId = null;
    });
  }

  Widget _buildStepList() {
    return _StepListView(
      filePath: widget.filePath,
      searchQuery: _searchQuery,
      selectedStepId: _selectedStepId,
      onEdit: _selectStep,
      onSelect: _selectStep,
      onSelectedChanged: () => setState(() {}),
      onStepsChanged: _syncScript,
    );
  }

  void _selectStep(String? id) {
    setState(() {
      _selectedStepId = id;
      _detailPanelOpen = id != null;
    });
  }

  Widget _buildToolbar() {
    return Padding(
      padding: const EdgeInsets.all(8),
      child: Wrap(
        spacing: 8,
        runSpacing: 8,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          Button(
            onPressed: () => setState(() => _showKeywords = !_showKeywords),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  _showKeywords ? Icons.chevron_left : Icons.chevron_right,
                  size: 14,
                ),
                const SizedBox(width: 4),
                Text(_showKeywords ? 'Ẩn thư viện' : 'Thư viện'),
              ],
            ),
          ),
          FilledButton(
            onPressed: () => _showKeywordPicker(),
            child: const Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(Icons.add, size: 14),
                SizedBox(width: 6),
                Text('Thêm bước'),
              ],
            ),
          ),
          ConstrainedBox(
            constraints: const BoxConstraints(minWidth: 120, maxWidth: 240),
            child: TextBox(
              placeholder: 'Tìm bước...',
              prefix: const Icon(Icons.search, size: 14),
              onChanged: (value) => setState(() => _searchQuery = value),
            ),
          ),
          Button(
            onPressed: _editTags,
            child: const Text('Nhãn'),
          ),
        ],
      ),
    );
  }

  Future<void> _showKeywordPicker() async {
    final keywordId = await showDialog<String?>(
      context: context,
      builder: (context) => const _KeywordPickerDialog(),
    );
    if (keywordId == null || keywordId.isEmpty) return;
    _addStep(
        ref,
        ref.read(testCaseEditorProvider(widget.filePath)).valueOrNull?.testCase,
        keywordId);
  }

  void _showStepDetail(String? stepId) {
    if (stepId == null) return;
    _selectStep(stepId);
  }

  void _moveSelectedUp() {
    _moveSelected(-1);
  }

  void _moveSelectedDown() {
    _moveSelected(1);
  }

  void _moveSelected(int delta) {
    final stepId = _selectedStepId;
    if (stepId == null) return;
    final testCase =
        ref.read(testCaseEditorProvider(widget.filePath)).valueOrNull?.testCase;
    if (testCase == null) return;
    final steps = testCase.steps;
    final index = steps.indexWhere((s) => s.id == stepId);
    if (index == -1) return;
    final newIndex = index + delta;
    if (newIndex < 0 || newIndex >= steps.length) return;
    ref.read(testCaseEditorProvider(widget.filePath).notifier).moveStep(
          index,
          newIndex + (delta > 0 ? 1 : 0),
        );
  }

  Future<void> _editTags() async {
    final testCase =
        ref.read(testCaseEditorProvider(widget.filePath)).valueOrNull?.testCase;
    if (testCase == null) return;
    final tagsController =
        TextEditingController(text: testCase.tags.join(', '));
    final result = await showDialog<String?>(
      context: context,
      builder: (context) => ContentDialog(
        title: const Text('Edit Tags'),
        content: TextBox(
          controller: tagsController,
          placeholder: 'tag1, tag2, tag3',
        ),
        actions: [
          Button(
            onPressed: () => Navigator.pop(context, null),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, tagsController.text),
            child: const Text('Save'),
          ),
        ],
      ),
    );
    tagsController.dispose();
    if (result == null) return;
    if (!mounted) return;
    final tags = result
        .split(',')
        .map((t) => t.trim())
        .where((t) => t.isNotEmpty)
        .toList();
    ref.read(testCaseEditorProvider(widget.filePath).notifier).updateTestCase(
          testCase.copyWith(tags: tags),
        );
  }

  void _viewRunHistory() {
    // TODO: navigate to reports or open reports side panel.
  }

  void _syncScript() {
    final objects = ref.read(objectRepositoryProvider);
    final objectMap = <String, TestObject>{
      for (final object in objects) object.id: object,
    };
    ref
        .read(testCaseEditorProvider(widget.filePath).notifier)
        .syncScriptFromSteps(objectMap);
  }

  void _addStep(WidgetRef ref, TestCase? testCase, String keywordId) {
    if (testCase == null) return;
    final notifier = ref.read(testCaseEditorProvider(widget.filePath).notifier);
    notifier.addStep(keywordId);
    final updated =
        ref.read(testCaseEditorProvider(widget.filePath)).valueOrNull?.testCase;
    if (updated != null) {
      final steps = updated.steps;
      if (steps.isNotEmpty) {
        _selectStep(steps.last.id);
      }
    }
    _syncScript();
  }
}

class _KeywordPickerDialog extends StatefulWidget {
  const _KeywordPickerDialog();

  @override
  State<_KeywordPickerDialog> createState() => _KeywordPickerDialogState();
}

class _KeywordPickerDialogState extends State<_KeywordPickerDialog> {
  final _searchController = TextEditingController();
  String? _selectedCategory;

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = FluentTheme.of(context);
    final keywords = KeywordRegistry.all;
    final categories = KeywordRegistry.categories;
    final query = _searchController.text.toLowerCase();

    final filtered = keywords.where((k) {
      final matchesSearch = query.isEmpty ||
          k.displayName.toLowerCase().contains(query) ||
          k.description.toLowerCase().contains(query) ||
          k.category.toLowerCase().contains(query);
      final matchesCategory =
          _selectedCategory == null || k.category == _selectedCategory;
      return matchesSearch && matchesCategory;
    }).toList();

    return ContentDialog(
      title: const Text('Chọn keyword'),
      content: SizedBox(
        width: 500,
        height: 520,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            TextBox(
              controller: _searchController,
              placeholder: 'Tìm keyword...',
              prefix: const Icon(Icons.search, size: 14),
              onChanged: (_) => setState(() {}),
            ),
            const SizedBox(height: 12),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                _CategoryChip(
                  label: 'Tất cả',
                  selected: _selectedCategory == null,
                  onSelected: () => setState(() => _selectedCategory = null),
                ),
                ...categories.map((c) => _CategoryChip(
                      label: c,
                      selected: _selectedCategory == c,
                      onSelected: () => setState(() => _selectedCategory = c),
                    )),
              ],
            ),
            const SizedBox(height: 12),
            Text(
              '${filtered.length} keyword',
              style: theme.typography.caption,
            ),
            const SizedBox(height: 8),
            Expanded(
              child: filtered.isEmpty
                  ? Center(
                      child: Text(
                        'Không tìm thấy keyword',
                        style: theme.typography.body!.copyWith(
                          color: theme.inactiveColor,
                        ),
                      ),
                    )
                  : ListView.builder(
                      itemCount: filtered.length,
                      itemBuilder: (context, index) {
                        final keyword = filtered[index];
                        return _KeywordPickerTile(
                          keyword: keyword,
                          onTap: () => Navigator.pop(context, keyword.id),
                        );
                      },
                    ),
            ),
          ],
        ),
      ),
      actions: [
        Button(
          onPressed: () => Navigator.pop(context),
          child: const Text('Hủy'),
        ),
      ],
    );
  }
}

class _CategoryChip extends StatelessWidget {
  const _CategoryChip({
    required this.label,
    required this.selected,
    required this.onSelected,
  });

  final String label;
  final bool selected;
  final VoidCallback onSelected;

  @override
  Widget build(BuildContext context) {
    final theme = FluentTheme.of(context);
    return Button(
      style: ButtonStyle(
        backgroundColor: WidgetStateProperty.all(
          selected ? theme.accentColor.withValues(alpha: 0.2) : null,
        ),
      ),
      onPressed: onSelected,
      child: Text(
        label,
        style: theme.typography.body!.copyWith(
          color: selected ? theme.accentColor : null,
          fontWeight: selected ? FontWeight.w600 : null,
        ),
      ),
    );
  }
}

class _KeywordPickerTile extends StatelessWidget {
  const _KeywordPickerTile({
    required this.keyword,
    required this.onTap,
  });

  final Keyword keyword;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = FluentTheme.of(context);
    return Padding(
      padding: const EdgeInsets.only(bottom: 4),
      child: Button(
        onPressed: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 6),
          alignment: Alignment.centerLeft,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                '${keyword.category} › ${keyword.displayName}',
                style: theme.typography.bodyStrong,
              ),
              if (keyword.description.isNotEmpty)
                Text(
                  keyword.description,
                  style: theme.typography.caption,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _StepListView extends ConsumerStatefulWidget {
  const _StepListView({
    required this.filePath,
    required this.searchQuery,
    required this.selectedStepId,
    required this.onSelect,
    required this.onEdit,
    required this.onSelectedChanged,
    this.onStepsChanged,
  });

  final String filePath;
  final String searchQuery;
  final String? selectedStepId;
  final ValueChanged<String?> onSelect;
  final ValueChanged<String?> onEdit;
  final VoidCallback onSelectedChanged;
  final VoidCallback? onStepsChanged;

  @override
  ConsumerState<_StepListView> createState() => _StepListViewState();
}

class _StepListViewState extends ConsumerState<_StepListView> {
  @override
  Widget build(BuildContext context) {
    final editorAsync = ref.watch(testCaseEditorProvider(widget.filePath));
    final testCase = editorAsync.valueOrNull?.testCase;
    if (testCase == null) {
      return const Center(child: ProgressRing());
    }

    final allSteps = testCase.steps;
    final steps = widget.searchQuery.isEmpty
        ? allSteps
        : allSteps.where((s) => _matchesSearch(s)).toList();

    if (steps.isEmpty) {
      return const Center(child: Text('No steps yet'));
    }

    return ReorderableListView.builder(
      buildDefaultDragHandles: false,
      itemCount: steps.length,
      onReorder: (oldIndex, newIndex) {
        // Filtered indices map back to actual indices.
        final actualOldIndex =
            allSteps.indexWhere((s) => s.id == steps[oldIndex].id);
        final actualNewIndex =
            allSteps.indexWhere((s) => s.id == steps[newIndex].id);
        ref
            .read(testCaseEditorProvider(widget.filePath).notifier)
            .moveStep(actualOldIndex, actualNewIndex);
      },
      itemBuilder: (context, index) {
        final step = steps[index];
        return _StepTile(
          key: ValueKey(step.id),
          filePath: widget.filePath,
          step: step,
          index: allSteps.indexWhere((s) => s.id == step.id),
          isSelected: widget.selectedStepId == step.id,
          isFirst: index == 0,
          isLast: index == steps.length - 1,
          onSelect: () => widget.onSelect(step.id),
          onEdit: () => widget.onEdit(step.id),
          onDuplicate: () => ref
              .read(testCaseEditorProvider(widget.filePath).notifier)
              .duplicateStep(step.id),
          onDelete: () {
            ref
                .read(testCaseEditorProvider(widget.filePath).notifier)
                .removeStep(step.id);
            if (widget.selectedStepId == step.id) {
              widget.onSelect(null);
            }
          },
          onMoveUp: index > 0 ? () => _moveStep(index, index - 1) : null,
          onMoveDown: index < steps.length - 1
              ? () => _moveStep(index, index + 2)
              : null,
        );
      },
    );
  }

  bool _matchesSearch(TestStep step) {
    final query = widget.searchQuery.toLowerCase();
    final keyword = KeywordRegistry.get(step.keywordId);
    final keywordText = (keyword?.displayName ?? step.keywordId).toLowerCase();
    String? objectName;
    try {
      objectName = ref
          .read(objectRepositoryProvider)
          .firstWhere((o) => o.id == step.objectId)
          .name
          .toLowerCase();
    } on StateError {
      objectName = null;
    }
    final params = step.parameters.toString().toLowerCase();
    final comment = (step.comment ?? '').toLowerCase();
    return keywordText.contains(query) ||
        (objectName?.contains(query) ?? false) ||
        params.contains(query) ||
        comment.contains(query);
  }

  void _moveStep(int fromIndex, int toIndex) {
    final editorAsync = ref.read(testCaseEditorProvider(widget.filePath));
    final testCase = editorAsync.valueOrNull?.testCase;
    if (testCase == null) return;
    final allSteps = testCase.steps;
    final steps = widget.searchQuery.isEmpty
        ? allSteps
        : allSteps.where((s) => _matchesSearch(s)).toList();
    final actualOldIndex =
        allSteps.indexWhere((s) => s.id == steps[fromIndex].id);
    final actualNewIndex =
        allSteps.indexWhere((s) => s.id == steps[toIndex].id);
    ref
        .read(testCaseEditorProvider(widget.filePath).notifier)
        .moveStep(actualOldIndex, actualNewIndex);
    widget.onStepsChanged?.call();
  }
}

class _KeywordDraggable extends StatelessWidget {
  const _KeywordDraggable({
    required this.keyword,
    required this.onHover,
    required this.onHoverEnd,
    required this.isHovered,
  });

  final Keyword keyword;
  final ValueChanged<String> onHover;
  final VoidCallback onHoverEnd;
  final bool isHovered;

  @override
  Widget build(BuildContext context) {
    return MouseRegion(
      onEnter: (_) => onHover(keyword.id),
      onExit: (_) => onHoverEnd(),
      child: Draggable<String>(
        data: keyword.id,
        feedback: Material(
          color: Colors.transparent,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            decoration: BoxDecoration(
              color: FluentTheme.of(context).accentColor,
              borderRadius: BorderRadius.circular(4),
            ),
            child: Text(
              keyword.displayName,
              style: const TextStyle(color: Colors.white),
            ),
          ),
        ),
        childWhenDragging: Opacity(
          opacity: 0.4,
          child: _buildContent(context),
        ),
        child: _buildContent(context),
      ),
    );
  }

  Widget _buildContent(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      color: isHovered
          ? FluentTheme.of(context).accentColor.withOpacity(0.1)
          : null,
      child: Row(
        children: [
          const Icon(Icons.drag_indicator, size: 14),
          const SizedBox(width: 8),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  keyword.displayName,
                  style: FluentTheme.of(context).typography.body!,
                ),
                if (keyword.description.isNotEmpty)
                  Text(
                    keyword.description,
                    style: FluentTheme.of(context).typography.caption!,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _ScriptEditor extends ConsumerStatefulWidget {
  const _ScriptEditor({required this.filePath});

  final String filePath;

  @override
  ConsumerState<_ScriptEditor> createState() => _ScriptEditorState();
}

class _ScriptEditorState extends ConsumerState<_ScriptEditor> {
  CodeLineEditingController? _controller;
  String? _lastTestCaseId;
  Timer? _debounce;
  String? _lastAppliedText;

  @override
  void dispose() {
    _debounce?.cancel();
    _controller?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final editorAsync = ref.watch(testCaseEditorProvider(widget.filePath));
    final testCase = editorAsync.valueOrNull?.testCase;

    if (testCase == null) {
      return const Center(child: ProgressRing());
    }

    if (_controller == null || _lastTestCaseId != testCase.id) {
      _controller?.dispose();
      _controller = CodeLineEditingController.fromText(
        _generateScript(testCase),
      );
      _lastTestCaseId = testCase.id;
      _lastAppliedText = _controller!.text;
      _controller!.addListener(_onScriptChanged);
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 8),
          child: Text(
            'Chỉnh sửa script Groovy — các bước sẽ tự động cập nhật',
            style: FluentTheme.of(context).typography.caption!,
          ),
        ),
        Expanded(
          child: CodeAutocomplete(
            viewBuilder: GroovyAutocomplete.viewBuilder,
            promptsBuilder: DefaultCodeAutocompletePromptsBuilder(
              directPrompts: GroovyAutocomplete.directPrompts,
              relatedPrompts: GroovyAutocomplete.relatedPrompts,
            ),
            child: CodeEditor(
              controller: _controller!,
              indicatorBuilder:
                  (context, editingController, chunkController, notifier) {
                return Row(
                  children: [
                    DefaultCodeLineNumber(
                      controller: editingController,
                      notifier: notifier,
                    ),
                    DefaultCodeChunkIndicator(
                      width: 20,
                      controller: chunkController,
                      notifier: notifier,
                    ),
                  ],
                );
              },
            ),
          ),
        ),
      ],
    );
  }

  void _onScriptChanged() {
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 600), () {
      _applyScript();
    });
  }

  void _applyScript() {
    final testCase =
        ref.read(testCaseEditorProvider(widget.filePath)).valueOrNull?.testCase;
    if (testCase == null || _controller == null) return;

    final currentText = _controller!.text;
    if (currentText == _lastAppliedText) return;
    _lastAppliedText = currentText;

    final objects = ref.read(objectRepositoryProvider);
    final objectMap = <String, TestObject>{
      for (final object in objects) object.id: object,
    };

    ref.read(testCaseEditorProvider(widget.filePath).notifier).applyScript(
          currentText,
          objectMap,
        );
  }

  String _generateScript(TestCase testCase) {
    return testCase.scriptSource ?? _generateGroovyScriptFromSteps(testCase);
  }

  String _generateGroovyScriptFromSteps(TestCase testCase) {
    final objects = ref.read(objectRepositoryProvider);
    final objectMap = <String, TestObject>{
      for (final object in objects) object.id: object,
    };
    const generator = GroovyCodeGenerator();
    return generator.generate(testCase, objectRepository: objectMap);
  }
}

class _StepTile extends ConsumerWidget {
  const _StepTile({
    super.key,
    required this.filePath,
    required this.step,
    required this.index,
    required this.isSelected,
    required this.isFirst,
    required this.isLast,
    required this.onSelect,
    required this.onEdit,
    required this.onDuplicate,
    required this.onDelete,
    required this.onMoveUp,
    required this.onMoveDown,
  });

  final String filePath;
  final TestStep step;
  final int index;
  final bool isSelected;
  final bool isFirst;
  final bool isLast;
  final VoidCallback onSelect;
  final VoidCallback onEdit;
  final VoidCallback onDuplicate;
  final VoidCallback onDelete;
  final VoidCallback? onMoveUp;
  final VoidCallback? onMoveDown;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = FluentTheme.of(context);
    final keyword = KeywordRegistry.get(step.keywordId);
    final keywordDisplay = keyword?.displayName ?? step.keywordId;
    final category = keyword?.category;
    final categoryColor = _keywordCategoryColor(context, category);

    return GestureDetector(
      onTap: onSelect,
      onDoubleTap: onEdit,
      child: Container(
        margin: const EdgeInsets.only(bottom: 4),
        decoration: isSelected
            ? BoxDecoration(
                border: Border.all(color: theme.accentColor, width: 1.5),
                borderRadius: BorderRadius.circular(4),
              )
            : null,
        child: Card(
          margin: EdgeInsets.zero,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                ReorderableDragStartListener(
                  index: index,
                  child: const Icon(Icons.drag_indicator, size: 16),
                ),
                const SizedBox(width: 6),
                SizedBox(
                  width: 24,
                  child: Text(
                    '${index + 1}',
                    style: theme.typography.body!
                        .copyWith(color: theme.inactiveColor),
                  ),
                ),
                Checkbox(
                  checked: step.enabled,
                  onChanged: (value) {
                    ref
                        .read(testCaseEditorProvider(filePath).notifier)
                        .setStepEnabled(step.id, value ?? true);
                  },
                ),
                const SizedBox(width: 8),
                Container(
                  width: 32,
                  height: 32,
                  decoration: BoxDecoration(
                    color: categoryColor.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: Icon(
                    _keywordCategoryIcon(category),
                    size: 16,
                    color: categoryColor,
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        keywordDisplay,
                        style: theme.typography.bodyStrong!.copyWith(
                          color: step.enabled ? null : theme.inactiveColor,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      if (step.comment != null && step.comment!.isNotEmpty)
                        Text(
                          step.comment!,
                          style: theme.typography.caption!,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      const SizedBox(height: 6),
                      _buildMetaRow(context, ref),
                    ],
                  ),
                ),
                const SizedBox(width: 6),
                DropDownButton(
                  title: const Icon(Icons.more_vert, size: 16),
                  items: [
                    MenuFlyoutItem(
                      leading: const Icon(Icons.copy, size: 14),
                      text: const Text('Nhân bản'),
                      onPressed: onDuplicate,
                    ),
                    if (onMoveUp != null)
                      MenuFlyoutItem(
                        leading: const Icon(Icons.arrow_upward, size: 14),
                        text: const Text('Di chuyển lên'),
                        onPressed: onMoveUp,
                      ),
                    if (onMoveDown != null)
                      MenuFlyoutItem(
                        leading: const Icon(Icons.arrow_downward, size: 14),
                        text: const Text('Di chuyển xuống'),
                        onPressed: onMoveDown,
                      ),
                    const MenuFlyoutSeparator(),
                    MenuFlyoutItem(
                      leading: const Icon(Icons.delete_outline, size: 14),
                      text: const Text('Xóa'),
                      onPressed: onDelete,
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildMetaRow(BuildContext context, WidgetRef ref) {
    final theme = FluentTheme.of(context);
    final entries = step.parameters.entries
        .where((e) => e.value != null && e.value.toString().isNotEmpty)
        .toList();

    TestObject? object;
    if (step.objectId != null) {
      object = ref.watch(
        objectRepositoryProvider.select((list) {
          try {
            return list.firstWhere((o) => o.id == step.objectId);
          } on StateError {
            return null;
          }
        }),
      );
    }

    final children = <Widget>[];
    if (object != null) {
      children.add(_buildMetaChip(
        context,
        icon: Icons.account_tree,
        text: object.name,
        color: theme.accentColor,
      ));
    }
    for (final entry in entries) {
      children.add(_buildMetaChip(
        context,
        icon: Icons.tune,
        text: '${entry.key}: ${entry.value}',
        color: theme.inactiveColor,
      ));
    }
    if (step.outputVariable != null) {
      children.add(_buildMetaChip(
        context,
        icon: Icons.output,
        text: '→ ${step.outputVariable}',
        color: theme.accentColor,
      ));
    }

    if (children.isEmpty) return const SizedBox.shrink();
    return Wrap(
      spacing: 8,
      runSpacing: 4,
      children: children,
    );
  }

  Widget _buildMetaChip(
    BuildContext context, {
    required IconData icon,
    required String text,
    required Color color,
  }) {
    final theme = FluentTheme.of(context);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: color.withValues(alpha: 0.3)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 10, color: color),
          const SizedBox(width: 4),
          Text(
            text,
            style: theme.typography.caption!.copyWith(
              color: color,
              fontSize: 11,
            ),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ],
      ),
    );
  }
}

IconData _keywordCategoryIcon(String? category) {
  switch (category?.toLowerCase()) {
    case 'web':
      return Icons.web;
    case 'mobile':
      return Icons.phone_android;
    case 'api':
      return Icons.api;
    case 'database':
      return Icons.storage;
    case 'file':
      return Icons.folder;
    case 'logic':
      return Icons.call_split;
    case 'utility':
      return Icons.build;
    default:
      return Icons.label_outline;
  }
}

Color _keywordCategoryColor(BuildContext context, String? category) {
  switch (category?.toLowerCase()) {
    case 'web':
      return Colors.blue;
    case 'mobile':
      return Colors.teal;
    case 'api':
      return Colors.orange;
    case 'database':
      return Colors.purple;
    case 'file':
      return Colors.orange;
    case 'logic':
      return Colors.orange;
    case 'utility':
      return Colors.grey;
    default:
      return FluentTheme.of(context).accentColor;
  }
}

class _StepDetailEditor extends ConsumerStatefulWidget {
  const _StepDetailEditor({
    required this.filePath,
    required this.stepId,
    this.onChanged,
  });

  final String filePath;
  final String stepId;
  final VoidCallback? onChanged;

  @override
  ConsumerState<_StepDetailEditor> createState() => _StepDetailEditorState();
}

class _StepDetailEditorState extends ConsumerState<_StepDetailEditor> {
  late TextEditingController _outputController;
  late TextEditingController _commentController;
  late TextEditingController _timeoutController;
  late TextEditingController _expectedController;

  @override
  void initState() {
    super.initState();
    _outputController = TextEditingController();
    _commentController = TextEditingController();
    _timeoutController = TextEditingController();
    _expectedController = TextEditingController();
  }

  @override
  void didUpdateWidget(covariant _StepDetailEditor oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.stepId != widget.stepId) {
      _disposeControllers();
      _outputController = TextEditingController();
      _commentController = TextEditingController();
      _timeoutController = TextEditingController();
      _expectedController = TextEditingController();
    }
  }

  @override
  void dispose() {
    _disposeControllers();
    super.dispose();
  }

  void _disposeControllers() {
    _outputController.dispose();
    _commentController.dispose();
    _timeoutController.dispose();
    _expectedController.dispose();
  }

  void _syncControllers(TestStep step) {
    final output = step.outputVariable ?? '';
    if (_outputController.text != output) {
      _outputController.text = output;
    }
    final comment = step.comment ?? '';
    if (_commentController.text != comment) {
      _commentController.text = comment;
    }
    final timeout = step.timeoutMs?.toString() ?? '';
    if (_timeoutController.text != timeout) {
      _timeoutController.text = timeout;
    }
    final expected = step.expectedValue ?? '';
    if (_expectedController.text != expected) {
      _expectedController.text = expected;
    }
  }

  @override
  Widget build(BuildContext context) {
    final editorAsync = ref.watch(testCaseEditorProvider(widget.filePath));
    final testCase = editorAsync.valueOrNull?.testCase;
    final steps = testCase?.steps ?? <TestStep>[];
    final step = steps.cast<TestStep?>().firstWhere(
          (s) => s?.id == widget.stepId,
          orElse: () => null,
        );
    if (step == null) {
      return const Center(child: Text('Không tìm thấy bước'));
    }

    final keyword = KeywordRegistry.get(step.keywordId);

    _syncControllers(step);

    return Padding(
      padding: const EdgeInsets.all(12),
      child: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _buildKeywordSelector(step),
            const SizedBox(height: 16),
            if (keyword?.requiresObject ?? false) ...[
              _buildSectionTitle('Đối tượng'),
              _buildObjectRow(step),
              const SizedBox(height: 16),
            ],
            if (keyword != null && keyword.parameters.isNotEmpty) ...[
              _buildSectionTitle('Tham số'),
              _buildParameterFields(step, keyword),
              const SizedBox(height: 16),
            ],
            if (keyword?.returnType != null) ...[
              _buildSectionTitle('Lưu kết quả'),
              _buildOutputRow(step),
              const SizedBox(height: 16),
            ],
            _buildSectionTitle('Thời gian chờ'),
            _buildTimeoutRow(step),
            const SizedBox(height: 16),
            if (keyword?.returnType != null) ...[
              _buildSectionTitle('Kiểm chứng'),
              _buildExpectedValueRow(step),
              const SizedBox(height: 16),
            ],
            _buildSectionTitle('Tùy chọn'),
            _buildOptionsRow(step),
          ],
        ),
      ),
    );
  }

  Widget _buildSectionTitle(String title) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Text(
        title,
        style: FluentTheme.of(context).typography.caption!.copyWith(
              fontWeight: FontWeight.w600,
              color: FluentTheme.of(context).accentColor,
            ),
      ),
    );
  }

  Widget _buildKeywordSelector(TestStep step) {
    final keywords = KeywordRegistry.all;
    return ComboBox<String>(
      value: step.keywordId,
      items: keywords.map((k) {
        return ComboBoxItem(
          value: k.id,
          child: Text('${k.category} › ${k.displayName}'),
        );
      }).toList(),
      onChanged: (value) {
        if (value == null || value == step.keywordId) return;
        ref.read(testCaseEditorProvider(widget.filePath).notifier).updateStep(
              step.id,
              (s) => s.copyWith(keywordId: value),
            );
        widget.onChanged?.call();
      },
    );
  }

  Widget _buildObjectRow(TestStep step) {
    final theme = FluentTheme.of(context);
    final object = ref.watch(
      objectRepositoryProvider.select((list) {
        try {
          return list.firstWhere((o) => o.id == step.objectId);
        } on StateError {
          return null;
        }
      }),
    );

    return Row(
      children: [
        Expanded(
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            decoration: BoxDecoration(
              border:
                  Border.all(color: theme.inactiveColor.withValues(alpha: 0.5)),
              borderRadius: BorderRadius.circular(4),
            ),
            child: Row(
              children: [
                Icon(Icons.account_tree, size: 14, color: theme.accentColor),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    object?.name ?? 'Chưa chọn đối tượng',
                    style: theme.typography.body!.copyWith(
                      color: object == null ? theme.inactiveColor : null,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(width: 8),
        Tooltip(
          message: 'Chọn đối tượng',
          child: Button(
            onPressed: () => _showObjectPicker(step),
            child: const Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(Icons.account_tree, size: 14),
                SizedBox(width: 4),
                Text('Chọn'),
              ],
            ),
          ),
        ),
        if (step.objectId != null)
          Padding(
            padding: const EdgeInsets.only(left: 8),
            child: IconButton(
              icon: const Icon(Icons.clear, size: 14),
              onPressed: () {
                ref
                    .read(testCaseEditorProvider(widget.filePath).notifier)
                    .setStepObject(
                      step.id,
                      null,
                    );
                widget.onChanged?.call();
              },
            ),
          ),
      ],
    );
  }

  Future<void> _showObjectPicker(TestStep step) async {
    final keyword = KeywordRegistry.get(step.keywordId);
    final result = await showDialog<ObjectSelectorResult?>(
      context: context,
      builder: (context) => ObjectSelectorDialog(
        selectedId: step.objectId,
        keywordCategory: keyword?.category,
      ),
    );
    if (result == null) return;
    if (!mounted) return;
    ref.read(testCaseEditorProvider(widget.filePath).notifier).setStepObject(
          step.id,
          result.cleared ? null : result.objectId,
        );
    widget.onChanged?.call();
  }

  Widget _buildParameterFields(TestStep step, Keyword keyword) {
    final notifier = ref.read(testCaseEditorProvider(widget.filePath).notifier);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: keyword.parameters.map((param) {
        final value = step.parameters[param.name];
        return Padding(
          padding: const EdgeInsets.only(bottom: 8),
          child: _ParameterField(
            parameter: param,
            value: value,
            onChanged: (v) {
              notifier.setStepParameter(
                step.id,
                param.name,
                v,
              );
              widget.onChanged?.call();
            },
          ),
        );
      }).toList(),
    );
  }

  Widget _buildOutputRow(TestStep step) {
    return TextBox(
      controller: _outputController,
      placeholder: 'Tên biến lưu kết quả',
      prefix: const Padding(
        padding: EdgeInsets.only(left: 8),
        child: Text('Lưu vào:'),
      ),
      onChanged: (value) {
        ref.read(testCaseEditorProvider(widget.filePath).notifier).updateStep(
              step.id,
              (s) => s.copyWith(outputVariable: value.isEmpty ? null : value),
            );
        widget.onChanged?.call();
      },
    );
  }

  Widget _buildTimeoutRow(TestStep step) {
    return TextBox(
      controller: _timeoutController,
      placeholder: 'Thời gian chờ (ms)',
      keyboardType: TextInputType.number,
      onChanged: (value) {
        final ms = int.tryParse(value);
        ref.read(testCaseEditorProvider(widget.filePath).notifier).updateStep(
              step.id,
              (s) => s.copyWith(timeoutMs: ms),
            );
        widget.onChanged?.call();
      },
    );
  }

  Widget _buildExpectedValueRow(TestStep step) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        TextBox(
          controller: _expectedController,
          placeholder: 'Giá trị mong đợi',
          onChanged: (value) {
            ref
                .read(testCaseEditorProvider(widget.filePath).notifier)
                .setStepExpectedValue(
                  step.id,
                  value.isEmpty ? null : value,
                );
            widget.onChanged?.call();
          },
        ),
        const SizedBox(height: 8),
        ComboBox<AssertionCondition?>(
          value: step.condition,
          items: AssertionCondition.values.map((c) {
            return ComboBoxItem(
              value: c,
              child: Text(_assertionLabel(c)),
            );
          }).toList()
            ..insert(
              0,
              const ComboBoxItem(
                value: null,
                child: Text('Không kiểm chứng'),
              ),
            ),
          onChanged: (value) {
            ref
                .read(testCaseEditorProvider(widget.filePath).notifier)
                .setStepCondition(
                  step.id,
                  value,
                );
            widget.onChanged?.call();
          },
        ),
      ],
    );
  }

  Widget _buildOptionsRow(TestStep step) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        TextBox(
          controller: _commentController,
          placeholder: 'Ghi chú / mô tả',
          onChanged: (value) {
            ref
                .read(testCaseEditorProvider(widget.filePath).notifier)
                .updateStep(
                  step.id,
                  (s) => s.copyWith(comment: value.isEmpty ? null : value),
                );
            widget.onChanged?.call();
          },
        ),
        const SizedBox(height: 8),
        Row(
          children: [
            Expanded(
              child: ComboBox<FailureHandling?>(
                value: step.failureHandling,
                items: FailureHandling.values.map((fh) {
                  return ComboBoxItem(
                    value: fh,
                    child: Text(_failureHandlingLabel(fh)),
                  );
                }).toList()
                  ..insert(
                    0,
                    const ComboBoxItem(
                      value: null,
                      child: Text('Xử lý lỗi mặc định'),
                    ),
                  ),
                onChanged: (value) {
                  ref
                      .read(testCaseEditorProvider(widget.filePath).notifier)
                      .updateStep(
                        step.id,
                        (s) => s.copyWith(failureHandling: value),
                      );
                  widget.onChanged?.call();
                },
              ),
            ),
            const SizedBox(width: 12),
            ToggleSwitch(
              checked: step.enabled,
              onChanged: (value) {
                ref
                    .read(testCaseEditorProvider(widget.filePath).notifier)
                    .setStepEnabled(
                      step.id,
                      value,
                    );
                widget.onChanged?.call();
              },
              content: Text(step.enabled ? 'Bật' : 'Tắt'),
            ),
          ],
        ),
      ],
    );
  }

  String _assertionLabel(AssertionCondition condition) {
    switch (condition) {
      case AssertionCondition.equals:
        return 'Bằng';
      case AssertionCondition.notEquals:
        return 'Khác';
      case AssertionCondition.contains:
        return 'Chứa';
      case AssertionCondition.notContains:
        return 'Không chứa';
      case AssertionCondition.greaterThan:
        return 'Lớn hơn';
      case AssertionCondition.lessThan:
        return 'Nhỏ hơn';
      case AssertionCondition.matchesRegex:
        return 'Khớp regex';
      case AssertionCondition.isEmpty:
        return 'Rỗng';
      case AssertionCondition.isNotEmpty:
        return 'Không rỗng';
    }
  }

  String _failureHandlingLabel(FailureHandling handling) {
    switch (handling) {
      case FailureHandling.stopOnFailure:
        return 'Dừng khi lỗi';
      case FailureHandling.continueOnFailure:
        return 'Tiếp tục khi lỗi';
      case FailureHandling.optional:
        return 'Tùy chọn';
    }
  }
}

class _ParameterField extends ConsumerStatefulWidget {
  const _ParameterField({
    required this.parameter,
    required this.value,
    required this.onChanged,
  });

  final KeywordParameter parameter;
  final Object? value;
  final ValueChanged<Object?> onChanged;

  @override
  ConsumerState<_ParameterField> createState() => _ParameterFieldState();
}

class _ParameterFieldState extends ConsumerState<_ParameterField> {
  late final TextEditingController _controller;

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController(text: _valueText);
    _controller.addListener(_onControllerChanged);
  }

  @override
  void didUpdateWidget(covariant _ParameterField oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.value?.toString() != widget.value?.toString()) {
      final newText = _valueText;
      if (_controller.text != newText) {
        _controller.removeListener(_onControllerChanged);
        _controller.text = newText;
        _controller.addListener(_onControllerChanged);
      }
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  String get _valueText => widget.value?.toString() ?? '';

  void _onControllerChanged() {
    final text = _controller.text;
    switch (widget.parameter.type) {
      case KeywordValueType.integer:
      case KeywordValueType.number:
        final number = num.tryParse(text);
        widget.onChanged(number);
      case KeywordValueType.boolean:
        break;
      default:
        widget.onChanged(text.isEmpty ? null : text);
    }
  }

  @override
  Widget build(BuildContext context) {
    final label = widget.parameter.displayName ?? widget.parameter.name;
    final hint = widget.parameter.description?.isNotEmpty == true
        ? widget.parameter.description
        : null;

    if (widget.parameter.name == 'requestId') {
      final requests = ref.watch(apiRequestCollectionProvider);
      final selectedValue = widget.value?.toString() ?? '';
      final field = ComboBox<String>(
        value: selectedValue.isEmpty ? null : selectedValue,
        placeholder: Text(label),
        items: [
          const ComboBoxItem(value: '', child: Text('-- Chọn request --')),
          ...requests.map((r) => ComboBoxItem(
                value: r.id,
                child: Text(r.name),
              )),
        ],
        onChanged: (id) => widget.onChanged(id?.isEmpty == true ? null : id),
      );
      if (hint == null) return field;
      return Tooltip(
        message: hint,
        child: field,
      );
    }

    Widget field;
    switch (widget.parameter.type) {
      case KeywordValueType.boolean:
        field = Checkbox(
          checked: widget.value as bool? ??
              widget.parameter.defaultValue as bool? ??
              false,
          content: Text(label),
          onChanged: (checked) => widget.onChanged(checked ?? false),
        );
      case KeywordValueType.integer:
      case KeywordValueType.number:
        field = TextBox(
          controller: _controller,
          placeholder: label,
          keyboardType: TextInputType.number,
        );
      case KeywordValueType.string:
      case KeywordValueType.any:
      case KeywordValueType.object:
      case KeywordValueType.list:
      case KeywordValueType.map:
        field = TextBox(
          controller: _controller,
          placeholder: label,
        );
    }
    if (hint == null) return field;
    return Tooltip(
      message: hint,
      child: field,
    );
  }
}
