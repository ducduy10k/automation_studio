import 'dart:convert';
import 'dart:io';

import 'package:fluent_ui/fluent_ui.dart';
import 'package:flutter/material.dart' show Icons;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../app/providers/navigation_provider.dart';
import '../../../app/providers/workspace_provider.dart';
import '../../../core/interfaces/test_case.dart';
import '../../object_repository/models/test_object.dart';
import '../../object_repository/providers/object_repository_provider.dart';
import '../../object_repository/screens/test_object_editor_screen.dart';
import '../../object_repository/services/object_usage_finder.dart';
import '../../profiles/models/execution_profile.dart';
import '../../profiles/screens/execution_profile_screen.dart';
import '../../devices/utils/run_with_device.dart';
import '../../reports/providers/test_run_provider.dart';
import '../../settings/providers/settings_provider.dart';
import '../../test_cases/providers/test_case_provider.dart';
import '../../test_cases/screens/test_case_designer_screen.dart';
import '../../test_suites/models/test_suite.dart';
import '../../test_suites/providers/test_suite_provider.dart';
import '../../test_suites/screens/test_suite_screen.dart';
import '../providers/project_provider.dart';

/// A Project Explorer tree for the currently opened project.
class ProjectExplorer extends ConsumerWidget {
  const ProjectExplorer({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final project = ref.watch(currentProjectProvider);
    if (project == null) {
      return const Center(child: Text('Chưa có dự án nào được mở'));
    }

    return _ProjectTree(
      key: ValueKey(project.path),
      projectPath: project.path,
      projectName: project.name,
    );
  }
}

class _TreeItem {
  const _TreeItem({
    required this.path,
    required this.name,
    this.isDirectory = false,
    this.isVirtual = false,
    this.special,
  });

  final String path;
  final String name;
  final bool isDirectory;
  final bool isVirtual;
  final _SpecialFolder? special;
}

class _ProjectTree extends ConsumerStatefulWidget {
  const _ProjectTree({required this.projectPath, required this.projectName, super.key});

  final String projectPath;
  final String projectName;

  @override
  ConsumerState<_ProjectTree> createState() => _ProjectTreeState();
}

class _ProjectTreeState extends ConsumerState<_ProjectTree> {
  final _expanded = <String>{};
  final _searchController = TextEditingController();
  String _searchQuery = '';
  String? _selectedPath;
  String? _hoverPath;

  static const _configFileNames = {
    'project.json',
    'build.gradle',
    'console.properties',
    '.gitignore',
    'README.md',
  };

  @override
  void initState() {
    super.initState();
    _expanded.add(widget.projectPath);
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final visiblePaths = _searchQuery.isEmpty ? null : _computeVisiblePaths(
          widget.projectPath,
          widget.projectName,
          false,
        );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildSectionHeader('Project Explorer'),
        Padding(
          padding: const EdgeInsets.fromLTRB(8, 4, 8, 4),
          child: TextBox(
            controller: _searchController,
            placeholder: 'Tìm kiếm file hoặc thư mục...',
            prefix: const Icon(Icons.search, size: 16),
            onChanged: _onSearchChanged,
          ),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 8),
          child: Row(
            children: [
              Tooltip(
                message: 'Mở rộng tất cả',
                child: IconButton(
                  icon: const Icon(Icons.unfold_more, size: 16),
                  onPressed: _expandAll,
                ),
              ),
              Tooltip(
                message: 'Thu gọn tất cả',
                child: IconButton(
                  icon: const Icon(Icons.unfold_less, size: 16),
                  onPressed: _collapseAll,
                ),
              ),
              const Spacer(),
              Tooltip(
                message: 'Làm mới',
                child: IconButton(
                  icon: const Icon(Icons.refresh, size: 16),
                  onPressed: () => setState(() {}),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 2),
        Expanded(
          child: SingleChildScrollView(
            child: _buildNode(
              widget.projectPath,
              widget.projectName,
              0,
              isRoot: true,
              visiblePaths: visiblePaths,
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildSectionHeader(String title) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      child: Row(
        children: [
          const Icon(Icons.folder_outlined, size: 16),
          const SizedBox(width: 6),
          Text(
            title,
            style: FluentTheme.of(context).typography.bodyStrong!,
          ),
        ],
      ),
    );
  }

  void _onSearchChanged(String value) {
    final query = value.trim().toLowerCase();
    setState(() {
      _searchQuery = query;
      if (query.isNotEmpty) {
        _expanded
          ..addAll(_collectDirectoryPaths(widget.projectPath))
          ..add(_configNodePath(widget.projectPath));
      }
    });
  }

  String _configNodePath(String projectPath) => p.join(projectPath, '__config__');

  bool _isConfigFile(String path) => _configFileNames.contains(p.basename(path));

  Set<String> _collectDirectoryPaths(String path) {
    final result = <String>{};
    if (!FileSystemEntity.isDirectorySync(path)) return result;
    result.add(path);
    for (final child in Directory(path).listSync()) {
      if (child is Directory) {
        result.addAll(_collectDirectoryPaths(child.path));
      }
    }
    return result;
  }

  Set<String> _computeVisiblePaths(String path, String name, bool isVirtual) {
    final matches = name.toLowerCase().contains(_searchQuery);
    final isDirectory = isVirtual || FileSystemEntity.isDirectorySync(path);
    if (!isDirectory) {
      return matches ? {path} : <String>{};
    }

    final visible = <String>{};
    var anyChildVisible = matches;
    for (final child in _listChildren(path, isVirtual)) {
      final childVisible = _computeVisiblePaths(
        child.path,
        child.name,
        child.isVirtual,
      );
      if (childVisible.isNotEmpty) {
        anyChildVisible = true;
        visible.addAll(childVisible);
      }
    }
    if (anyChildVisible) visible.add(path);
    return visible;
  }

  Widget _buildNode(
    String path,
    String name,
    int depth, {
    bool isRoot = false,
    bool isVirtual = false,
    Set<String>? visiblePaths,
  }) {
    if (visiblePaths != null && !visiblePaths.contains(path)) {
      return const SizedBox.shrink();
    }

    final isDirectory = isVirtual || FileSystemEntity.isDirectorySync(path);
    final resolvedName = isRoot || isVirtual
        ? name
        : _isInsideObjectRepository(path) && !isDirectory
            ? _readObjectName(path) ?? p.basenameWithoutExtension(path)
            : p.basenameWithoutExtension(path);
    final isExpanded = _expanded.contains(path);
    final special = isDirectory
        ? _specialForPath(path, resolvedName)
        : _specialForPath(p.dirname(path), p.basename(p.dirname(path)));

    final children = isDirectory && isExpanded
        ? _listChildren(path, isVirtual)
        : const <_TreeItem>[];

    final isSelected = _selectedPath == path;
    final isHover = _hoverPath == path;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        MouseRegion(
          onEnter: (_) => setState(() => _hoverPath = path),
          onExit: (_) => setState(() => _hoverPath = null),
          child: GestureDetector(
            onSecondaryTapUp: (details) => _showContextMenu(
              context,
              path,
              isDirectory,
              special,
              isVirtual,
              details.globalPosition,
            ),
            onTap: isDirectory
                ? () => _toggleAndSelect(path)
                : () => _select(path),
            onDoubleTap: isDirectory
                ? null
                : () => _onOpen(context, path, isVirtual),
            child: Container(
              padding: EdgeInsets.only(left: depth * 16.0 + 4, right: 4),
              color: isSelected
                  ? FluentTheme.of(context).accentColor.withAlpha(40)
                  : isHover
                      ? FluentTheme.of(context).accentColor.withOpacity(0.08)
                      : Colors.transparent,
              child: Row(
                children: [
                  if (isDirectory)
                    Icon(
                      isExpanded ? Icons.arrow_drop_down : Icons.arrow_right,
                      size: 18,
                    )
                  else
                    const SizedBox(width: 18),
                  const SizedBox(width: 4),
                  Icon(
                    isDirectory
                        ? (special?.folderIcon ??
                            (isVirtual ? Icons.settings_outlined : Icons.folder_outlined))
                        : _fileIcon(path),
                    size: 18,
                    color: isDirectory ? null : _fileColor(path, context),
                  ),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      resolvedName,
                      overflow: TextOverflow.ellipsis,
                      style: FluentTheme.of(context).typography.body!,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
        if (isExpanded)
          ...children.map((child) {
            return _buildNode(
              child.path,
              child.name,
              depth + 1,
              isVirtual: child.isVirtual,
              visiblePaths: visiblePaths,
            );
          }),
      ],
    );
  }

  void _select(String path) {
    setState(() => _selectedPath = path);
  }

  void _toggleAndSelect(String path) {
    setState(() {
      _selectedPath = path;
      if (_expanded.contains(path)) {
        _expanded.remove(path);
      } else {
        _expanded.add(path);
      }
    });
  }

  void _expandAll() {
    setState(() {
      _expanded
        ..addAll(_collectDirectoryPaths(widget.projectPath))
        ..add(_configNodePath(widget.projectPath));
    });
  }

  void _collapseAll() {
    setState(() {
      _expanded.removeWhere((p) => p != widget.projectPath);
    });
  }

  String? _readObjectName(String path) {
    try {
      final file = File(path);
      if (!file.existsSync()) return null;
      final content = file.readAsStringSync();
      final json = jsonDecode(content) as Map<String, dynamic>;
      final name = json['name'] as String?;
      return name?.trim().isNotEmpty == true ? name : null;
    } on Exception {
      return null;
    }
  }

  _SpecialFolder? _specialForPath(String path, String resolvedName) {
    if (path == _configNodePath(widget.projectPath)) return null;
    final special = _SpecialFolder.fromName(resolvedName);
    if (special != null) return special;
    for (final special in _SpecialFolder._all) {
      if (_isInsideProjectDirectory(path, special.name)) {
        return special;
      }
    }
    return null;
  }

  bool _isInsideProjectDirectory(String path, String dirName) {
    final project = ref.read(currentProjectProvider);
    if (project == null) return false;
    final dir = p.join(project.path, dirName);
    return p.isWithin(dir, path) || p.equals(dir, path);
  }

  bool _isInsideObjectRepository(String path) {
    return _isInsideProjectDirectory(path, 'ObjectRepository');
  }

  static const _folderOrder = [
    'Profiles',
    'TestCases',
    'ObjectRepository',
    'TestSuites',
    'DataFiles',
    'Checkpoints',
    'Keywords',
    'TestListeners',
    'Reports',
    'Include',
    'Plugins',
  ];

  List<_TreeItem> _listChildren(String path, bool isVirtual) {
    if (isVirtual) {
      final project = ref.read(currentProjectProvider);
      if (project == null) return const [];
      final dir = Directory(project.path);
      final items = dir
          .listSync()
          .where((e) => e is File && _isConfigFile(e.path))
          .map((e) => _TreeItem(
                path: e.path,
                name: p.basename(e.path),
                isDirectory: false,
              ))
          .toList();
      items.sort((a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()));
      return items;
    }

    try {
      final dir = Directory(path);
      final children = dir.listSync().where((e) {
        final name = p.basename(e.path);
        if (name == '__MACOSX') return false;
        if (e is Directory && name.startsWith('.')) return false;
        if (name.startsWith('.') && name != '.gitignore') return false;
        if (_isConfigFile(e.path)) return false;
        return true;
      }).toList();

      children.sort((a, b) {
        final aIsDir = a is Directory;
        final bIsDir = b is Directory;
        if (aIsDir && !bIsDir) return -1;
        if (!aIsDir && bIsDir) return 1;

        final aName = p.basename(a.path);
        final bName = p.basename(b.path);
        final aIndex = _folderOrder.indexOf(aName);
        final bIndex = _folderOrder.indexOf(bName);
        if (aIndex != -1 && bIndex != -1) return aIndex.compareTo(bIndex);
        if (aIndex != -1) return -1;
        if (bIndex != -1) return 1;

        return a.path.toLowerCase().compareTo(b.path.toLowerCase());
      });

      final items = children.map((e) {
        final childName = p.basename(e.path);
        return _TreeItem(
          path: e.path,
          name: childName,
          isDirectory: e is Directory,
          special: e is Directory ? _SpecialFolder.fromName(childName) : null,
        );
      }).toList();

      if (path == widget.projectPath) {
        final configFiles = dir
            .listSync()
            .where((e) => e is File && _isConfigFile(e.path))
            .toList();
        if (configFiles.isNotEmpty) {
          items.add(_TreeItem(
            path: _configNodePath(path),
            name: 'Cấu hình',
            isDirectory: true,
            isVirtual: true,
            special: null,
          ));
        }
      }

      return items;
    } on Exception {
      return const [];
    }
  }

  IconData _fileIcon(String path) {
    final ext = p.extension(path).toLowerCase();
    switch (ext) {
      case '.json':
        return Icons.data_object;
      case '.md':
        return Icons.description_outlined;
      case '.gradle':
      case '.properties':
        return Icons.settings_outlined;
      case '.dart':
        return Icons.code;
      case '.java':
        return Icons.coffee_outlined;
      default:
        return Icons.insert_drive_file_outlined;
    }
  }

  Color? _fileColor(String path, BuildContext context) {
    final ext = p.extension(path).toLowerCase();
    final theme = FluentTheme.of(context);
    switch (ext) {
      case '.json':
        return Colors.blue;
      case '.gradle':
      case '.properties':
        return Colors.orange;
      case '.dart':
        return Colors.teal;
      case '.java':
        return Colors.red;
      default:
        return theme.typography.body!.color;
    }
  }

  void _showContextMenu(
    BuildContext context,
    String path,
    bool isDirectory,
    _SpecialFolder? special,
    bool isVirtual,
    Offset position,
  ) {
    final overlay = Overlay.of(context);
    late final OverlayEntry entry;
    void close() => entry.remove();

    final newType = special?.newItemType ?? _NewItemType.folder;
    final newLabel = isDirectory && special != null ? 'Tạo ${special.newItemLabel}' : null;

    entry = OverlayEntry(
      builder: (menuContext) => Stack(
        children: [
          Positioned.fill(
            child: GestureDetector(
              behavior: HitTestBehavior.translucent,
              onTap: close,
              child: const ColoredBox(color: Colors.transparent),
            ),
          ),
          Positioned(
            left: position.dx,
            top: position.dy,
            child: Acrylic(
              child: Card(
                padding: EdgeInsets.zero,
                child: IntrinsicWidth(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      if (isDirectory &&
                          special?.newItemType == _NewItemType.testObject) ...[
                        _ContextMenuItem(
                          icon: Icons.create_new_folder_outlined,
                          label: 'Tạo thư mục',
                          onTap: () {
                            close();
                            _onNewItem(context, path, _NewItemType.folder);
                          },
                        ),
                        _ContextMenuItem(
                          icon: Icons.web_outlined,
                          label: 'Tạo WebObject',
                          onTap: () {
                            close();
                            _onNewItem(
                              context,
                              path,
                              _NewItemType.testObject,
                              objectType: TestObjectType.web,
                            );
                          },
                        ),
                        _ContextMenuItem(
                          icon: Icons.phone_android_outlined,
                          label: 'Tạo Mobile object',
                          onTap: () {
                            close();
                            _onNewItem(
                              context,
                              path,
                              _NewItemType.testObject,
                              objectType: TestObjectType.mobile,
                            );
                          },
                        ),
                      ] else if (isDirectory &&
                          special?.newItemType == _NewItemType.testCase) ...[
                        _ContextMenuItem(
                          icon: Icons.create_new_folder_outlined,
                          label: 'Tạo thư mục',
                          onTap: () {
                            close();
                            _onNewItem(context, path, _NewItemType.folder);
                          },
                        ),
                        _ContextMenuItem(
                          icon: Icons.note_add_outlined,
                          label: newLabel!,
                          onTap: () {
                            close();
                            _onNewItem(context, path, newType);
                          },
                        ),
                      ] else ...[
                        if (isDirectory && !isVirtual) ...[
                          _ContextMenuItem(
                            icon: Icons.create_new_folder_outlined,
                            label: 'Tạo thư mục',
                            onTap: () {
                              close();
                              _onNewItem(context, path, _NewItemType.folder);
                            },
                          ),
                          if (newLabel != null)
                            _ContextMenuItem(
                              icon: Icons.note_add_outlined,
                              label: newLabel,
                              onTap: () {
                                close();
                                _onNewItem(context, path, newType);
                              },
                            ),
                          const Divider(),
                        ],
                        if (special?.newItemType == _NewItemType.testCase && !isDirectory) ...[
                          _ContextMenuItem(
                            icon: Icons.play_arrow_outlined,
                            label: 'Chạy test case',
                            onTap: () {
                              close();
                              _onRunTestCase(path);
                            },
                          ),
                          const Divider(),
                        ],
                        if (special?.newItemType == _NewItemType.testSuite && !isDirectory) ...[
                          _ContextMenuItem(
                            icon: Icons.playlist_play_outlined,
                            label: 'Chạy test suite',
                            onTap: () {
                              close();
                              _onRunTestSuite(path);
                            },
                          ),
                          const Divider(),
                        ],
                        if (!isVirtual)
                          _ContextMenuItem(
                            icon: Icons.open_in_new_outlined,
                            label: 'Mở',
                            onTap: () {
                              close();
                              _onOpen(context, path, isVirtual);
                            },
                          ),
                        if (!isVirtual)
                          _ContextMenuItem(
                            icon: Icons.drive_file_rename_outline_outlined,
                            label: 'Đổi tên',
                            onTap: () {
                              close();
                              _onRename(context, path);
                            },
                          ),
                        if (!isVirtual) ...[
                          _ContextMenuItem(
                            icon: Icons.copy_outlined,
                            label: 'Sao chép',
                            onTap: () {
                              close();
                              _onCopy(context, path);
                            },
                          ),
                          _ContextMenuItem(
                            icon: Icons.cut_outlined,
                            label: 'Cắt',
                            onTap: () {
                              close();
                              _onCut(context, path);
                            },
                          ),
                        ],
                        _ContextMenuItem(
                          icon: Icons.paste_outlined,
                          label: 'Dán',
                          onTap: () {
                            close();
                            _onPaste(context, path);
                          },
                        ),
                        const Divider(),
                        if (!isVirtual)
                          _ContextMenuItem(
                            icon: Icons.delete_outline,
                            label: 'Xóa',
                            onTap: () {
                              close();
                              _onDelete(context, path);
                            },
                          ),
                        _ContextMenuItem(
                          icon: Icons.refresh_outlined,
                          label: 'Làm mới',
                          onTap: () {
                            close();
                            setState(() {});
                          },
                        ),
                        const Divider(),
                        if (special?.newItemType == _NewItemType.testObject && !isDirectory)
                          _ContextMenuItem(
                            icon: Icons.merge_outlined,
                            label: 'Xem tham chiếu',
                            onTap: () {
                              close();
                              _onShowReferences(context, path);
                            },
                          ),
                        _ContextMenuItem(
                          icon: Icons.folder_open_outlined,
                          label: 'Mở thư mục chứa',
                          onTap: () {
                            close();
                            _onOpenContainingFolder(context, path);
                          },
                        ),
                      ],
                    ],
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
    overlay.insert(entry);
  }

  Future<void> _onNewItem(
    BuildContext context,
    String parentPath,
    _NewItemType type, {
    TestObjectType? objectType,
  }) async {
    final label = type == _NewItemType.folder
        ? 'thư mục'
        : _SpecialFolder._all
            .firstWhere((s) => s.newItemType == type)
            .newItemLabel;

    final name = await showDialog<String>(
      context: context,
      builder: (context) => _NewNamedItemDialog(label: label),
    );
    if (name == null || name.isEmpty) return;

    final safeName = _safeFileName(name);
    switch (type) {
      case _NewItemType.folder:
        final dir = Directory(p.join(parentPath, safeName));
        if (!dir.existsSync()) await dir.create(recursive: true);
      case _NewItemType.testCase:
        final testCase = TestCase.create(name: name);
        await _writeJson(
          p.join(parentPath, '$safeName.json'),
          testCase.toJson(),
        );
        ref.read(selectedPaneIndexProvider.notifier).state = 2;
        ref.read(currentTestCaseProvider.notifier).load(testCase);
      case _NewItemType.testSuite:
        final suite = TestSuite.create(name: name);
        await _writeJson(
          p.join(parentPath, '$safeName.json'),
          suite.toJson(),
        );
        ref.read(selectedPaneIndexProvider.notifier).state = 3;
        ref.read(currentTestSuiteProvider.notifier).load(suite);
      case _NewItemType.testObject:
        final object = await _createTestObject(
          parentPath,
          name,
          objectType ?? TestObjectType.web,
        );
        if (object == null) return;
        _openTestObjectEditor(object, parentPath);
        setState(() {});
        return;
      case _NewItemType.profile:
        final profile = ExecutionProfile.create(name: name);
        await _writeJson(
          p.join(parentPath, '$safeName.json'),
          profile.toJson(),
        );
        ref.read(selectedPaneIndexProvider.notifier).state = 5;
      case _NewItemType.keyword:
        final file = File(p.join(parentPath, '$safeName.dart'));
        await file.writeAsString(
          '// Automation Studio custom keyword: $name\n',
        );
      case _NewItemType.dataFile:
        final file = File(p.join(parentPath, '$safeName.csv'));
        await file.writeAsString('key,value\n');
      case _NewItemType.checkpoint:
        await _writeJson(
          p.join(parentPath, '$safeName.json'),
          {'name': name, 'createdAt': DateTime.now().toIso8601String()},
        );
      case _NewItemType.testListener:
        await _writeJson(
          p.join(parentPath, '$safeName.json'),
          {
            'name': name,
            'events': [],
            'createdAt': DateTime.now().toIso8601String(),
          },
        );
    }
    setState(() {});
  }

  Future<void> _onRunTestCase(String path) async {
    try {
      final project = ref.read(currentProjectProvider);
      if (project == null) return;

      final json = jsonDecode(await File(path).readAsString()) as Map<String, dynamic>;
      final testCase = TestCase.fromJson(json);

      await ref.read(objectRepositoryProvider.notifier).loadObjects();
      final objects = ref.read(objectRepositoryProvider);
      final objectMap = {for (final o in objects) o.id: o};

      ExecutionProfile? profile;
      final profileFile = File(p.join(project.path, 'Profiles', 'default.json'));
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
          severity: result.success ? InfoBarSeverity.success : InfoBarSeverity.error,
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

  Future<void> _onRunTestSuite(String path) async {
    try {
      final project = ref.read(currentProjectProvider);
      if (project == null) return;

      final suiteJson = jsonDecode(await File(path).readAsString()) as Map<String, dynamic>;
      final suite = TestSuite.fromJson(suiteJson);

      final testCases = <TestCase>[];
      final testCasesDir = Directory(p.join(project.path, 'TestCases'));
      if (await testCasesDir.exists()) {
        await for (final entity in testCasesDir.list(recursive: true)) {
          if (entity is! File || !entity.path.endsWith('.json')) continue;
          try {
            final tcJson = jsonDecode(await entity.readAsString()) as Map<String, dynamic>;
            testCases.add(TestCase.fromJson(tcJson));
          } on Exception {
            // Bỏ qua file lỗi.
          }
        }
      }

      await ref.read(objectRepositoryProvider.notifier).loadObjects();
      final objects = ref.read(objectRepositoryProvider);
      final objectMap = {for (final o in objects) o.id: o};

      ExecutionProfile? profile;
      final profileFile = File(p.join(project.path, 'Profiles', 'default.json'));
      if (await profileFile.exists()) {
        profile = ExecutionProfile.fromJson(
          jsonDecode(await profileFile.readAsString()) as Map<String, dynamic>,
        );
      }

      final selectedPlatform = ref.read(selectedRunPlatformProvider) ??
          ref.read(settingsProvider).defaultPlatform;

      final results = await runSuiteWithDevicePicker(
        context,
        ref,
        suite: suite,
        availableTestCases: testCases,
        profile: profile,
        platform: selectedPlatform,
        objectRepository: objectMap,
      );

      if (!mounted || results == null) return;
      final passed = results.where((r) => r.success).length;
      displayInfoBar(
        context,
        builder: (context, close) => InfoBar(
          title: const Text('Chạy test suite xong'),
          content: Text('$passed/${results.length} test case thành công'),
          severity: passed == results.length ? InfoBarSeverity.success : InfoBarSeverity.warning,
          onClose: close,
        ),
      );
    } on Exception catch (e) {
      if (!mounted) return;
      displayInfoBar(
        context,
        builder: (context, close) => InfoBar(
          title: const Text('Lỗi khi chạy test suite'),
          content: Text(e.toString()),
          severity: InfoBarSeverity.error,
          onClose: close,
        ),
      );
    }
  }

  Future<void> _writeJson(String path, Map<String, dynamic> data) async {
    final file = File(path);
    await file.writeAsString(
      const JsonEncoder.withIndent('  ').convert(data),
    );
  }

  String _safeFileName(String name) {
    return name
        .trim()
        .replaceAll(RegExp(r'[\/:*?"<>|]'), '')
        .replaceAll(RegExp(r'\s+'), '_');
  }

  void _onOpen(BuildContext context, String path, bool isVirtual) {
    if (isVirtual) {
      _onOpenContainingFolder(context, path);
      return;
    }
    if (FileSystemEntity.isDirectorySync(path)) return;

    final parentName = p.basename(p.dirname(path));
    final special = _specialForPath(path, parentName);
    final fileName = p.basenameWithoutExtension(path);

    switch (special?.newItemType) {
      case _NewItemType.testCase:
        ref.read(workspaceProvider.notifier).openTab(
              WorkspaceTab(
                id: 'test_case:$path',
                title: fileName,
                icon: Icons.science_outlined,
                content: TestCaseDesignerScreen(filePath: path),
              ),
            );
        break;
      case _NewItemType.testObject:
        final objectName = _readObjectName(path) ?? fileName;
        ref.read(workspaceProvider.notifier).openTab(
              WorkspaceTab(
                id: 'object:$path',
                title: objectName,
                icon: Icons.account_tree_outlined,
                content: TestObjectEditorScreen(filePath: path),
              ),
            );
        break;
      case _NewItemType.testSuite:
        ref.read(workspaceProvider.notifier).openTab(
              WorkspaceTab(
                id: 'suite:$path',
                title: fileName,
                icon: Icons.layers_outlined,
                content: const TestSuiteScreen(),
              ),
            );
        break;
      case _NewItemType.profile:
        ref.read(workspaceProvider.notifier).openTab(
              WorkspaceTab(
                id: 'profile:$path',
                title: fileName,
                icon: Icons.tune_outlined,
                content: const ExecutionProfileScreen(),
              ),
            );
        break;
      default:
        displayInfoBar(
          context,
          builder: (context, close) => InfoBar(
            title: const Text('Mở'),
            content: Text('Chưa hỗ trợ mở file $fileName.'),
            severity: InfoBarSeverity.info,
            onClose: close,
          ),
        );
    }
  }

  Future<TestObject?> _createTestObject(
    String parentPath,
    String name,
    TestObjectType type,
  ) async {
    final project = ref.read(currentProjectProvider);
    if (project == null) return null;

    final objectsDir = p.join(project.path, 'ObjectRepository');
    var folderPath = p.relative(parentPath, from: objectsDir);
    if (folderPath == '.') folderPath = '';

    final object = TestObject.create(
      name: name,
      type: type,
      folderPath: folderPath,
    );
    await ref.read(objectRepositoryProvider.notifier).saveObject(object);
    return object;
  }

  void _openTestObjectEditor(TestObject object, String parentPath) {
    final filePath = p.join(parentPath, '${object.name}.json');
    ref.read(workspaceProvider.notifier).openTab(
          WorkspaceTab(
            id: 'object:$filePath',
            title: object.name,
            icon: Icons.account_tree_outlined,
            content: TestObjectEditorScreen(filePath: filePath),
          ),
        );
  }

  Future<void> _onRename(BuildContext context, String path) async {
    final isDir = FileSystemEntity.isDirectorySync(path);
    final name = isDir ? p.basename(path) : p.basenameWithoutExtension(path);
    final newName = await showDialog<String>(
      context: context,
      builder: (context) => _RenameDialog(initialName: name),
    );
    if (newName == null || newName.isEmpty || newName == name) return;

    if (!isDir && _isInsideObjectRepository(path)) {
      try {
        final file = File(path);
        final content = await file.readAsString();
        final json = jsonDecode(content) as Map<String, dynamic>;
        json['name'] = newName;

        final dir = p.dirname(path);
        var newFileName = '$newName.json';
        var newFilePath = p.join(dir, newFileName);
        var suffix = 2;
        while (await File(newFilePath).exists() && newFilePath != path) {
          newFileName = '${newName}_$suffix.json';
          newFilePath = p.join(dir, newFileName);
          suffix++;
        }

        if (newFilePath != path) {
          await file.delete();
        }
        await File(newFilePath).writeAsString(
          const JsonEncoder.withIndent('  ').convert(json),
        );
        await ref.read(objectRepositoryProvider.notifier).loadObjects();
        setState(() {});
      } on Exception catch (e) {
        if (context.mounted) {
          displayInfoBar(
            context,
            builder: (context, close) => InfoBar(
              title: const Text('Đổi tên thất bại'),
              content: Text(e.toString()),
              severity: InfoBarSeverity.error,
              onClose: close,
            ),
          );
        }
      }
      return;
    }

    final newPath = isDir
        ? p.join(p.dirname(path), newName)
        : p.join(p.dirname(path), '$newName${p.extension(path)}');
    await (isDir
        ? Directory(path).rename(newPath)
        : File(path).rename(newPath));
    setState(() {});
  }

  Future<void> _onCopy(BuildContext context, String path) async {
    await ClipboardManager.write('copy:$path');
  }

  Future<void> _onCut(BuildContext context, String path) async {
    await ClipboardManager.write('cut:$path');
  }

  Future<void> _onPaste(BuildContext context, String targetPath) async {
    final clip = await ClipboardManager.read();
    if (clip == null || !clip.contains(':')) return;
    final mode = clip.split(':').first;
    final source = clip.substring(clip.indexOf(':') + 1);
    if (FileSystemEntity.typeSync(source) == FileSystemEntityType.notFound) return;

    final name = p.basename(source);
    final dest = p.join(targetPath, name);

    if (mode == 'copy') {
      await _copyRecursive(source, dest);
    } else if (mode == 'cut') {
      await FileSystemEntity.type(source) == FileSystemEntityType.directory
          ? Directory(source).rename(dest)
          : File(source).rename(dest);
    }
    setState(() {});
  }

  Future<void> _copyRecursive(String source, String dest) async {
    final type = await FileSystemEntity.type(source);
    if (type == FileSystemEntityType.directory) {
      await Directory(dest).create(recursive: true);
      await for (final entity in Directory(source).list(recursive: false)) {
        await _copyRecursive(entity.path, p.join(dest, p.basename(entity.path)));
      }
    } else {
      await File(source).copy(dest);
    }
  }

  Future<void> _onDelete(BuildContext context, String path) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => ContentDialog(
        title: const Text('Xác nhận xóa'),
        content: Text('Bạn có chắc muốn xóa "${p.basenameWithoutExtension(path)}"?'),
        actions: [
          Button(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Hủy'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Xóa'),
          ),
        ],
      ),
    );
    if (confirmed == true) {
      final type = await FileSystemEntity.type(path);
      if (type == FileSystemEntityType.directory) {
        await Directory(path).delete(recursive: true);
      } else {
        await File(path).delete();
      }
      setState(() {});
    }
  }

  Future<void> _onShowReferences(BuildContext context, String path) async {
    final project = ref.read(currentProjectProvider);
    if (project == null) return;

    String? objectId;
    String? objectName;
    if (_isInsideObjectRepository(path) && !FileSystemEntity.isDirectorySync(path)) {
      try {
        final file = File(path);
        final content = await file.readAsString();
        final json = jsonDecode(content) as Map<String, dynamic>;
        objectId = json['id'] as String?;
        objectName = json['name'] as String?;
      } on Exception {
        // Fall through to generic message.
      }
    }

    if (objectId == null || objectName == null) {
      if (!context.mounted) return;
      displayInfoBar(
        context,
        builder: (context, close) => InfoBar(
          title: const Text('Xem tham chiếu'),
          content: Text('Chưa có tham chiếu cho ${p.basename(path)}.'),
          severity: InfoBarSeverity.info,
          onClose: close,
        ),
      );
      return;
    }

    final usages = await findObjectUsages(project.path, objectId);
    if (!context.mounted) return;

    await showDialog(
      context: context,
      builder: (context) => ContentDialog(
        title: Text('Tham chiếu của "$objectName"'),
        content: SizedBox(
          width: 520,
          height: 320,
          child: usages.isEmpty
              ? const Center(child: Text('Object này chưa được dùng trong test case nào.'))
              : ListView.builder(
                  itemCount: usages.length,
                  itemBuilder: (context, index) {
                    final usage = usages[index];
                    return ListTile(
                      title: Text(usage.testCaseName),
                      subtitle: Text(
                        '${usage.listType} bước ${usage.stepIndex + 1} • ${usage.keywordId}',
                      ),
                      trailing: Text(
                        p.basename(usage.testCaseFilePath),
                        style: FluentTheme.of(context).typography.caption,
                      ),
                    );
                  },
                ),
        ),
        actions: [
          Button(
            onPressed: () => Navigator.pop(context),
            child: const Text('Đóng'),
          ),
        ],
      ),
    );
  }

  Future<void> _onOpenContainingFolder(BuildContext context, String path) async {
    final dir = FileSystemEntity.isDirectorySync(path) ? path : p.dirname(path);
    final uri = Uri.directory(dir);
    if (await canLaunchUrl(uri)) {
      await launchUrl(uri);
    } else {
      displayInfoBar(
        context,
        builder: (context, close) => InfoBar(
          title: const Text('Không thể mở thư mục'),
          content: Text(dir),
          severity: InfoBarSeverity.warning,
          onClose: close,
        ),
      );
    }
  }
}

enum _NewItemType {
  folder,
  testCase,
  testSuite,
  testObject,
  profile,
  keyword,
  dataFile,
  checkpoint,
  testListener,
}

class _SpecialFolder {
  const _SpecialFolder(
    this.name,
    this.folderIcon, {
    this.newItemType = _NewItemType.folder,
    this.newItemLabel = 'thư mục',
  });

  final String name;
  final IconData folderIcon;
  final _NewItemType newItemType;
  final String newItemLabel;

  static final _all = <_SpecialFolder>[
    _SpecialFolder('Profiles', Icons.tune_outlined,
        newItemType: _NewItemType.profile, newItemLabel: 'profile'),
    _SpecialFolder('TestCases', Icons.check_circle_outline,
        newItemType: _NewItemType.testCase, newItemLabel: 'test case'),
    _SpecialFolder('ObjectRepository', Icons.widgets_outlined,
        newItemType: _NewItemType.testObject, newItemLabel: 'object'),
    _SpecialFolder('TestSuites', Icons.layers_outlined,
        newItemType: _NewItemType.testSuite, newItemLabel: 'test suite'),
    _SpecialFolder('DataFiles', Icons.table_chart_outlined,
        newItemType: _NewItemType.dataFile, newItemLabel: 'file dữ liệu'),
    _SpecialFolder('Checkpoints', Icons.verified_outlined,
        newItemType: _NewItemType.checkpoint, newItemLabel: 'checkpoint'),
    _SpecialFolder('Keywords', Icons.extension_outlined,
        newItemType: _NewItemType.keyword, newItemLabel: 'keyword'),
    _SpecialFolder('TestListeners', Icons.hearing_outlined,
        newItemType: _NewItemType.testListener, newItemLabel: 'listener'),
    _SpecialFolder('Reports', Icons.assessment_outlined),
    _SpecialFolder('Include', Icons.folder_copy_outlined),
    _SpecialFolder('Plugins', Icons.account_tree_outlined),
  ];

  static _SpecialFolder? fromName(String name) {
    for (final special in _all) {
      if (special.name.toLowerCase() == name.toLowerCase()) return special;
    }
    return null;
  }
}

class _ContextMenuItem extends StatefulWidget {
  const _ContextMenuItem({
    required this.icon,
    required this.label,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;

  @override
  State<_ContextMenuItem> createState() => _ContextMenuItemState();
}

class _ContextMenuItemState extends State<_ContextMenuItem> {
  bool _hover = false;

  @override
  Widget build(BuildContext context) {
    return MouseRegion(
      onEnter: (_) => setState(() => _hover = true),
      onExit: (_) => setState(() => _hover = false),
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: widget.onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          color: _hover
              ? FluentTheme.of(context).accentColor.withOpacity(0.1)
              : null,
          child: Row(
            children: [
              Icon(widget.icon, size: 16),
              const SizedBox(width: 10),
              Text(widget.label, style: FluentTheme.of(context).typography.body!),
            ],
          ),
        ),
      ),
    );
  }
}

class _NewNamedItemDialog extends StatefulWidget {
  const _NewNamedItemDialog({required this.label});

  final String label;

  @override
  State<_NewNamedItemDialog> createState() => _NewNamedItemDialogState();
}

class _NewNamedItemDialogState extends State<_NewNamedItemDialog> {
  final _controller = TextEditingController();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ContentDialog(
      title: Text('Tạo ${widget.label}'),
      content: TextBox(
        controller: _controller,
        placeholder: 'Tên ${widget.label}',
        autofocus: true,
        maxLines: 1,
      ),
      actions: [
        Button(
          onPressed: () => Navigator.pop(context),
          child: const Text('Hủy'),
        ),
        FilledButton(
          onPressed: () => Navigator.pop(context, _controller.text.trim()),
          child: const Text('Tạo'),
        ),
      ],
    );
  }
}

class _RenameDialog extends StatefulWidget {
  const _RenameDialog({required this.initialName});

  final String initialName;

  @override
  State<_RenameDialog> createState() => _RenameDialogState();
}

class _RenameDialogState extends State<_RenameDialog> {
  late final TextEditingController _controller;

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController(text: widget.initialName);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ContentDialog(
      title: const Text('Đổi tên'),
      content: TextBox(
        controller: _controller,
        placeholder: 'Tên mới',
        autofocus: true,
        maxLines: 1,
      ),
      actions: [
        Button(
          onPressed: () => Navigator.pop(context),
          child: const Text('Hủy'),
        ),
        FilledButton(
          onPressed: () => Navigator.pop(context, _controller.text.trim()),
          child: const Text('Lưu'),
        ),
      ],
    );
  }
}

/// Minimal clipboard helper using a temp file so we do not depend on
/// a platform-specific clipboard package.
class ClipboardManager {
  static Future<String?> read() async {
    final temp = await getTemporaryDirectory();
    final file = File(p.join(temp.path, 'automation_studio_clipboard.txt'));
    if (!file.existsSync()) return null;
    return file.readAsString();
  }

  static Future<void> write(String value) async {
    final temp = await getTemporaryDirectory();
    final file = File(p.join(temp.path, 'automation_studio_clipboard.txt'));
    await file.writeAsString(value);
  }
}
