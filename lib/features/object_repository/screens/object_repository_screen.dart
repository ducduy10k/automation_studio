import 'dart:io';

import 'package:collection/collection.dart';
import 'package:fluent_ui/fluent_ui.dart';
import 'package:flutter/material.dart' show Icons;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:multi_split_view/multi_split_view.dart';
import 'package:path/path.dart' as p;

import '../../../app/providers/navigation_provider.dart';
import '../../project_manager/providers/project_provider.dart';
import '../models/test_object.dart';
import '../providers/object_editor_provider.dart';
import '../providers/object_repository_provider.dart';
import 'test_object_editor_screen.dart';

/// Object Repository explorer and editor.
///
/// Layout follows the Katalon-style model: a folder/object tree on the left and
/// a single-object editor in the main area.
class ObjectRepositoryScreen extends ConsumerStatefulWidget {
  const ObjectRepositoryScreen({super.key});

  @override
  ConsumerState<ObjectRepositoryScreen> createState() =>
      _ObjectRepositoryScreenState();
}

class _ObjectRepositoryScreenState extends ConsumerState<ObjectRepositoryScreen> {
  final _searchController = TextEditingController();
  final _treeController = MultiSplitViewController(
    areas: [
      Area(flex: 1, min: 220),
      Area(flex: 2, min: 420),
    ],
  );

  String _query = '';
  _TreeNode? _treeRoot;
  final _expandedFolders = <String>{};
  String? _selectedObjectId;
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void didUpdateWidget(covariant ObjectRepositoryScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    _load();
  }

  @override
  void dispose() {
    _searchController.dispose();
    _treeController.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    await ref.read(objectRepositoryProvider.notifier).loadObjects();
    await _loadTree();
  }

  Future<void> _loadTree() async {
    final project = ref.read(currentProjectProvider);
    final objectsDir = project == null
        ? ''
        : p.join(project.path, 'ObjectRepository');

    final root = _TreeNode(
      name: 'Object Repository',
      folderPath: '',
      isObject: false,
      expanded: true,
    );

    if (objectsDir.isNotEmpty && await Directory(objectsDir).exists()) {
      final objects = ref.read(objectRepositoryProvider);
      final objectByRelativePath = <String, TestObject>{};
      for (final object in objects) {
        objectByRelativePath[
          p.join(object.folderPath, '${object.name}.json')
        ] = object;
      }

      final entities = await Directory(objectsDir)
          .list(recursive: true, followLinks: false)
          .toList();
      entities.sort((a, b) => a.path.compareTo(b.path));

      for (final entity in entities) {
        final relative = p.relative(entity.path, from: objectsDir);
        if (entity is Directory) {
          _ensureFolderNode(root, relative);
        } else if (entity is File && relative.endsWith('.json')) {
          final parentPath = p.dirname(relative);
          final folderPath = parentPath == '.' ? '' : parentPath;
          final name = p.basenameWithoutExtension(relative);
          _ensureFolderNode(root, folderPath);
          final parent = _findFolderNode(root, folderPath);
          if (parent != null) {
            parent.children.add(
              _TreeNode(
                name: name,
                folderPath: folderPath,
                isObject: true,
                object: objectByRelativePath[relative],
              ),
            );
          }
        }
      }
    }

    _sortTree(root);
    _applyExpandedState(root);

    if (mounted) {
      setState(() {
        _treeRoot = root;
        _isLoading = false;
        if (_selectedObjectId != null) {
          final stillExists = _findObjectNode(root, _selectedObjectId!) != null;
          if (!stillExists) _selectedObjectId = null;
        }
      });
    }
  }

  void _ensureFolderNode(_TreeNode root, String folderPath) {
    if (folderPath.isEmpty) return;
    final parts = p.split(folderPath);
    var current = root;
    var accumulated = '';
    for (final part in parts) {
      accumulated = accumulated.isEmpty ? part : p.join(accumulated, part);
      final existing = current.children.firstWhereOrNull(
        (c) => !c.isObject && c.folderPath == accumulated,
      );
      if (existing != null) {
        current = existing;
      } else {
        final node = _TreeNode(
          name: part,
          folderPath: accumulated,
          isObject: false,
          expanded: _expandedFolders.contains(accumulated),
        );
        current.children.add(node);
        current = node;
      }
    }
  }

  _TreeNode? _findFolderNode(_TreeNode root, String folderPath) {
    if (folderPath.isEmpty) return root;
    return root.children.firstWhereOrNull(
      (c) => !c.isObject && c.folderPath == folderPath,
    );
  }

  _TreeNode? _findObjectNode(_TreeNode node, String objectId) {
    if (node.isObject && node.object?.id == objectId) return node;
    for (final child in node.children) {
      final found = _findObjectNode(child, objectId);
      if (found != null) return found;
    }
    return null;
  }

  void _sortTree(_TreeNode node) {
    node.children.sort((a, b) {
      if (a.isObject != b.isObject) return a.isObject ? 1 : -1;
      return a.name.toLowerCase().compareTo(b.name.toLowerCase());
    });
    for (final child in node.children) {
      if (!child.isObject) _sortTree(child);
    }
  }

  void _applyExpandedState(_TreeNode node) {
    if (!node.isObject) {
      node.expanded = node.folderPath.isEmpty || _expandedFolders.contains(node.folderPath);
      for (final child in node.children) {
        _applyExpandedState(child);
      }
    }
  }

  _TreeNode? _filterNode(_TreeNode node) {
    if (node.isObject) {
      final object = node.object;
      if (_query.isEmpty) return node;
      if (object == null) return null;
      final matches = object.name.toLowerCase().contains(_query) ||
          object.locators.any(
            (l) =>
                l.strategy.toLowerCase().contains(_query) ||
                l.value.toLowerCase().contains(_query),
          );
      return matches ? node : null;
    }

    final filteredChildren = <_TreeNode>[];
    for (final child in node.children) {
      final filtered = _filterNode(child);
      if (filtered != null) filteredChildren.add(filtered);
    }

    if (_query.isEmpty) {
      return _TreeNode(
        name: node.name,
        folderPath: node.folderPath,
        isObject: false,
        expanded: node.expanded,
        children: filteredChildren,
      );
    }

    if (filteredChildren.isNotEmpty ||
        node.name.toLowerCase().contains(_query)) {
      return _TreeNode(
        name: node.name,
        folderPath: node.folderPath,
        isObject: false,
        expanded: true,
        children: filteredChildren,
      );
    }
    return null;
  }

  Future<void> _selectObject(TestObject object) async {
    await _maybeSaveCurrent();
    if (mounted) {
      setState(() => _selectedObjectId = object.id);
    }
  }

  Future<void> _maybeSaveCurrent() async {
    if (_selectedObjectId == null) return;
    final project = ref.read(currentProjectProvider);
    if (project == null) return;
    final object = ref
        .read(objectRepositoryProvider)
        .firstWhereOrNull((o) => o.id == _selectedObjectId);
    if (object == null) return;

    final filePath = p.join(
      project.path,
      'ObjectRepository',
      object.folderPath,
      '${object.name}.json',
    );
    final state = ref.read(objectEditorProvider(filePath)).valueOrNull;
    if (state?.isDirty == true) {
      await ref.read(objectEditorProvider(filePath).notifier).save();
    }
  }

  void _toggleFolder(_TreeNode node) {
    if (node.isObject) return;
    setState(() {
      node.expanded = !node.expanded;
      if (node.expanded) {
        _expandedFolders.add(node.folderPath);
      } else {
        _expandedFolders.remove(node.folderPath);
      }
    });
  }

  TestObject? get _selectedObject {
    if (_selectedObjectId == null || _treeRoot == null) return null;
    final node = _findObjectNode(_treeRoot!, _selectedObjectId!);
    return node?.object;
  }

  @override
  Widget build(BuildContext context) {
    ref.listen(selectedPaneIndexProvider, (previous, next) {
      if (next == 4) _load();
    });

    final project = ref.watch(currentProjectProvider);
    final theme = FluentTheme.of(context);

    return ScaffoldPage(
      header: PageHeader(
        title: const Text('Kho đối tượng'),
        commandBar: CommandBar(
          primaryItems: [
            CommandBarButton(
              icon: const Icon(Icons.add_outlined),
              label: const Text('Đối tượng mới'),
              onPressed: project == null
                  ? null
                  : () => _showObjectEditor(context, folderPath: ''),
            ),
            CommandBarButton(
              icon: const Icon(Icons.create_new_folder_outlined),
              label: const Text('Thư mục mới'),
              onPressed:
                  project == null ? null : () => _createFolder(context, ''),
            ),
            CommandBarButton(
              icon: const Icon(Icons.refresh_outlined),
              label: const Text('Làm mới'),
              onPressed: project == null ? null : _load,
            ),
          ],
        ),
      ),
      content: project == null
          ? const Center(child: Text('Mở một dự án để quản lý đối tượng'))
          : _isLoading || _treeRoot == null
              ? const Center(child: ProgressRing())
              : Padding(
                  padding: const EdgeInsets.all(8),
                  child: MultiSplitView(
                    controller: _treeController,
                    axis: Axis.horizontal,
                    builder: (context, area) {
                      if (area.index == 0) return _buildTreePanel(theme);
                      return _buildEditorPanel(theme);
                    },
                  ),
                ),
    );
  }

  Widget _buildTreePanel(FluentThemeData theme) {
    final displayRoot = _query.isEmpty ? _treeRoot! : _filterNode(_treeRoot!);
    return DecoratedBox(
      decoration: BoxDecoration(
        color: theme.brightness == Brightness.light
            ? const Color(0xFFFFFFFF)
            : const Color(0xFF1E293B),
        border: Border.all(
          color: theme.brightness == Brightness.light
              ? const Color(0xFFE2E8F0)
              : const Color(0xFF334155),
        ),
        borderRadius: BorderRadius.circular(4),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.all(8),
            child: TextBox(
              controller: _searchController,
              placeholder: 'Tìm đối tượng hoặc locator...',
              prefix: const Padding(
                padding: EdgeInsets.all(8),
                child: Icon(Icons.search, size: 16),
              ),
              onChanged: (value) => setState(
                () => _query = value.trim().toLowerCase(),
              ),
            ),
          ),
          const Divider(),
          Expanded(
            child: displayRoot == null
                ? const Center(child: Text('Không tìm thấy kết quả'))
                : ListView.builder(
                    itemCount: displayRoot.children.length,
                    itemBuilder: (context, index) => _TreeNodeWidget(
                      node: displayRoot.children[index],
                      depth: 0,
                      selectedObjectId: _selectedObjectId,
                      onSelectObject: _selectObject,
                      onToggleFolder: _toggleFolder,
                      onAction: _onNodeAction,
                    ),
                  ),
          ),
        ],
      ),
    );
  }

  Widget _buildEditorPanel(FluentThemeData theme) {
    final object = _selectedObject;
    if (object == null) {
      return DecoratedBox(
        decoration: BoxDecoration(
          color: theme.brightness == Brightness.light
              ? const Color(0xFFFFFFFF)
              : const Color(0xFF1E293B),
          border: Border.all(
            color: theme.brightness == Brightness.light
                ? const Color(0xFFE2E8F0)
                : const Color(0xFF334155),
          ),
          borderRadius: BorderRadius.circular(4),
        ),
        child: const Center(
          child: Text('Chọn một đối tượng để chỉnh sửa'),
        ),
      );
    }

    return DecoratedBox(
      decoration: BoxDecoration(
        color: theme.brightness == Brightness.light
            ? const Color(0xFFFFFFFF)
            : const Color(0xFF1E293B),
        border: Border.all(
          color: theme.brightness == Brightness.light
              ? const Color(0xFFE2E8F0)
              : const Color(0xFF334155),
        ),
        borderRadius: BorderRadius.circular(4),
      ),
      child: _ObjectEditorPanel(object: object),
    );
  }

  Future<void> _onNodeAction(_TreeNode node, _NodeAction action) async {
    switch (action) {
      case _NodeAction.newObject:
        await _showObjectEditor(context, folderPath: node.folderPath);
      case _NodeAction.newFolder:
        await _createFolder(context, node.folderPath);
      case _NodeAction.rename:
        if (node.isObject && node.object != null) {
          await _renameObject(context, node.object!);
        } else {
          await _renameFolder(context, node.folderPath);
        }
      case _NodeAction.move:
        if (node.isObject && node.object != null) {
          await _moveObject(context, node.object!);
        }
      case _NodeAction.delete:
        if (node.isObject && node.object != null) {
          await _confirmDelete(context, node.object!);
        } else {
          await _confirmDeleteFolder(node.folderPath);
        }
      case _NodeAction.open:
        if (node.isObject && node.object != null) {
          await _selectObject(node.object!);
        }
    }
  }

  Future<void> _showObjectEditor(
    BuildContext context, {
    required String folderPath,
  }) async {
    final result = await showDialog<TestObject>(
      context: context,
      builder: (context) => _ObjectEditorDialog(folderPath: folderPath),
    );
    if (result != null) {
      await ref.read(objectRepositoryProvider.notifier).saveObject(result);
      await _load();
      if (mounted) setState(() => _selectedObjectId = result.id);
    }
  }

  Future<void> _createFolder(BuildContext context, String parentPath) async {
    final name = await showDialog<String>(
      context: context,
      builder: (context) => const _NewFolderDialog(),
    );
    if (name == null || name.trim().isEmpty) return;
    final folderPath = parentPath.isEmpty ? name.trim() : p.join(parentPath, name.trim());
    await ref.read(objectRepositoryProvider.notifier).createFolder(folderPath);
    _expandedFolders.add(parentPath);
    await _load();
  }

  Future<void> _renameObject(BuildContext context, TestObject object) async {
    final newName = await showDialog<String>(
      context: context,
      builder: (context) => _RenameObjectDialog(currentName: object.name),
    );
    if (newName == null || newName.trim().isEmpty) return;
    final trimmed = newName.trim();
    if (trimmed == object.name) return;
    await ref
        .read(objectRepositoryProvider.notifier)
        .saveObject(object.copyWith(name: trimmed));
    await _load();
  }

  Future<void> _renameFolder(BuildContext context, String folderPath) async {
    final parts = p.split(folderPath);
    final currentName = parts.isEmpty ? '' : parts.last;
    final newName = await showDialog<String>(
      context: context,
      builder: (context) => _RenameFolderDialog(currentName: currentName),
    );
    if (newName == null || newName.trim().isEmpty) return;
    final trimmed = newName.trim();
    if (trimmed == currentName) return;

    final project = ref.read(currentProjectProvider);
    if (project == null) return;
    final oldPath = p.join(project.path, 'ObjectRepository', folderPath);
    final newParts = [...parts];
    newParts[parts.length - 1] = trimmed;
    final newFolderPath = p.joinAll(newParts);
    final newPath = p.join(project.path, 'ObjectRepository', newFolderPath);

    final oldDir = Directory(oldPath);
    if (await oldDir.exists()) {
      await oldDir.rename(newPath);
    }
    await _load();
  }

  Future<void> _moveObject(BuildContext context, TestObject object) async {
    final folders = _collectFolderPaths(_treeRoot!);
    final target = await showDialog<String>(
      context: context,
      builder: (context) => _MoveObjectDialog(
        currentFolder: object.folderPath,
        folders: folders,
      ),
    );
    if (target == null) return;
    if (target == object.folderPath) return;
    await ref
        .read(objectRepositoryProvider.notifier)
        .moveObject(object.id, target);
    await _load();
  }

  List<String> _collectFolderPaths(_TreeNode node) {
    final paths = <String>[];
    if (!node.isObject) {
      if (node.folderPath.isNotEmpty) paths.add(node.folderPath);
      for (final child in node.children) {
        paths.addAll(_collectFolderPaths(child));
      }
    }
    return paths..sort();
  }

  Future<void> _confirmDelete(BuildContext context, TestObject object) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => ContentDialog(
        title: const Text('Xóa đối tượng'),
        content: Text('Xóa đối tượng "${object.name}"?'),
        actions: [
          Button(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Hủy'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('Xóa'),
          ),
        ],
      ),
    );
    if (confirmed == true) {
      if (_selectedObjectId == object.id) {
        setState(() => _selectedObjectId = null);
      }
      await ref.read(objectRepositoryProvider.notifier).deleteObject(object.id);
      await _load();
    }
  }

  Future<void> _confirmDeleteFolder(String folderPath) async {
    final project = ref.read(currentProjectProvider);
    if (project == null) return;
    final dirPath = p.join(project.path, 'ObjectRepository', folderPath);
    final dir = Directory(dirPath);
    final hasChildren = await dir.exists() &&
        await dir.list().any((_) => true).catchError((_) => false);
    if (!mounted) return;

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => ContentDialog(
        title: const Text('Xóa thư mục'),
        content: Text(
          hasChildren
              ? 'Thư mục "${p.basename(folderPath)}" không rỗng. Xóa toàn bộ nội dung?'
              : 'Xóa thư mục "${p.basename(folderPath)}"?',
        ),
        actions: [
          Button(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Hủy'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('Xóa'),
          ),
        ],
      ),
    );
    if (confirmed == true) {
      if (await dir.exists()) {
        await dir.delete(recursive: true);
      }
      setState(() => _selectedObjectId = null);
      await _load();
    }
  }
}

enum _NodeAction {
  newObject,
  newFolder,
  rename,
  move,
  delete,
  open,
}

class _TreeNode {
  _TreeNode({
    required this.name,
    this.folderPath = '',
    this.isObject = false,
    this.object,
    List<_TreeNode>? children,
    this.expanded = false,
  }) : children = children ?? [];

  final String name;
  final String folderPath;
  final bool isObject;
  final TestObject? object;
  final List<_TreeNode> children;
  bool expanded;
}

class _TreeNodeWidget extends StatefulWidget {
  const _TreeNodeWidget({
    required this.node,
    required this.depth,
    this.selectedObjectId,
    required this.onSelectObject,
    required this.onToggleFolder,
    required this.onAction,
  });

  final _TreeNode node;
  final int depth;
  final String? selectedObjectId;
  final void Function(TestObject) onSelectObject;
  final void Function(_TreeNode) onToggleFolder;
  final void Function(_TreeNode, _NodeAction) onAction;

  @override
  State<_TreeNodeWidget> createState() => _TreeNodeWidgetState();
}

class _TreeNodeWidgetState extends State<_TreeNodeWidget> {
  final _flyoutController = FlyoutController();

  @override
  void dispose() {
    _flyoutController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = FluentTheme.of(context);
    final isSelected =
        widget.node.isObject && widget.node.object?.id == widget.selectedObjectId;

    final row = ColoredBox(
      color: isSelected
          ? theme.accentColor.withValues(alpha: 0.15)
          : Colors.transparent,
      child: GestureDetector(
        onTap: () {
          if (widget.node.isObject) {
            final object = widget.node.object;
            if (object != null) widget.onSelectObject(object);
          } else {
            widget.onToggleFolder(widget.node);
          }
        },
        onSecondaryTapUp: (_) => _showContextMenu(),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
          child: Row(
            children: [
              SizedBox(width: widget.depth * 16),
              _buildExpandIcon(theme),
              const SizedBox(width: 6),
              Icon(
                widget.node.isObject
                    ? _typeIcon(widget.node.object?.type ?? TestObjectType.web)
                    : Icons.folder_outlined,
                size: 18,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  widget.node.name,
                  overflow: TextOverflow.ellipsis,
                  style: theme.typography.body!.copyWith(
                    color: isSelected ? theme.accentColor : null,
                    fontWeight: isSelected ? FontWeight.w600 : null,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );

    final children = <Widget>[];
    if (widget.node.expanded && !widget.node.isObject) {
      for (var i = 0; i < widget.node.children.length; i++) {
        children.add(
          _TreeNodeWidget(
            node: widget.node.children[i],
            depth: widget.depth + 1,
            selectedObjectId: widget.selectedObjectId,
            onSelectObject: widget.onSelectObject,
            onToggleFolder: widget.onToggleFolder,
            onAction: widget.onAction,
          ),
        );
      }
    }

    return FlyoutTarget(
      controller: _flyoutController,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          row,
          ...children,
        ],
      ),
    );
  }

  Widget _buildExpandIcon(FluentThemeData theme) {
    if (widget.node.isObject || widget.node.children.isEmpty) {
      return const SizedBox(width: 20);
    }
    return GestureDetector(
      onTap: () => widget.onToggleFolder(widget.node),
      child: Icon(
        widget.node.expanded ? Icons.expand_more : Icons.chevron_right,
        size: 18,
        color: theme.inactiveColor,
      ),
    );
  }

  void _showContextMenu() {
    _flyoutController.showFlyout(
      builder: (context) => MenuFlyout(items: _buildMenuItems(context)),
    );
  }

  List<MenuFlyoutItemBase> _buildMenuItems(BuildContext context) {
    if (widget.node.isObject) {
      return [
        MenuFlyoutItem(
          leading: const Icon(Icons.open_in_new, size: 14),
          text: const Text('Mở'),
          onPressed: () {
            Navigator.pop(context);
            widget.onAction(widget.node, _NodeAction.open);
          },
        ),
        const MenuFlyoutSeparator(),
        MenuFlyoutItem(
          leading: const Icon(Icons.edit, size: 14),
          text: const Text('Đổi tên'),
          onPressed: () {
            Navigator.pop(context);
            widget.onAction(widget.node, _NodeAction.rename);
          },
        ),
        MenuFlyoutItem(
          leading: const Icon(Icons.drive_file_move_outline, size: 14),
          text: const Text('Di chuyển'),
          onPressed: () {
            Navigator.pop(context);
            widget.onAction(widget.node, _NodeAction.move);
          },
        ),
        const MenuFlyoutSeparator(),
        MenuFlyoutItem(
          leading: const Icon(Icons.delete_outline, size: 14),
          text: const Text('Xóa'),
          onPressed: () {
            Navigator.pop(context);
            widget.onAction(widget.node, _NodeAction.delete);
          },
        ),
      ];
    }

    return [
      MenuFlyoutItem(
        leading: const Icon(Icons.add, size: 14),
        text: const Text('Đối tượng mới'),
        onPressed: () {
          Navigator.pop(context);
          widget.onAction(widget.node, _NodeAction.newObject);
        },
      ),
      MenuFlyoutItem(
        leading: const Icon(Icons.create_new_folder_outlined, size: 14),
        text: const Text('Thư mục mới'),
        onPressed: () {
          Navigator.pop(context);
          widget.onAction(widget.node, _NodeAction.newFolder);
        },
      ),
      const MenuFlyoutSeparator(),
      MenuFlyoutItem(
        leading: const Icon(Icons.edit, size: 14),
        text: const Text('Đổi tên'),
        onPressed: () {
          Navigator.pop(context);
          widget.onAction(widget.node, _NodeAction.rename);
        },
      ),
      MenuFlyoutItem(
        leading: const Icon(Icons.delete_outline, size: 14),
        text: const Text('Xóa'),
        onPressed: () {
          Navigator.pop(context);
          widget.onAction(widget.node, _NodeAction.delete);
        },
      ),
    ];
  }
}

IconData _typeIcon(TestObjectType type) {
  switch (type) {
    case TestObjectType.web:
      return Icons.language_outlined;
    case TestObjectType.mobile:
      return Icons.phone_android_outlined;
    case TestObjectType.desktop:
      return Icons.desktop_windows_outlined;
    case TestObjectType.api:
      return Icons.api_outlined;
  }
}

class _ObjectEditorPanel extends ConsumerWidget {
  const _ObjectEditorPanel({required this.object});

  final TestObject object;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final project = ref.watch(currentProjectProvider);
    if (project == null) return const SizedBox.shrink();
    final filePath = p.join(
      project.path,
      'ObjectRepository',
      object.folderPath,
      '${object.name}.json',
    );
    final asyncState = ref.watch(objectEditorProvider(filePath));
    return asyncState.when(
      data: (state) => TestObjectEditorBody(filePath: filePath, state: state),
      loading: () => const Center(child: ProgressRing()),
      error: (error, _) => Center(child: Text('Lỗi: $error')),
    );
  }
}

class _ObjectEditorDialog extends StatefulWidget {
  const _ObjectEditorDialog({required this.folderPath});

  final String folderPath;

  @override
  State<_ObjectEditorDialog> createState() => _ObjectEditorDialogState();
}

class _ObjectEditorDialogState extends State<_ObjectEditorDialog> {
  final _nameController = TextEditingController();
  final _folderController = TextEditingController();
  final _descController = TextEditingController();
  var _type = TestObjectType.web;
  final _locatorFields = <_LocatorField>[];

  @override
  void initState() {
    super.initState();
    _folderController.text = widget.folderPath;
    _locatorFields.add(_LocatorField.empty());
  }

  @override
  void dispose() {
    _nameController.dispose();
    _folderController.dispose();
    _descController.dispose();
    for (final field in _locatorFields) {
      field.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ContentDialog(
      title: const Text('Đối tượng mới'),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            InfoLabel(
              label: 'Tên',
              child: TextBox(
                controller: _nameController,
                placeholder: 'Tên đối tượng',
                maxLines: 1,
                autofocus: true,
              ),
            ),
            const SizedBox(height: 12),
            InfoLabel(
              label: 'Loại',
              child: ComboBox<TestObjectType>(
                value: _type,
                items: TestObjectType.values.map((type) {
                  return ComboBoxItem(
                    value: type,
                    child: Text(type.name),
                  );
                }).toList(),
                onChanged: (value) {
                  if (value != null) setState(() => _type = value);
                },
              ),
            ),
            const SizedBox(height: 12),
            InfoLabel(
              label: 'Thư mục',
              child: TextBox(
                controller: _folderController,
                placeholder: 'VD: Web/Login',
                maxLines: 1,
              ),
            ),
            const SizedBox(height: 12),
            InfoLabel(
              label: 'Mô tả',
              child: TextBox(
                controller: _descController,
                placeholder: 'Mô tả tùy chọn',
              ),
            ),
            const SizedBox(height: 16),
            Text('Bộ định vị', style: FluentTheme.of(context).typography.bodyStrong!),
            const SizedBox(height: 8),
            ..._locatorFields.asMap().entries.map(
                  (entry) => _buildLocatorRow(entry.key, entry.value),
                ),
            const SizedBox(height: 8),
            Button(
              onPressed: _addLocator,
              child: const Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.add, size: 16),
                  SizedBox(width: 6),
                  Text('Thêm bộ định vị'),
                ],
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
        FilledButton(
          onPressed: _submit,
          child: const Text('Lưu'),
        ),
      ],
    );
  }

  Widget _buildLocatorRow(int index, _LocatorField field) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        children: [
          Expanded(
            flex: 2,
            child: TextBox(
              controller: field.strategyController,
              placeholder: 'Chiến lược',
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            flex: 4,
            child: TextBox(
              controller: field.valueController,
              placeholder: 'Giá trị',
            ),
          ),
          const SizedBox(width: 8),
          SizedBox(
            width: 70,
            child: TextBox(
              controller: field.priorityController,
              placeholder: 'Ưu tiên',
            ),
          ),
          IconButton(
            icon: const Icon(Icons.delete_outline, size: 16),
            onPressed: () {
              setState(() {
                _locatorFields[index].dispose();
                _locatorFields.removeAt(index);
              });
            },
          ),
        ],
      ),
    );
  }

  void _addLocator() {
    setState(() => _locatorFields.add(_LocatorField.empty()));
  }

  List<LocatorEntry> _buildLocators() {
    return _locatorFields.map((field) {
      return LocatorEntry(
        strategy: field.strategyController.text.trim(),
        value: field.valueController.text.trim(),
        priority: int.tryParse(field.priorityController.text.trim()) ?? 0,
      );
    }).toList();
  }

  void _submit() {
    final name = _nameController.text.trim();
    if (name.isEmpty) return;
    final object = TestObject.create(
      name: name,
      type: _type,
      folderPath: _folderController.text.trim(),
      locators: _buildLocators(),
      description: _descController.text.trim(),
    );
    Navigator.pop(context, object);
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
      title: const Text('Thư mục mới'),
      content: TextBox(
        controller: _controller,
        placeholder: 'Tên thư mục',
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

class _RenameObjectDialog extends StatefulWidget {
  const _RenameObjectDialog({required this.currentName});

  final String currentName;

  @override
  State<_RenameObjectDialog> createState() => _RenameObjectDialogState();
}

class _RenameObjectDialogState extends State<_RenameObjectDialog> {
  late final _controller = TextEditingController(text: widget.currentName);

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ContentDialog(
      title: const Text('Đổi tên đối tượng'),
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

class _RenameFolderDialog extends StatefulWidget {
  const _RenameFolderDialog({required this.currentName});

  final String currentName;

  @override
  State<_RenameFolderDialog> createState() => _RenameFolderDialogState();
}

class _RenameFolderDialogState extends State<_RenameFolderDialog> {
  late final _controller = TextEditingController(text: widget.currentName);

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ContentDialog(
      title: const Text('Đổi tên thư mục'),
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

class _MoveObjectDialog extends StatelessWidget {
  const _MoveObjectDialog({
    required this.currentFolder,
    required this.folders,
  });

  final String currentFolder;
  final List<String> folders;

  @override
  Widget build(BuildContext context) {
    final items = [
      const ComboBoxItem<String>(value: '', child: Text('Object Repository')),
      ...folders.map((f) => ComboBoxItem<String>(value: f, child: Text(f))),
    ];
    var selected = currentFolder;

    return ContentDialog(
      title: const Text('Di chuyển đối tượng'),
      content: StatefulBuilder(
        builder: (context, setState) {
          return ComboBox<String>(
            value: selected.isEmpty ? '' : selected,
            items: items,
            onChanged: (value) {
              if (value != null) setState(() => selected = value);
            },
          );
        },
      ),
      actions: [
        Button(
          onPressed: () => Navigator.pop(context),
          child: const Text('Hủy'),
        ),
        FilledButton(
          onPressed: () => Navigator.pop(context, selected),
          child: const Text('Di chuyển'),
        ),
      ],
    );
  }
}

class _LocatorField {
  _LocatorField({
    required this.strategyController,
    required this.valueController,
    required this.priorityController,
  });

  factory _LocatorField.empty() {
    return _LocatorField(
      strategyController: TextEditingController(text: 'cssSelector'),
      valueController: TextEditingController(),
      priorityController: TextEditingController(text: '0'),
    );
  }

  final TextEditingController strategyController;
  final TextEditingController valueController;
  final TextEditingController priorityController;

  void dispose() {
    strategyController.dispose();
    valueController.dispose();
    priorityController.dispose();
  }
}
