import 'package:fluent_ui/fluent_ui.dart';
import 'package:flutter/material.dart' show Icons;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path/path.dart' as p;

import '../../../engines/web/web_automation_engine.dart';
import '../../../features/project_manager/providers/project_provider.dart';
import '../models/test_object.dart';
import '../providers/object_editor_provider.dart';
import '../services/object_usage_finder.dart';
import '../services/object_validation_service.dart';

/// Editor tab for a single Test Object.
class TestObjectEditorScreen extends ConsumerWidget {
  const TestObjectEditorScreen({
    super.key,
    required this.filePath,
  });

  final String filePath;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final asyncState = ref.watch(objectEditorProvider(filePath));

    return ScaffoldPage(
      content: asyncState.when(
        data: (state) => TestObjectEditorBody(filePath: filePath, state: state),
        loading: () => const Center(child: ProgressRing()),
        error: (error, _) => Center(child: Text('Lỗi: $error')),
      ),
    );
  }
}

class TestObjectEditorBody extends ConsumerStatefulWidget {
  const TestObjectEditorBody({
    super.key,
    required this.filePath,
    required this.state,
  });

  final String filePath;
  final ObjectEditorState state;

  @override
  ConsumerState<TestObjectEditorBody> createState() => _TestObjectEditorBodyState();
}

class _TestObjectEditorBodyState extends ConsumerState<TestObjectEditorBody> {
  late TextEditingController _nameController;
  late TextEditingController _descriptionController;
  late TextEditingController _folderPathController;

  @override
  void initState() {
    super.initState();
    _syncControllers(widget.state.object);
  }

  @override
  void didUpdateWidget(covariant TestObjectEditorBody oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.state.object?.id != widget.state.object?.id) {
      _disposeControllers();
      _syncControllers(widget.state.object);
    } else {
      _updateControllerValues(widget.state.object);
    }
  }

  @override
  void dispose() {
    _disposeControllers();
    super.dispose();
  }

  void _syncControllers(TestObject? object) {
    _nameController = TextEditingController(text: object?.name ?? '');
    _descriptionController =
        TextEditingController(text: object?.description ?? '');
    _folderPathController = TextEditingController(
      text: object?.folderPath.isEmpty == true
          ? 'Object Repository'
          : object?.folderPath ?? 'Object Repository',
    );
  }

  void _updateControllerValues(TestObject? object) {
    if (object == null) return;
    if (_nameController.text != object.name) {
      _nameController.text = object.name;
    }
    final description = object.description ?? '';
    if (_descriptionController.text != description) {
      _descriptionController.text = description;
    }
    final folderPath = object.folderPath.isEmpty
        ? 'Object Repository'
        : object.folderPath;
    if (_folderPathController.text != folderPath) {
      _folderPathController.text = folderPath;
    }
  }

  void _disposeControllers() {
    _nameController.dispose();
    _descriptionController.dispose();
    _folderPathController.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = FluentTheme.of(context);
    final object = widget.state.object;
    if (object == null) {
      return const Center(child: Text('Chưa tải đối tượng'));
    }

    return Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header
          Row(
            children: [
              Text(
                '${object.name}${widget.state.isDirty ? ' *' : ''}',
                style: theme.typography.title,
              ),
              const Spacer(),
              Button(
                onPressed: object.type == TestObjectType.web
                    ? () => _validateObject(context, object)
                    : null,
                child: const Row(
                  children: [
                    Icon(Icons.check_circle_outline, size: 16),
                    SizedBox(width: 6),
                    Text('Kiểm tra'),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Button(
                onPressed: object.type == TestObjectType.web
                    ? () => _highlightObject(context, object)
                    : null,
                child: const Row(
                  children: [
                    Icon(Icons.highlight, size: 16),
                    SizedBox(width: 6),
                    Text('Làm nổi bật'),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Button(
                onPressed: () => _showFindUsages(context, ref, object),
                child: const Row(
                  children: [
                    Icon(Icons.search, size: 16),
                    SizedBox(width: 6),
                    Text('Tìm dùng'),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Button(
                onPressed: widget.state.isDirty
                    ? () => ref.read(objectEditorProvider(widget.filePath).notifier).save()
                    : null,
                child: const Row(
                  children: [
                    Icon(Icons.save, size: 16),
                    SizedBox(width: 6),
                    Text('Lưu'),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),

          // Basic info
          Row(
            children: [
              Expanded(
                child: InfoLabel(
                  label: 'Tên đối tượng',
                  child: TextBox(
                    controller: _nameController,
                    maxLines: 1,
                    onChanged: (value) => _updateObject(ref, object.copyWith(name: value)),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              SizedBox(
                width: 160,
                child: InfoLabel(
                  label: 'Loại đối tượng',
                  child: ComboBox<TestObjectType>(
                    value: object.type,
                    items: TestObjectType.values.map((type) {
                      return ComboBoxItem(
                        value: type,
                        child: Text(_objectTypeLabel(type)),
                      );
                    }).toList(),
                    onChanged: (value) {
                      if (value != null) {
                        _updateObject(ref, object.copyWith(type: value));
                      }
                    },
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          InfoLabel(
            label: 'Mô tả',
            child: TextBox(
              controller: _descriptionController,
              maxLines: 2,
              onChanged: (value) => _updateObject(ref, object.copyWith(description: value)),
            ),
          ),
          const SizedBox(height: 12),
          InfoLabel(
            label: 'Đường dẫn kho',
            child: TextBox(
              controller: _folderPathController,
              readOnly: true,
            ),
          ),
          const SizedBox(height: 24),

          // Locators
          Text('Bộ định vị', style: theme.typography.bodyStrong),
          const SizedBox(height: 8),
          Expanded(
            child: _LocatorList(filePath: widget.filePath, object: object),
          ),
        ],
      ),
    );
  }

  void _updateObject(WidgetRef ref, TestObject object) {
    ref.read(objectEditorProvider(widget.filePath).notifier).updateObject(object);
  }

  Future<String?> _promptUrl(BuildContext context, String title) async {
    final controller = TextEditingController();
    final result = await showDialog<String?>(
      context: context,
      builder: (context) => ContentDialog(
        title: Text(title),
        content: TextBox(
          controller: controller,
          placeholder: 'https://example.com',
          autofocus: true,
        ),
        actions: [
          Button(
            onPressed: () => Navigator.pop(context, null),
            child: const Text('Hủy'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, controller.text.trim()),
            child: const Text('Đi'),
          ),
        ],
      ),
    );
    controller.dispose();
    return result;
  }

  Future<void> _validateObject(BuildContext context, TestObject object) async {
    final url = await _promptUrl(context, 'Kiểm tra "${object.name}"');
    if (url == null || url.isEmpty) return;
    if (!context.mounted) return;

    final service = ObjectValidationService();
    ObjectValidationResult? result;
    String? error;
    try {
      result = await service.validate(object, url);
    } on Exception catch (e) {
      error = e.toString();
    }
    if (!context.mounted) return;

    await showDialog(
      context: context,
      builder: (context) => ContentDialog(
        title: Text('Kết quả kiểm tra — ${object.name}'),
        content: SizedBox(
          width: 360,
          child: error != null
              ? Text('Kiểm tra thất bại:\n$error')
              : result == null
                  ? const Text('Không có kết quả trả về.')
                  : Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          result.found
                              ? 'Tìm thấy ${result.matchCount} phần tử.'
                              : 'Không có phần tử nào khớp.',
                          style: FluentTheme.of(context).typography.bodyStrong,
                        ),
                        const SizedBox(height: 8),
                        Text('Chiến lược: ${result.locatorStrategy ?? '-'}'),
                        Text('Bộ định vị: ${result.locatorValue ?? '-'}'),
                      ],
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

  Future<void> _highlightObject(BuildContext context, TestObject object) async {
    final url = await _promptUrl(context, 'Làm nổi bật "${object.name}"');
    if (url == null || url.isEmpty) return;
    if (!context.mounted) return;

    final service = ObjectValidationService();
    WebAutomationEngine? engine;
    String? error;
    try {
      engine = await service.highlight(object, url);
    } on Exception catch (e) {
      error = e.toString();
    }
    if (!context.mounted) return;

    await showDialog(
      context: context,
      builder: (context) => ContentDialog(
        title: Text('Làm nổi bật — ${object.name}'),
        content: SizedBox(
          width: 360,
          child: error != null
              ? Text('Làm nổi bật thất bại:\n$error')
              : const Text(
                  'Trình duyệt đang mở và phần tử đã được làm nổi bật. '
                  'Đóng hộp thoại này để đóng trình duyệt.',
                ),
        ),
        actions: [
          Button(
            onPressed: () async {
              Navigator.pop(context);
              await engine?.dispose();
            },
            child: const Text('Đóng trình duyệt'),
          ),
        ],
      ),
    );
  }

  Future<void> _showFindUsages(BuildContext context, WidgetRef ref, TestObject object) async {
    final project = ref.read(currentProjectProvider);
    if (project == null) return;

    final usages = await findObjectUsages(project.path, object.id);
    if (!context.mounted) return;

    await showDialog(
      context: context,
      builder: (context) => ContentDialog(
        title: Text('Nơi dùng "${object.name}"'),
        content: SizedBox(
          width: 520,
          height: 320,
          child: usages.isEmpty
              ? const Center(child: Text('Đối tượng này chưa được dùng trong test case nào.'))
              : ListView.builder(
                  itemCount: usages.length,
                  itemBuilder: (context, index) {
                    final usage = usages[index];
                    return ListTile(
                      title: Text(usage.testCaseName),
                      subtitle: Text(
                        '${usage.listType} step ${usage.stepIndex + 1} • ${usage.keywordId}',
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
}

class _LocatorList extends ConsumerStatefulWidget {
  const _LocatorList({
    required this.filePath,
    required this.object,
  });

  final String filePath;
  final TestObject object;

  @override
  ConsumerState<_LocatorList> createState() => _LocatorListState();
}

class _LocatorListState extends ConsumerState<_LocatorList> {
  final _controllers = <int, TextEditingController>{};

  @override
  void initState() {
    super.initState();
    _syncControllers(widget.object.locators);
  }

  @override
  void didUpdateWidget(covariant _LocatorList oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.object.id != widget.object.id) {
      _disposeControllers();
      _syncControllers(widget.object.locators);
      return;
    }

    final oldLen = oldWidget.object.locators.length;
    final newLen = widget.object.locators.length;
    if (newLen > oldLen) {
      for (var i = oldLen; i < newLen; i++) {
        _controllers[i] = TextEditingController(
          text: widget.object.locators[i].value,
        );
      }
    } else if (newLen < oldLen) {
      for (var i = newLen; i < oldLen; i++) {
        _controllers.remove(i)?.dispose();
      }
      // Re-sync remaining controllers in case removal shifted indices.
      _syncControllers(widget.object.locators);
    } else {
      for (var i = 0; i < newLen; i++) {
        final value = widget.object.locators[i].value;
        final controller = _controllers[i];
        if (controller != null && controller.text != value) {
          controller.text = value;
        }
      }
    }
  }

  @override
  void dispose() {
    _disposeControllers();
    super.dispose();
  }

  void _syncControllers(List<LocatorEntry> locators) {
    _controllers.clear();
    for (var i = 0; i < locators.length; i++) {
      _controllers[i] = TextEditingController(text: locators[i].value);
    }
  }

  void _disposeControllers() {
    for (final controller in _controllers.values) {
      controller.dispose();
    }
    _controllers.clear();
  }

  @override
  Widget build(BuildContext context) {
    final theme = FluentTheme.of(context);
    final notifier = ref.read(objectEditorProvider(widget.filePath).notifier);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          child: ListView.builder(
            itemCount: widget.object.locators.length,
            itemBuilder: (context, index) {
              final locator = widget.object.locators[index];
              final isPrimary = locator.priority > 0;
              final controller = _controllers[index] ??
                  TextEditingController(text: locator.value);
              _controllers[index] = controller;

              return Card(
                margin: const EdgeInsets.only(bottom: 8),
                child: Padding(
                  padding: const EdgeInsets.all(12),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          if (isPrimary)
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                              decoration: BoxDecoration(
                                color: theme.accentColor,
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: const Text(
                                'CHÍNH',
                                style: TextStyle(fontSize: 10, color: Colors.white),
                              ),
                            )
                          else
                            Button(
                              onPressed: () => notifier.setPrimaryLocator(index),
                              child: const Text('Đặt chính'),
                            ),
                          const Spacer(),
                          IconButton(
                            icon: const Icon(Icons.delete_outline, size: 18),
                            onPressed: () => notifier.removeLocator(index),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      Row(
                        children: [
                          SizedBox(
                            width: 140,
                            child: ComboBox<String>(
                              value: locator.strategy,
                              items: _locatorStrategiesForType(widget.object.type).map((s) {
                                return ComboBoxItem(value: s, child: Text(s));
                              }).toList(),
                              onChanged: (value) {
                                if (value != null) {
                                  notifier.updateLocator(
                                    index,
                                    locator.copyWith(strategy: value),
                                  );
                                }
                              },
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: TextBox(
                              controller: controller,
                              placeholder: _locatorPlaceholder(locator.strategy, widget.object.type),
                              onChanged: (value) => notifier.updateLocator(
                                index,
                                locator.copyWith(value: value),
                              ),
                            ),
                          ),
                          const SizedBox(width: 6),
                          IconButton(
                            icon: const Icon(Icons.help_outline, size: 18),
                            onPressed: () => _showLocatorHelp(context, widget.object.type),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
        ),
        const SizedBox(height: 8),
        Button(
          onPressed: notifier.addLocator,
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
    );
  }

  Future<void> _showLocatorHelp(BuildContext context, TestObjectType type) async {
    await showDialog(
      context: context,
      builder: (context) => ContentDialog(
        title: const Text('Hướng dẫn chiến lược định vị'),
        content: SizedBox(
          width: 520,
          height: 420,
          child: ListView(
            children: _locatorHelpTilesForType(type),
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
}

class _LocatorHelpTile extends StatelessWidget {
  const _LocatorHelpTile({
    required this.strategy,
    required this.description,
    required this.example,
  });

  final String strategy;
  final String description;
  final String example;

  @override
  Widget build(BuildContext context) {
    final theme = FluentTheme.of(context);
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            strategy,
            style: theme.typography.bodyStrong,
          ),
          const SizedBox(height: 2),
          Text(description),
          const SizedBox(height: 2),
          Text(
            'Example: $example',
            style: theme.typography.caption?.copyWith(
              color: theme.accentColor,
            ),
          ),
        ],
      ),
    );
  }
}

String _objectTypeLabel(TestObjectType type) {
  switch (type) {
    case TestObjectType.web:
      return 'Web';
    case TestObjectType.mobile:
      return 'Mobile';
    case TestObjectType.desktop:
      return 'Desktop';
    case TestObjectType.api:
      return 'API';
  }
}

List<String> _locatorStrategiesForType(TestObjectType type) {
  switch (type) {
    case TestObjectType.mobile:
      return const [
        'accessibility id',
        'id',
        'xpath',
        'class name',
        'name',
        'android uiautomator',
        'ios predicate string',
        'ios class chain',
      ];
    case TestObjectType.web:
    case TestObjectType.desktop:
    case TestObjectType.api:
      return const [
        'cssSelector',
        'xpath',
        'id',
        'name',
        'tagName',
        'className',
        'text',
        'partialText',
        'ariaRole',
        'accessibleName',
        'attribute',
      ];
  }
}

String _locatorPlaceholder(String strategy, TestObjectType type) {
  if (type == TestObjectType.mobile) {
    switch (strategy) {
      case 'accessibility id':
        return 'e.g. login-button';
      case 'id':
        return 'resource-id or element id';
      case 'xpath':
        return '//android.widget.Button[@text="Login"]';
      case 'class name':
        return 'android.widget.Button';
      case 'name':
        return 'element name';
      case 'android uiautomator':
        return 'new UiSelector().text("Login")';
      case 'ios predicate string':
        return 'type == "XCUIElementTypeButton" && label == "Login"';
      case 'ios class chain':
        return '**/XCUIElementTypeButton[`label == "Login"`]';
      default:
        return 'Locator value';
    }
  }

  switch (strategy) {
    case 'attribute':
      return 'e.g. test_id="login-submit-btn"';
    case 'xpath':
      return '//div[@class="example"]';
    case 'id':
      return 'element-id';
    case 'name':
      return 'element-name';
    case 'className':
      return 'css-class-name';
    case 'tagName':
      return 'button';
    case 'text':
      return 'Exact visible text';
    case 'partialText':
      return 'Partial visible text';
    case 'ariaRole':
      return 'button';
    case 'accessibleName':
      return 'aria-label value';
    case 'cssSelector':
    default:
      return 'Locator value';
  }
}

List<Widget> _locatorHelpTilesForType(TestObjectType type) {
  if (type == TestObjectType.mobile) {
    return const [
      _LocatorHelpTile(
        strategy: 'accessibility id',
        description: 'Appium Accessibility ID / content-desc / accessibilityLabel.',
        example: 'login-button',
      ),
      _LocatorHelpTile(
        strategy: 'id',
        description: 'Native element id (Android resource-id or iOS identifier).',
        example: 'com.example.app:id/login-button',
      ),
      _LocatorHelpTile(
        strategy: 'xpath',
        description: 'XML Path expression against the native hierarchy.',
        example: '//android.widget.Button[@text="Login"]',
      ),
      _LocatorHelpTile(
        strategy: 'class name',
        description: 'Native class name (Android) or XCUI element type (iOS).',
        example: 'android.widget.Button',
      ),
      _LocatorHelpTile(
        strategy: 'name',
        description: 'Element name / text value.',
        example: 'Login',
      ),
      _LocatorHelpTile(
        strategy: 'android uiautomator',
        description: 'Android UiAutomator2 selector.',
        example: 'new UiSelector().resourceId("login")',
      ),
      _LocatorHelpTile(
        strategy: 'ios predicate string',
        description: 'iOS NSPredicate locator for XCUITest.',
        example: 'type == "XCUIElementTypeButton" && label == "Login"',
      ),
      _LocatorHelpTile(
        strategy: 'ios class chain',
        description: 'iOS class chain locator for XCUITest.',
        example: '**/XCUIElementTypeButton[`label == "Login"`]',
      ),
    ];
  }

  return const [
    _LocatorHelpTile(
      strategy: 'cssSelector',
      description: 'Standard CSS selector.',
      example: '#login-button .btn-primary',
    ),
    _LocatorHelpTile(
      strategy: 'xpath',
      description: 'XML Path expression.',
      example: '//button[@id="login"]',
    ),
    _LocatorHelpTile(
      strategy: 'id',
      description: 'Element id attribute.',
      example: 'login-button',
    ),
    _LocatorHelpTile(
      strategy: 'name',
      description: 'Element name attribute.',
      example: 'username',
    ),
    _LocatorHelpTile(
      strategy: 'tagName',
      description: 'HTML tag name.',
      example: 'button',
    ),
    _LocatorHelpTile(
      strategy: 'className',
      description: 'CSS class name.',
      example: 'btn-primary',
    ),
    _LocatorHelpTile(
      strategy: 'text',
      description: 'Exact visible text content.',
      example: 'Sign in',
    ),
    _LocatorHelpTile(
      strategy: 'partialText',
      description: 'Partial visible text content.',
      example: 'Sign',
    ),
    _LocatorHelpTile(
      strategy: 'ariaRole',
      description: 'ARIA role attribute.',
      example: 'navigation',
    ),
    _LocatorHelpTile(
      strategy: 'accessibleName',
      description: 'ARIA label or labelledby value.',
      example: 'Main menu',
    ),
    _LocatorHelpTile(
      strategy: 'attribute',
      description: 'Any HTML attribute. Enter as key="value".',
      example: 'test_id="login-submit-btn"',
    ),
  ];
}
