import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:fluent_ui/fluent_ui.dart';
import 'package:flutter/material.dart' show Icons;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path/path.dart' as p;

import '../../../app/providers/workspace_provider.dart';
import '../../../core/storage/local_storage.dart';
import '../../settings/providers/settings_provider.dart';
import '../models/project_template.dart';
import '../providers/project_provider.dart';

/// Native desktop dialog for creating a new project.
class NewProjectDialog extends ConsumerStatefulWidget {
  const NewProjectDialog({super.key});

  @override
  ConsumerState<NewProjectDialog> createState() => _NewProjectDialogState();
}

class _NewProjectDialogState extends ConsumerState<NewProjectDialog> {
  final _nameController = TextEditingController();
  final _descController = TextEditingController();
  ProjectTemplate _template = ProjectTemplate.all.first;
  String? _location;
  bool _createGitRepo = false;
  bool _includeExample = false;
  String? _error;
  bool _creating = false;
  bool _triedCreate = false;

  // Default configuration per template type.
  String _defaultBrowser = 'Chrome';
  final _baseUrlController = TextEditingController(text: 'https://example.com');
  String _mobilePlatform = 'Android';
  final _appPathController = TextEditingController(text: 'com.example.app');

  @override
  void initState() {
    super.initState();
    _location = ref.read(settingsProvider).defaultProjectLocation;
    _ensureDefaultLocation();
  }

  Future<void> _ensureDefaultLocation() async {
    if (_location != null && _location!.isNotEmpty) return;
    final appDir = await LocalStorage.getAppDirectory();
    if (mounted) {
      setState(() => _location = appDir.path);
    }
  }

  @override
  void dispose() {
    _nameController.dispose();
    _descController.dispose();
    _baseUrlController.dispose();
    _appPathController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = FluentTheme.of(context);
    final name = _nameController.text.trim();
    final safeName = _safeName(name);
    final nameMissing = _triedCreate && name.isEmpty;
    final nameInvalid = _triedCreate && name.isNotEmpty && safeName.isEmpty;
    final locationMissing = _triedCreate && (_location == null || _location!.isEmpty);
    final fullPath = (_location != null && name.isNotEmpty)
        ? p.join(_location!, safeName)
        : null;

    return ContentDialog(
      title: const Text('Tạo dự án mới'),
      content: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            InfoLabel(
              label: 'Tên dự án',
              child: TextBox(
                controller: _nameController,
                placeholder: 'ViDuAutomation',
                onChanged: (_) => setState(() {}),
                decoration: (nameMissing || nameInvalid)
                    ? WidgetStateProperty.all(
                        BoxDecoration(
                          border: Border.all(
                            color: const Color(0xFFEF4444),
                            width: 1,
                          ),
                          borderRadius: BorderRadius.circular(4),
                        ),
                      )
                    : null,
              ),
            ),
            if (nameMissing)
              Padding(
                padding: const EdgeInsets.only(top: 4),
                child: Text(
                  'Tên dự án là bắt buộc',
                  style: theme.typography.caption?.copyWith(
                        color: const Color(0xFFEF4444),
                      ),
                ),
              )
            else if (nameInvalid)
              Padding(
                padding: const EdgeInsets.only(top: 4),
                child: Text(
                  'Tên dự án chỉ được chứa chữ, số, khoảng trắng và dấu gạch ngang',
                  style: theme.typography.caption?.copyWith(
                        color: const Color(0xFFEF4444),
                      ),
                ),
              ),
            const SizedBox(height: 6),
            InfoLabel(
              label: 'Loại dự án',
              child: _TemplateSelector(
                selected: _template,
                onChanged: (template) => setState(() => _template = template),
              ),
            ),
            const SizedBox(height: 6),
            _TemplateDetail(template: _template),
            const SizedBox(height: 6),
            _DefaultConfigSection(
              template: _template,
              defaultBrowser: _defaultBrowser,
              onBrowserChanged: (value) => setState(() => _defaultBrowser = value),
              baseUrlController: _baseUrlController,
              mobilePlatform: _mobilePlatform,
              onMobilePlatformChanged: (value) => setState(() => _mobilePlatform = value),
              appPathController: _appPathController,
            ),
            const SizedBox(height: 6),
            if (_template.platforms.contains('mobile'))
              Checkbox(
                checked: _includeExample,
                onChanged: (value) => setState(() => _includeExample = value ?? false),
                content: const Text('Tạo kèm ví dụ mẫu (APK + test case login)'),
              ),
            if (_template.platforms.contains('mobile')) const SizedBox(height: 6),
            InfoLabel(
              label: 'Vị trí lưu',
              child: Row(
                children: [
                  Expanded(
                    child: TextBox(
                      controller: TextEditingController(text: _location ?? ''),
                      placeholder: 'Chọn thư mục cha',
                      readOnly: true,
                      decoration: locationMissing
                          ? WidgetStateProperty.all(
                              BoxDecoration(
                                border: Border.all(
                                  color: const Color(0xFFEF4444),
                                  width: 1,
                                ),
                                borderRadius: BorderRadius.circular(4),
                              ),
                            )
                          : null,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Button(
                    onPressed: _pickLocation,
                    child: const Text('Duyệt...'),
                  ),
                ],
              ),
            ),
            if (locationMissing)
              Padding(
                padding: const EdgeInsets.only(top: 4),
                child: Text(
                  'Vị trí lưu là bắt buộc',
                  style: theme.typography.caption?.copyWith(
                        color: const Color(0xFFEF4444),
                      ),
                ),
              ),
            if (fullPath != null) ...[
              const SizedBox(height: 4),
              Text(
                'Đường dẫn: $fullPath',
                style: theme.typography.caption,
              ),
            ],
            const SizedBox(height: 6),
            InfoLabel(
              label: 'Mô tả (tùy chọn)',
              child: TextBox(
                controller: _descController,
                placeholder: 'Mô tả ngắn về dự án',
                maxLines: 1,
              ),
            ),
            const SizedBox(height: 6),
            Checkbox(
              checked: _createGitRepo,
              onChanged: (value) => setState(() => _createGitRepo = value ?? false),
              content: const Text('Tạo Git repository'),
            ),
            if (_error != null) ...[
              const SizedBox(height: 6),
              Text(
                _error!,
                style: theme.typography.body?.copyWith(
                      color: const Color(0xFFEF4444),
                    ),
              ),
            ],
          ],
        ),
      ),
      actions: [
        Button(
          onPressed: _creating ? null : () => Navigator.of(context).pop(),
          child: const Text('Hủy'),
        ),
        FilledButton(
          onPressed: _creating ? null : _create,
          child: _creating
              ? const SizedBox(
                  width: 16,
                  height: 16,
                  child: ProgressRing(strokeWidth: 2),
                )
              : const Text('Tạo dự án'),
        ),
      ],
    );
  }

  String _safeName(String name) {
    return name
        .trim()
        .replaceAll(RegExp(r'[^\p{L}\p{N}\s-]', unicode: true), '')
        .replaceAll(RegExp(r'\s+'), '_');
  }

  Future<void> _pickLocation() async {
    final result = await FilePicker.platform.getDirectoryPath(
      dialogTitle: 'Chọn vị trí lưu dự án',
      initialDirectory: _location,
    );
    if (result != null) {
      setState(() => _location = result);
      ref.read(settingsProvider.notifier).setDefaultProjectLocation(result);
    }
  }

  Future<void> _create() async {
    final name = _nameController.text.trim();
    final safeName = _safeName(name);
    final location = _location;

    setState(() => _triedCreate = true);

    if (name.isEmpty || safeName.isEmpty || location == null || location.isEmpty) {
      setState(() {});
      return;
    }

    setState(() {
      _creating = true;
      _error = null;
    });

    try {
      final projectPath = p.join(location, safeName);
      if (Directory(projectPath).existsSync()) {
        setState(() {
          _error = 'Thư mục "$safeName" đã tồn tại trong vị trí đã chọn.';
          _creating = false;
        });
        return;
      }

      final defaultVariables = <String, String>{};
      if (_template.platforms.contains('web')) {
        defaultVariables['browser'] = _defaultBrowser;
        defaultVariables['baseUrl'] = _baseUrlController.text.trim();
      }
      if (_template.platforms.contains('mobile')) {
        defaultVariables['mobilePlatform'] = _mobilePlatform;
        defaultVariables['appPath'] = _appPathController.text.trim();
      }

      await ref.read(currentProjectProvider.notifier).createProject(
            name: name,
            parentPath: location,
            template: _template,
            defaultVariables: defaultVariables,
            includeExample: _includeExample,
          );

      if (_createGitRepo) {
        await _initGit(projectPath);
      }

      if (mounted) {
        Navigator.of(context).pop();
      }

      // Mở Project Explorer sau khi tạo dự án.
      ref.read(workspaceProvider.notifier).openTab(
            const WorkspaceTab(
              id: 'project_explorer',
              title: 'Project Explorer',
              icon: Icons.folder_outlined,
              content: ScaffoldPage(
                header: PageHeader(title: Text('Dự án đã được tạo')),
                content: Center(
                  child: Text('Sử dụng Tests Explorer bên trái để tạo test case và object repository.'),
                ),
              ),
            ),
          );
    } on Exception catch (e) {
      setState(() {
        _error = 'Tạo dự án thất bại: $e';
        _creating = false;
      });
    }
  }

  Future<void> _initGit(String projectPath) async {
    try {
      await Process.run('git', ['init'], workingDirectory: projectPath);
    } on Exception {
      // Git init is optional; ignore failures.
    }
  }
}

class _DefaultConfigSection extends StatelessWidget {
  const _DefaultConfigSection({
    required this.template,
    required this.defaultBrowser,
    required this.onBrowserChanged,
    required this.baseUrlController,
    required this.mobilePlatform,
    required this.onMobilePlatformChanged,
    required this.appPathController,
  });

  final ProjectTemplate template;
  final String defaultBrowser;
  final ValueChanged<String> onBrowserChanged;
  final TextEditingController baseUrlController;
  final String mobilePlatform;
  final ValueChanged<String> onMobilePlatformChanged;
  final TextEditingController appPathController;

  @override
  Widget build(BuildContext context) {
    final theme = FluentTheme.of(context);
    final supportsWeb = template.platforms.contains('web');
    final supportsMobile = template.platforms.contains('mobile');

    if (!supportsWeb && !supportsMobile) {
      return const SizedBox.shrink();
    }

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(8),
      decoration: BoxDecoration(
        color: theme.brightness == Brightness.light
            ? const Color(0xFFF8FAFC)
            : const Color(0xFF0F172A),
        borderRadius: BorderRadius.circular(4),
        border: Border.all(
          color: theme.brightness == Brightness.light
              ? const Color(0xFFE2E8F0)
              : const Color(0xFF334155),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Cấu hình mặc định',
            style: theme.typography.bodyStrong?.copyWith(fontSize: 12),
          ),
          const SizedBox(height: 6),
          if (supportsWeb) ...[
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  flex: 2,
                  child: InfoLabel(
                    label: 'Trình duyệt',
                    child: ComboBox<String>(
                      value: defaultBrowser,
                      items: const [
                        ComboBoxItem(value: 'Chrome', child: Text('Chrome')),
                        ComboBoxItem(value: 'Firefox', child: Text('Firefox')),
                        ComboBoxItem(value: 'Edge', child: Text('Edge')),
                        ComboBoxItem(value: 'Safari', child: Text('Safari')),
                      ],
                      onChanged: (value) {
                        if (value != null) onBrowserChanged(value);
                      },
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  flex: 3,
                  child: InfoLabel(
                    label: 'URL cơ sở',
                    child: TextBox(
                      controller: baseUrlController,
                      placeholder: 'https://example.com',
                    ),
                  ),
                ),
              ],
            ),
          ],
          if (supportsWeb && supportsMobile) const SizedBox(height: 6),
          if (supportsMobile) ...[
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  flex: 2,
                  child: InfoLabel(
                    label: 'Nền tảng',
                    child: ComboBox<String>(
                      value: mobilePlatform,
                      items: const [
                        ComboBoxItem(value: 'Android', child: Text('Android')),
                        ComboBoxItem(value: 'iOS', child: Text('iOS')),
                      ],
                      onChanged: (value) {
                        if (value != null) onMobilePlatformChanged(value);
                      },
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  flex: 3,
                  child: InfoLabel(
                    label: 'App / Bundle ID',
                    child: TextBox(
                      controller: appPathController,
                      placeholder: 'com.example.app',
                    ),
                  ),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

class _TemplateSelector extends StatelessWidget {
  const _TemplateSelector({
    required this.selected,
    required this.onChanged,
  });

  final ProjectTemplate selected;
  final ValueChanged<ProjectTemplate> onChanged;

  IconData _iconFor(String templateId) {
    switch (templateId) {
      case 'blank':
        return Icons.note_add_outlined;
      case 'example-web':
        return Icons.web_outlined;
      case 'example-mobile':
        return Icons.smartphone_outlined;
      case 'example-web-mobile':
        return Icons.devices_outlined;
      default:
        return Icons.folder_outlined;
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = FluentTheme.of(context);

    return Wrap(
      spacing: 6,
      runSpacing: 6,
      children: ProjectTemplate.all.map((template) {
        final isSelected = template.id == selected.id;
        return GestureDetector(
          onTap: () => onChanged(template),
          child: Container(
            width: 112,
            padding: const EdgeInsets.all(6),
            decoration: BoxDecoration(
              color: isSelected
                  ? theme.accentColor.withAlpha(30)
                  : (theme.brightness == Brightness.light
                      ? Colors.white
                      : const Color(0xFF1E293B)),
              borderRadius: BorderRadius.circular(4),
              border: Border.all(
                color: isSelected
                    ? theme.accentColor
                    : (theme.brightness == Brightness.light
                        ? const Color(0xFFE2E8F0)
                        : const Color(0xFF334155)),
                width: isSelected ? 2 : 1,
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(
                  _iconFor(template.id),
                  size: 18,
                  color: isSelected ? theme.accentColor : theme.inactiveColor,
                ),
                const SizedBox(height: 4),
                Text(
                  template.name,
                  style: theme.typography.bodyStrong?.copyWith(
                        color: isSelected ? theme.accentColor : null,
                        fontSize: 11,
                      ),
                ),
                const SizedBox(height: 2),
                Text(
                  template.description,
                  style: theme.typography.caption?.copyWith(fontSize: 9),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),
        );
      }).toList(),
    );
  }
}

class _TemplateDetail extends StatelessWidget {
  const _TemplateDetail({required this.template});

  final ProjectTemplate template;

  String _platformLabel(String platform) {
    switch (platform) {
      case 'web':
        return 'Web';
      case 'mobile':
        return 'Mobile';
      case 'api':
        return 'API';
      default:
        return platform;
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = FluentTheme.of(context);
    final platforms = template.platforms.isEmpty
        ? 'Đa nền tảng (Web, Mobile, API)'
        : template.platforms.map(_platformLabel).join(', ');
    final sampleText = template.hasExampleTestCase
        ? 'Có sample test case kèm theo'
        : 'Không có sample test case';

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(8),
      decoration: BoxDecoration(
        color: theme.brightness == Brightness.light
            ? const Color(0xFFF8FAFC)
            : const Color(0xFF0F172A),
        borderRadius: BorderRadius.circular(4),
        border: Border.all(
          color: theme.brightness == Brightness.light
              ? const Color(0xFFE2E8F0)
              : const Color(0xFF334155),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Chi tiết template',
            style: theme.typography.bodyStrong?.copyWith(fontSize: 12),
          ),
          const SizedBox(height: 4),
          _DetailRow(icon: Icons.layers_outlined, text: 'Nền tảng: $platforms'),
          const SizedBox(height: 2),
          _DetailRow(icon: Icons.code_outlined, text: sampleText),
          if (template.hasExampleTestCase) ...[
            const SizedBox(height: 2),
            _DetailRow(
              icon: Icons.check_circle_outline,
              text: 'Bao gồm object repository và test case mẫu',
            ),
          ],
        ],
      ),
    );
  }
}

class _DetailRow extends StatelessWidget {
  const _DetailRow({required this.icon, required this.text});

  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) {
    final theme = FluentTheme.of(context);
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, size: 16, color: theme.inactiveColor),
        const SizedBox(width: 8),
        Expanded(
          child: Text(text, style: theme.typography.body?.copyWith(fontSize: 12)),
        ),
      ],
    );
  }
}

/// Opens the New Project dialog.
Future<void> showNewProjectDialog(BuildContext context) async {
  await showDialog(
    context: context,
    builder: (context) => const NewProjectDialog(),
  );
}
