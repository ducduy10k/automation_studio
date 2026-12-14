import 'dart:convert';
import 'dart:io';

import 'package:collection/collection.dart';
import 'package:file_picker/file_picker.dart';
import 'package:fluent_ui/fluent_ui.dart';
import 'package:flutter/material.dart' show Icons;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:multi_split_view/multi_split_view.dart';
import 'package:path/path.dart' as p;

import '../../../app/providers/navigation_provider.dart';
import '../../project_manager/providers/project_provider.dart';
import '../models/execution_profile.dart';
import '../providers/default_profile_provider.dart';
import '../providers/execution_profile_provider.dart';

/// Execution Profile explorer and editor for global variables.
///
/// Layout: list of profiles on the left, single-profile editor on the right.
class ExecutionProfileScreen extends ConsumerStatefulWidget {
  const ExecutionProfileScreen({super.key});

  @override
  ConsumerState<ExecutionProfileScreen> createState() =>
      _ExecutionProfileScreenState();
}

class _ExecutionProfileScreenState
    extends ConsumerState<ExecutionProfileScreen> {
  final _searchController = TextEditingController();
  final _splitController = MultiSplitViewController(
    areas: [
      Area(flex: 1, min: 220),
      Area(flex: 2, min: 420),
    ],
  );

  String _query = '';
  String? _selectedProfileId;
  ExecutionProfile? _draftProfile;
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void didUpdateWidget(covariant ExecutionProfileScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    _load();
  }

  @override
  void dispose() {
    _searchController.dispose();
    _splitController.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    await ref.read(executionProfileListProvider.notifier).loadProfiles();
    await ref.read(defaultProfileProvider.notifier).load();
    if (mounted) {
      setState(() {
        _isLoading = false;
        _syncDraftAfterLoad();
      });
    }
  }

  void _syncDraftAfterLoad() {
    final profiles = ref.read(executionProfileListProvider);
    if (_selectedProfileId == null) {
      _draftProfile = null;
      return;
    }
    final profile = profiles.firstWhereOrNull((p) => p.id == _selectedProfileId);
    _draftProfile = profile?.copyWith();
    if (profile == null) _selectedProfileId = null;
  }

  List<ExecutionProfile> get _filteredProfiles {
    final profiles = ref.watch(executionProfileListProvider);
    if (_query.isEmpty) return profiles;
    return profiles.where((profile) {
      final lower = _query;
      if (profile.name.toLowerCase().contains(lower)) return true;
      if (profile.description?.toLowerCase().contains(lower) == true) {
        return true;
      }
      return profile.variables.entries.any(
        (e) =>
            e.key.toLowerCase().contains(lower) ||
            e.value.toLowerCase().contains(lower),
      );
    }).toList();
  }

  void _selectProfile(ExecutionProfile profile) {
    setState(() {
      _selectedProfileId = profile.id;
      _draftProfile = profile.copyWith();
    });
  }

  Future<void> _saveDraft() async {
    final draft = _draftProfile;
    if (draft == null) return;
    await ref.read(executionProfileListProvider.notifier).saveProfile(draft);
    await _load();
  }

  Future<void> _setDefault(String id) async {
    await ref.read(defaultProfileProvider.notifier).setDefault(id);
  }

  Future<void> _duplicateProfile(ExecutionProfile profile) async {
    final copy = ExecutionProfile.create(
      name: '${profile.name} (bản sao)',
      description: profile.description,
      variables: Map<String, String>.from(profile.variables),
    );
    await ref.read(executionProfileListProvider.notifier).saveProfile(copy);
    await _load();
    if (mounted) _selectProfile(copy);
  }

  Future<void> _renameProfile(ExecutionProfile profile) async {
    final controller = TextEditingController(text: profile.name);
    final newName = await showDialog<String>(
      context: context,
      builder: (dialogContext) => ContentDialog(
        title: const Text('Đổi tên hồ sơ'),
        content: TextBox(
          controller: controller,
          placeholder: 'Tên mới',
          autofocus: true,
          maxLines: 1,
        ),
        actions: [
          Button(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('Hủy'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(
              dialogContext,
              controller.text.trim(),
            ),
            child: const Text('Lưu'),
          ),
        ],
      ),
    );
    controller.dispose();
    if (newName == null || newName.isEmpty || newName == profile.name) return;
    await ref
        .read(executionProfileListProvider.notifier)
        .saveProfile(profile.copyWith(name: newName));
    await _load();
  }

  Future<void> _deleteProfile(ExecutionProfile profile) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => ContentDialog(
        title: const Text('Xóa hồ sơ'),
        content: Text('Xóa hồ sơ "${profile.name}"?'),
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
      final defaultId = ref.read(defaultProfileProvider);
      if (defaultId == profile.id) {
        await ref.read(defaultProfileProvider.notifier).clear();
      }
      if (_selectedProfileId == profile.id) {
        setState(() {
          _selectedProfileId = null;
          _draftProfile = null;
        });
      }
      await ref
          .read(executionProfileListProvider.notifier)
          .deleteProfile(profile.id);
      await _load();
    }
  }

  Future<void> _importProfiles() async {
    final result = await FilePicker.platform.pickFiles(
      type: FileType.custom,
      allowedExtensions: const ['json'],
      allowMultiple: true,
    );
    if (result == null || result.files.isEmpty) return;

    for (final fileInfo in result.files) {
      final path = fileInfo.path;
      if (path == null) continue;
      try {
        final content = await File(path).readAsString();
        final json = jsonDecode(content) as Map<String, dynamic>;
        final imported = ExecutionProfile.fromJson(json);
        final profile = ExecutionProfile.create(
          name: imported.name,
          description: imported.description,
          variables: Map<String, String>.from(imported.variables),
        );
        await ref
            .read(executionProfileListProvider.notifier)
            .saveProfile(profile);
      } on Exception {
        // Ignore malformed imports.
      }
    }
    await _load();
  }

  Future<void> _exportProfile(ExecutionProfile profile) async {
    final dir = await FilePicker.platform.getDirectoryPath(
      dialogTitle: 'Xuất hồ sơ "${profile.name}"',
    );
    if (dir == null || dir.isEmpty) return;
    final file = File(p.join(dir, '${_safeFileName(profile.name)}.json'));
    await file.writeAsString(
      const JsonEncoder.withIndent('  ').convert(profile.toJson()),
    );
    if (mounted) {
      await displayInfoBar(
        context,
        builder: (context, close) => InfoBar(
          title: const Text('Xuất thành công'),
          content: Text('Đã lưu ${p.basename(file.path)}'),
          severity: InfoBarSeverity.success,
          onClose: close,
        ),
      );
    }
  }

  Future<void> _exportAllProfiles() async {
    final profiles = ref.read(executionProfileListProvider);
    if (profiles.isEmpty) return;
    final dir = await FilePicker.platform.getDirectoryPath(
      dialogTitle: 'Xuất tất cả hồ sơ',
    );
    if (dir == null || dir.isEmpty) return;

    for (final profile in profiles) {
      final file = File(p.join(dir, '${_safeFileName(profile.name)}.json'));
      await file.writeAsString(
        const JsonEncoder.withIndent('  ').convert(profile.toJson()),
      );
    }
    if (mounted) {
      await displayInfoBar(
        context,
        builder: (context, close) => InfoBar(
          title: const Text('Xuất thành công'),
          content: Text('Đã lưu ${profiles.length} hồ sơ'),
          severity: InfoBarSeverity.success,
          onClose: close,
        ),
      );
    }
  }

  String _safeFileName(String name) {
    return name.replaceAll(RegExp(r'[^\w\s-]'), '_').trim();
  }

  Future<void> _showNewProfileDialog() async {
    final profile = await showDialog<ExecutionProfile>(
      context: context,
      builder: (context) => const _ProfileEditorDialog(),
    );
    if (profile != null) {
      await ref.read(executionProfileListProvider.notifier).saveProfile(profile);
      await _load();
      if (mounted) _selectProfile(profile);
    }
  }

  @override
  Widget build(BuildContext context) {
    ref.listen(selectedPaneIndexProvider, (previous, next) {
      if (next == 5) _load();
    });

    final project = ref.watch(currentProjectProvider);
    final theme = FluentTheme.of(context);

    return ScaffoldPage(
      header: PageHeader(
        title: const Text('Hồ sơ thực thi'),
        commandBar: CommandBar(
          primaryItems: [
            CommandBarButton(
              icon: const Icon(Icons.add_outlined),
              label: const Text('Hồ sơ mới'),
              onPressed: project == null ? null : _showNewProfileDialog,
            ),
            CommandBarButton(
              icon: const Icon(Icons.file_upload_outlined),
              label: const Text('Nhập'),
              onPressed: project == null ? null : _importProfiles,
            ),
            CommandBarButton(
              icon: const Icon(Icons.file_download_outlined),
              label: const Text('Xuất tất cả'),
              onPressed: project == null ? null : _exportAllProfiles,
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
          ? const Center(child: Text('Mở một dự án để quản lý hồ sơ'))
          : _isLoading
              ? const Center(child: ProgressRing())
              : Padding(
                  padding: const EdgeInsets.all(8),
                  child: MultiSplitView(
                    controller: _splitController,
                    axis: Axis.horizontal,
                    builder: (context, area) {
                      if (area.index == 0) return _buildListPanel(theme);
                      return _buildEditorPanel(theme);
                    },
                  ),
                ),
    );
  }

  Widget _buildListPanel(FluentThemeData theme) {
    final profiles = _filteredProfiles;
    final defaultId = ref.watch(defaultProfileProvider);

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
              placeholder: 'Tìm hồ sơ hoặc biến...',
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
            child: profiles.isEmpty
                ? const Center(child: Text('Không có hồ sơ nào'))
                : ListView.builder(
                    itemCount: profiles.length,
                    itemBuilder: (context, index) => _ProfileListTile(
                      profile: profiles[index],
                      isSelected: profiles[index].id == _selectedProfileId,
                      isDefault: profiles[index].id == defaultId,
                      onSelect: _selectProfile,
                      onSetDefault: _setDefault,
                      onDuplicate: _duplicateProfile,
                      onRename: _renameProfile,
                      onExport: _exportProfile,
                      onDelete: _deleteProfile,
                    ),
                  ),
          ),
        ],
      ),
    );
  }

  Widget _buildEditorPanel(FluentThemeData theme) {
    final draft = _draftProfile;
    if (draft == null) {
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
          child: Text('Chọn một hồ sơ để chỉnh sửa'),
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
      child: _ProfileEditorPanel(
        key: ValueKey(draft.id),
        profile: draft,
        isDefault: draft.id == ref.watch(defaultProfileProvider),
        onChanged: (updated) => setState(() => _draftProfile = updated),
        onSave: _saveDraft,
        onSetDefault: _setDefault,
        onDuplicate: _duplicateProfile,
        onRename: _renameProfile,
        onDelete: _deleteProfile,
        onExport: _exportProfile,
      ),
    );
  }
}

class _ProfileListTile extends StatefulWidget {
  const _ProfileListTile({
    required this.profile,
    required this.isSelected,
    required this.isDefault,
    required this.onSelect,
    required this.onSetDefault,
    required this.onDuplicate,
    required this.onRename,
    required this.onExport,
    required this.onDelete,
  });

  final ExecutionProfile profile;
  final bool isSelected;
  final bool isDefault;
  final void Function(ExecutionProfile) onSelect;
  final void Function(String) onSetDefault;
  final void Function(ExecutionProfile) onDuplicate;
  final void Function(ExecutionProfile) onRename;
  final void Function(ExecutionProfile) onExport;
  final void Function(ExecutionProfile) onDelete;

  @override
  State<_ProfileListTile> createState() => _ProfileListTileState();
}

class _ProfileListTileState extends State<_ProfileListTile> {
  final _flyoutController = FlyoutController();

  @override
  void dispose() {
    _flyoutController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = FluentTheme.of(context);
    final variableCount = widget.profile.variables.length;

    return FlyoutTarget(
      controller: _flyoutController,
      child: GestureDetector(
        onTap: () => widget.onSelect(widget.profile),
        onSecondaryTapUp: (_) => _showContextMenu(),
        child: ColoredBox(
          color: widget.isSelected
              ? theme.accentColor.withValues(alpha: 0.15)
              : Colors.transparent,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            child: Row(
              children: [
                Icon(
                  Icons.tune_outlined,
                  size: 18,
                  color: widget.isSelected ? theme.accentColor : null,
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              widget.profile.name,
                              overflow: TextOverflow.ellipsis,
                              style: theme.typography.body!.copyWith(
                                fontWeight: widget.isSelected
                                    ? FontWeight.w600
                                    : null,
                                color: widget.isSelected
                                    ? theme.accentColor
                                    : null,
                              ),
                            ),
                          ),
                          if (widget.isDefault) ...[
                            const SizedBox(width: 6),
                            Icon(
                              Icons.star,
                              size: 14,
                              color: Colors.yellow,
                            ),
                          ],
                        ],
                      ),
                      if (widget.profile.description?.isNotEmpty == true)
                        Text(
                          widget.profile.description!,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: theme.typography.caption,
                        ),
                      Text(
                        '$variableCount biến',
                        style: theme.typography.caption,
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  void _showContextMenu() {
    _flyoutController.showFlyout(
      builder: (context) => MenuFlyout(
        items: [
          MenuFlyoutItem(
            leading: const Icon(Icons.open_in_new, size: 14),
            text: const Text('Mở'),
            onPressed: () {
              Navigator.pop(context);
              widget.onSelect(widget.profile);
            },
          ),
          MenuFlyoutItem(
            leading: const Icon(Icons.edit, size: 14),
            text: const Text('Đổi tên'),
            onPressed: () {
              Navigator.pop(context);
              widget.onRename(widget.profile);
            },
          ),
          if (!widget.isDefault)
            MenuFlyoutItem(
              leading: const Icon(Icons.star_outline, size: 14),
              text: const Text('Đặt làm mặc định'),
              onPressed: () {
                Navigator.pop(context);
                widget.onSetDefault(widget.profile.id);
              },
            ),
          const MenuFlyoutSeparator(),
          MenuFlyoutItem(
            leading: const Icon(Icons.copy, size: 14),
            text: const Text('Nhân bản'),
            onPressed: () {
              Navigator.pop(context);
              widget.onDuplicate(widget.profile);
            },
          ),
          MenuFlyoutItem(
            leading: const Icon(Icons.file_download_outlined, size: 14),
            text: const Text('Xuất'),
            onPressed: () {
              Navigator.pop(context);
              widget.onExport(widget.profile);
            },
          ),
          const MenuFlyoutSeparator(),
          MenuFlyoutItem(
            leading: const Icon(Icons.delete_outline, size: 14),
            text: const Text('Xóa'),
            onPressed: () {
              Navigator.pop(context);
              widget.onDelete(widget.profile);
            },
          ),
        ],
      ),
    );
  }
}

class _ProfileEditorPanel extends ConsumerStatefulWidget {
  const _ProfileEditorPanel({
    super.key,
    required this.profile,
    required this.isDefault,
    required this.onChanged,
    required this.onSave,
    required this.onSetDefault,
    required this.onDuplicate,
    required this.onRename,
    required this.onDelete,
    required this.onExport,
  });

  final ExecutionProfile profile;
  final bool isDefault;
  final void Function(ExecutionProfile) onChanged;
  final VoidCallback onSave;
  final void Function(String) onSetDefault;
  final void Function(ExecutionProfile) onDuplicate;
  final void Function(ExecutionProfile) onRename;
  final void Function(ExecutionProfile) onDelete;
  final void Function(ExecutionProfile) onExport;

  @override
  ConsumerState<_ProfileEditorPanel> createState() =>
      _ProfileEditorPanelState();
}

class _ProfileEditorPanelState extends ConsumerState<_ProfileEditorPanel> {
  late TextEditingController _descController;
  final _variableFields = <_VariableField>[];

  @override
  void initState() {
    super.initState();
    _syncFromProfile(widget.profile);
  }

  @override
  void didUpdateWidget(covariant _ProfileEditorPanel oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.profile.id != widget.profile.id) {
      _disposeControllers();
      _syncFromProfile(widget.profile);
    } else if (!_isDirty && oldWidget.profile != widget.profile) {
      _updateControllers();
    }
  }

  @override
  void dispose() {
    _disposeControllers();
    super.dispose();
  }

  void _syncFromProfile(ExecutionProfile profile) {
    _descController = TextEditingController(text: profile.description ?? '');
    _variableFields.clear();
    final entries = profile.variables.entries.toList()
      ..sort((a, b) => a.key.compareTo(b.key));
    for (final entry in entries) {
      _variableFields.add(
        _VariableField.fromEntry(key: entry.key, value: entry.value),
      );
    }
  }

  void _updateControllers() {
    final desc = widget.profile.description ?? '';
    if (_descController.text != desc) {
      _descController.text = desc;
    }
  }

  void _disposeControllers() {
    _descController.dispose();
    for (final field in _variableFields) {
      field.dispose();
    }
    _variableFields.clear();
  }

  bool get _isDirty {
    final current = _buildProfile();
    return current != widget.profile;
  }

  ExecutionProfile _buildProfile() {
    final variables = <String, String>{};
    for (final field in _variableFields) {
      final key = field.keyController.text.trim();
      final value = field.valueController.text.trim();
      if (key.isNotEmpty) variables[key] = value;
    }
    return widget.profile.copyWith(
      description: _descController.text.trim(),
      variables: variables,
    );
  }

  void _notifyChanged() {
    widget.onChanged(_buildProfile());
  }

  void _addVariable() {
    setState(() {
      _variableFields.add(_VariableField.empty());
    });
    _notifyChanged();
  }

  void _removeVariable(int index) {
    setState(() {
      _variableFields[index].dispose();
      _variableFields.removeAt(index);
    });
    _notifyChanged();
  }

  @override
  Widget build(BuildContext context) {
    final theme = FluentTheme.of(context);
    final profile = widget.profile;

    return Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header
          Row(
            children: [
              Text(
                '${profile.name}${_isDirty ? ' *' : ''}',
                style: theme.typography.title,
                overflow: TextOverflow.ellipsis,
              ),
              const SizedBox(width: 8),
              IconButton(
                icon: const Icon(Icons.edit_outlined, size: 16),
                onPressed: () => widget.onRename(profile),
              ),
              const Spacer(),
              Button(
                onPressed: _isDirty ? widget.onSave : null,
                child: const Row(
                  children: [
                    Icon(Icons.save, size: 16),
                    SizedBox(width: 6),
                    Text('Lưu'),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Button(
                onPressed: widget.isDefault
                    ? null
                    : () => widget.onSetDefault(profile.id),
                child: Row(
                  children: [
                    Icon(
                      widget.isDefault ? Icons.star : Icons.star_outline,
                      size: 16,
                    ),
                    const SizedBox(width: 6),
                    Text(
                      widget.isDefault ? 'Mặc định' : 'Đặt mặc định',
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Button(
                onPressed: () => widget.onDuplicate(profile),
                child: const Row(
                  children: [
                    Icon(Icons.copy, size: 16),
                    SizedBox(width: 6),
                    Text('Nhân bản'),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Button(
                onPressed: () => widget.onExport(profile),
                child: const Row(
                  children: [
                    Icon(Icons.file_download_outlined, size: 16),
                    SizedBox(width: 6),
                    Text('Xuất'),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Button(
                onPressed: () => widget.onDelete(profile),
                child: const Row(
                  children: [
                    Icon(Icons.delete_outline, size: 16),
                    SizedBox(width: 6),
                    Text('Xóa'),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),

          InfoLabel(
            label: 'Mô tả',
            child: TextBox(
              controller: _descController,
              placeholder: 'Mô tả tùy chọn',
              maxLines: 2,
              onChanged: (_) => _notifyChanged(),
            ),
          ),
          const SizedBox(height: 24),

          // Variables
          Text('Biến môi trường', style: theme.typography.bodyStrong),
          const SizedBox(height: 8),
          Expanded(
            child: _variableFields.isEmpty
                ? const Center(child: Text('Chưa có biến nào'))
                : ListView.builder(
                    itemCount: _variableFields.length,
                    itemBuilder: (context, index) {
                      final field = _variableFields[index];
                      return Padding(
                        padding: const EdgeInsets.only(bottom: 8),
                        child: Row(
                          children: [
                            Expanded(
                              child: TextBox(
                                controller: field.keyController,
                                placeholder: 'Tên biến',
                                maxLines: 1,
                                onChanged: (_) => _notifyChanged(),
                              ),
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              flex: 2,
                              child: TextBox(
                                controller: field.valueController,
                                placeholder: 'Giá trị',
                                maxLines: 1,
                                onChanged: (_) => _notifyChanged(),
                              ),
                            ),
                            IconButton(
                              icon: const Icon(Icons.delete_outline, size: 18),
                              onPressed: () => _removeVariable(index),
                            ),
                          ],
                        ),
                      );
                    },
                  ),
          ),
          const SizedBox(height: 8),
          Button(
            onPressed: _addVariable,
            child: const Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(Icons.add, size: 16),
                SizedBox(width: 6),
                Text('Thêm biến'),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _ProfileEditorDialog extends StatefulWidget {
  const _ProfileEditorDialog();

  @override
  State<_ProfileEditorDialog> createState() => _ProfileEditorDialogState();
}

class _ProfileEditorDialogState extends State<_ProfileEditorDialog> {
  final _nameController = TextEditingController();
  final _descController = TextEditingController();
  final _variableFields = <_VariableField>[];

  @override
  void dispose() {
    _nameController.dispose();
    _descController.dispose();
    for (final field in _variableFields) {
      field.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ContentDialog(
      title: const Text('Hồ sơ mới'),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            InfoLabel(
              label: 'Tên',
              child: TextBox(
                controller: _nameController,
                placeholder: 'Tên hồ sơ',
                autofocus: true,
                maxLines: 1,
              ),
            ),
            const SizedBox(height: 12),
            InfoLabel(
              label: 'Mô tả',
              child: TextBox(
                controller: _descController,
                placeholder: 'Mô tả tùy chọn',
                maxLines: 2,
              ),
            ),
            const SizedBox(height: 16),
            Text(
              'Biến môi trường',
              style: FluentTheme.of(context).typography.bodyStrong!,
            ),
            const SizedBox(height: 8),
            ..._variableFields.asMap().entries.map(
                  (entry) => _buildVariableRow(entry.key, entry.value),
                ),
            const SizedBox(height: 8),
            Button(
              onPressed: () => setState(() => _variableFields.add(_VariableField.empty())),
              child: const Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.add, size: 16),
                  SizedBox(width: 6),
                  Text('Thêm biến'),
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
          child: const Text('Tạo'),
        ),
      ],
    );
  }

  Widget _buildVariableRow(int index, _VariableField field) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        children: [
          Expanded(
            child: TextBox(
              controller: field.keyController,
              placeholder: 'Tên biến',
              maxLines: 1,
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            flex: 2,
            child: TextBox(
              controller: field.valueController,
              placeholder: 'Giá trị',
              maxLines: 1,
            ),
          ),
          IconButton(
            icon: const Icon(Icons.delete_outline, size: 16),
            onPressed: () {
              setState(() {
                _variableFields[index].dispose();
                _variableFields.removeAt(index);
              });
            },
          ),
        ],
      ),
    );
  }

  void _submit() {
    final name = _nameController.text.trim();
    if (name.isEmpty) return;
    final variables = <String, String>{};
    for (final field in _variableFields) {
      final key = field.keyController.text.trim();
      final value = field.valueController.text.trim();
      if (key.isNotEmpty) variables[key] = value;
    }
    final profile = ExecutionProfile.create(
      name: name,
      description: _descController.text.trim(),
      variables: variables,
    );
    Navigator.pop(context, profile);
  }
}

class _VariableField {
  _VariableField({
    required this.keyController,
    required this.valueController,
  });

  factory _VariableField.empty() {
    return _VariableField(
      keyController: TextEditingController(),
      valueController: TextEditingController(),
    );
  }

  factory _VariableField.fromEntry({
    required String key,
    required String value,
  }) {
    return _VariableField(
      keyController: TextEditingController(text: key),
      valueController: TextEditingController(text: value),
    );
  }

  final TextEditingController keyController;
  final TextEditingController valueController;

  void dispose() {
    keyController.dispose();
    valueController.dispose();
  }
}
