import 'package:fluent_ui/fluent_ui.dart';
import 'package:flutter/material.dart' show Icons;
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/test_object.dart';
import '../providers/object_repository_provider.dart';

/// Result returned from the object selector.
typedef ObjectSelectorResult = ({String? objectId, bool cleared});

/// Dialog for choosing a Test Object from the repository.
///
/// Supports:
/// - Hierarchical tree by repository folder.
/// - Text filter across object names and locators.
/// - Optional [filterType] to show only web/mobile/desktop/api objects.
/// - Optional [keywordCategory] that is mapped to a [TestObjectType].
class ObjectSelectorDialog extends ConsumerStatefulWidget {
  const ObjectSelectorDialog({
    super.key,
    this.selectedId,
    this.filterType,
    this.keywordCategory,
  });

  final String? selectedId;
  final TestObjectType? filterType;
  final String? keywordCategory;

  @override
  ConsumerState<ObjectSelectorDialog> createState() => _ObjectSelectorDialogState();
}

class _ObjectSelectorDialogState extends ConsumerState<ObjectSelectorDialog> {
  String? _selectedId;
  String _filter = '';

  @override
  void initState() {
    super.initState();
    _selectedId = widget.selectedId;
    ref.read(objectRepositoryProvider.notifier).loadObjects();
  }

  TestObjectType? get _effectiveFilterType {
    if (widget.filterType != null) return widget.filterType;
    return _typeForKeywordCategory(widget.keywordCategory);
  }

  @override
  Widget build(BuildContext context) {
    final objects = ref.watch(objectRepositoryProvider);
    final filterType = _effectiveFilterType;

    final visibleObjects = objects.where((o) {
      if (filterType != null && o.type != filterType) return false;
      if (_filter.isEmpty) return true;
      final query = _filter.toLowerCase();
      return o.name.toLowerCase().contains(query) ||
          (o.primaryLocator?.value.toLowerCase().contains(query) ?? false);
    }).toList();

    final treeRoots = _buildTree(visibleObjects);

    return ContentDialog(
      title: const Text('Select Object from Repository'),
      content: SizedBox(
        width: 520,
        height: 460,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            TextBox(
              placeholder: 'Search objects',
              prefix: const Icon(Icons.search, size: 14),
              onChanged: (value) => setState(() => _filter = value),
            ),
            const SizedBox(height: 8),
            if (filterType != null)
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Text(
                  'Showing ${filterType.name} objects',
                  style: FluentTheme.of(context).typography.caption,
                ),
              ),
            Expanded(
              child: visibleObjects.isEmpty
                  ? Center(
                      child: Text(
                        filterType != null
                            ? 'No ${filterType.name} objects found.\nCreate one in Object Repository first.'
                            : 'No objects found.\nCreate one in Object Repository first.',
                        textAlign: TextAlign.center,
                      ),
                    )
                  : ListView.builder(
                      itemCount: treeRoots.length,
                      itemBuilder: (context, index) {
                        return _TreeNodeItem(
                          node: treeRoots[index],
                          selectedId: _selectedId,
                          onSelect: (id) => setState(() => _selectedId = id),
                          depth: 0,
                        );
                      },
                    ),
            ),
          ],
        ),
      ),
      actions: [
        Button(
          onPressed: () => Navigator.pop(context, null),
          child: const Text('Cancel'),
        ),
        Button(
          onPressed: () async {
            await ref.read(objectRepositoryProvider.notifier).loadObjects();
          },
          child: const Text('Refresh'),
        ),
        Button(
          onPressed: () => Navigator.pop(
            context,
            (objectId: null, cleared: true),
          ),
          child: const Text('Clear object'),
        ),
        FilledButton(
          onPressed: () => Navigator.pop(
            context,
            (objectId: _selectedId, cleared: false),
          ),
          child: const Text('Select'),
        ),
      ],
    );
  }

  static TestObjectType? _typeForKeywordCategory(String? category) {
    if (category == null) return null;
    switch (category.toLowerCase()) {
      case 'webui':
        return TestObjectType.web;
      case 'mobile':
        return TestObjectType.mobile;
      case 'desktop':
        return TestObjectType.desktop;
      case 'api':
        return TestObjectType.api;
    }
    return null;
  }

  List<_TreeNode> _buildTree(List<TestObject> objects) {
    final root = _TreeNode(label: 'Object Repository', path: '');
    for (final object in objects) {
      final segments = object.folderPath.isEmpty
          ? <String>[]
          : object.folderPath.split('/').where((s) => s.isNotEmpty).toList();
      var current = root;
      for (final segment in segments) {
        current = current.childFolder(segment);
      }
      current.objects.add(object);
    }
    _sortTree(root);
    // Objects created without a folder live at the root and must still be shown.
    if (root.objects.isNotEmpty) {
      return [root, ...root.children];
    }
    return root.children;
  }

  static void _sortTree(_TreeNode node) {
    node.children.sort(_compareNodes);
    for (final child in node.children) {
      _sortTree(child);
    }
  }

  static int _compareNodes(_TreeNode a, _TreeNode b) {
    if (a.isFolder && !b.isFolder) return -1;
    if (!a.isFolder && b.isFolder) return 1;
    return a.label.toLowerCase().compareTo(b.label.toLowerCase());
  }
}

class _TreeNode {
  _TreeNode({required this.label, required this.path});

  final String label;
  final String path;
  final List<_TreeNode> children = [];
  final List<TestObject> objects = [];

  bool get isFolder => children.isNotEmpty || objects.isEmpty;

  _TreeNode childFolder(String label) {
    final existing = children.cast<_TreeNode?>().firstWhere(
          (c) => c!.label == label,
          orElse: () => null,
        );
    if (existing != null) return existing;
    final child = _TreeNode(
      label: label,
      path: path.isEmpty ? label : '$path/$label',
    );
    children.add(child);
    return child;
  }
}

class _TreeNodeItem extends StatelessWidget {
  const _TreeNodeItem({
    required this.node,
    required this.selectedId,
    required this.onSelect,
    required this.depth,
  });

  final _TreeNode node;
  final String? selectedId;
  final ValueChanged<String> onSelect;
  final int depth;

  @override
  Widget build(BuildContext context) {
    final theme = FluentTheme.of(context);
    final indent = depth * 16.0;

    if (!node.isFolder) {
      // Should only happen for a node with objects and no children.
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: node.objects.map((o) => _ObjectTile(
          object: o,
          selected: o.id == selectedId,
          onSelect: onSelect,
          indent: indent,
        )).toList(),
      );
    }

    return Expander(
      initiallyExpanded: true,
      header: Padding(
        padding: EdgeInsets.only(left: indent),
        child: Row(
          children: [
            Icon(Icons.folder, size: 16, color: theme.accentColor),
            const SizedBox(width: 8),
            Text(node.label),
          ],
        ),
      ),
      content: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          ...node.children.map((child) => _TreeNodeItem(
            node: child,
            selectedId: selectedId,
            onSelect: onSelect,
            depth: depth + 1,
          )),
          ...node.objects.map((o) => _ObjectTile(
            object: o,
            selected: o.id == selectedId,
            onSelect: onSelect,
            indent: indent + 16,
          )),
        ],
      ),
    );
  }
}

class _ObjectTile extends StatelessWidget {
  const _ObjectTile({
    required this.object,
    required this.selected,
    required this.onSelect,
    required this.indent,
  });

  final TestObject object;
  final bool selected;
  final ValueChanged<String> onSelect;
  final double indent;

  @override
  Widget build(BuildContext context) {
    final theme = FluentTheme.of(context);
    return ListTile.selectable(
      selected: selected,
      title: Padding(
        padding: EdgeInsets.only(left: indent),
        child: Row(
          children: [
            Icon(
              Icons.account_tree,
              size: 16,
              color: selected ? theme.accentColor : null,
            ),
            const SizedBox(width: 8),
            Expanded(child: Text(object.name)),
          ],
        ),
      ),
      subtitle: Padding(
        padding: EdgeInsets.only(left: indent + 24),
        child: Text(
          '${object.type.name} • ${object.primaryLocator?.strategy ?? 'no locator'}',
        ),
      ),
      onPressed: () => onSelect(object.id),
    );
  }
}
