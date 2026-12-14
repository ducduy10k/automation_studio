import 'package:easy_localization/easy_localization.dart';
import 'package:file_picker/file_picker.dart';
import 'package:fluent_ui/fluent_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/database/database_provider.dart';
import '../../project_manager/providers/project_provider.dart';
import '../providers/settings_provider.dart';
import '../services/cli_shortcut_service.dart';

/// Application settings screen.
class SettingsScreen extends ConsumerStatefulWidget {
  const SettingsScreen({super.key});

  @override
  ConsumerState<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends ConsumerState<SettingsScreen> {
  bool _shortcutInstalled = false;
  bool _installing = false;
  final _appiumPortController = TextEditingController();

  @override
  void initState() {
    super.initState();
    _checkShortcut();
    _appiumPortController.text = ref.read(settingsProvider).appiumPort.toString();
  }

  @override
  void dispose() {
    _appiumPortController.dispose();
    super.dispose();
  }

  Future<void> _checkShortcut() async {
    final installed = await CliShortcutService.isInstalled();
    if (mounted) {
      setState(() => _shortcutInstalled = installed);
    }
  }

  Future<void> _installShortcut() async {
    setState(() => _installing = true);
    final success = await CliShortcutService.install();
    if (!mounted) return;
    setState(() => _installing = false);
    await _checkShortcut();
    if (!mounted) return;
    await displayInfoBar(
      context,
      builder: (context, close) {
        return InfoBar(
          title: Text(
            success ? 'Shortcut installed' : 'Installation failed',
          ),
          content: Text(
            success
                ? 'Open a new terminal to use the automation_studio command.'
                : 'Could not install the CLI shortcut. You may need administrator privileges.',
          ),
          severity: success ? InfoBarSeverity.success : InfoBarSeverity.error,
          onClose: close,
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final settings = ref.watch(settingsProvider);

    return ScaffoldPage(
      header: const PageHeader(title: Text('Settings')),
      content: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _SettingsSection(
              title: 'Appearance',
              children: [
                Text('Theme', style: FluentTheme.of(context).typography.bodyStrong),
                const SizedBox(height: 8),
                ComboBox<ThemeMode>(
                  value: settings.themeMode,
                  items: const [
                    ComboBoxItem(value: ThemeMode.system, child: Text('System')),
                    ComboBoxItem(value: ThemeMode.light, child: Text('Light')),
                    ComboBoxItem(value: ThemeMode.dark, child: Text('Dark')),
                  ],
                  onChanged: (mode) {
                    if (mode != null) {
                      ref.read(settingsProvider.notifier).setThemeMode(mode);
                    }
                  },
                ),
                const SizedBox(height: 16),
                Text('Language', style: FluentTheme.of(context).typography.bodyStrong),
                const SizedBox(height: 8),
                ComboBox<Locale>(
                  value: context.locale,
                  items: const [
                    ComboBoxItem(value: Locale('en'), child: Text('English')),
                    ComboBoxItem(value: Locale('vi'), child: Text('Tiếng Việt')),
                  ],
                  onChanged: (locale) {
                    if (locale != null) {
                      context.setLocale(locale);
                    }
                  },
                ),
              ],
            ),
            const SizedBox(height: 24),
            _SettingsSection(
              title: 'Command Line',
              children: [
                Text(
                  'Install the automation_studio shortcut in your PATH so you can run test cases from any terminal.',
                  style: FluentTheme.of(context).typography.body,
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Button(
                      onPressed: _shortcutInstalled || _installing ? null : _installShortcut,
                      child: _installing
                          ? const SizedBox(
                              width: 16,
                              height: 16,
                              child: ProgressRing(strokeWidth: 2),
                            )
                          : Text(_shortcutInstalled ? 'Installed' : 'Install CLI Shortcut'),
                    ),
                    const SizedBox(width: 12),
                    if (_shortcutInstalled)
                      const Icon(
                        FluentIcons.check_mark,
                        color: Colors.successPrimaryColor,
                        size: 20,
                      ),
                  ],
                ),
                const SizedBox(height: 8),
                Text(
                  'After installation, open a new terminal and run: automation_studio run <test-case.json> --profile default',
                  style: FluentTheme.of(context).typography.caption,
                ),
              ],
            ),
            const SizedBox(height: 24),
            _SettingsSection(
              title: 'Project',
              children: [
                Text('Default project location', style: FluentTheme.of(context).typography.bodyStrong),
                const SizedBox(height: 8),
                Row(
                  children: [
                    Expanded(
                      child: TextBox(
                        placeholder: 'No default location set',
                        readOnly: true,
                        controller: TextEditingController(text: settings.defaultProjectLocation),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Button(
                      child: const Text('Browse'),
                      onPressed: () async {
                        final result = await FilePicker.platform.getDirectoryPath();
                        if (result != null) {
                          ref.read(settingsProvider.notifier).setDefaultProjectLocation(result);
                        }
                      },
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                Text('defaultMobilePlatform'.tr(), style: FluentTheme.of(context).typography.bodyStrong),
                const SizedBox(height: 8),
                ComboBox<String>(
                  value: settings.defaultPlatform,
                  items: const [
                    ComboBoxItem(value: 'android', child: Text('Android')),
                    ComboBoxItem(value: 'ios', child: Text('iOS')),
                  ],
                  onChanged: (platform) {
                    if (platform != null) {
                      ref.read(settingsProvider.notifier).setDefaultPlatform(platform);
                    }
                  },
                ),
                const SizedBox(height: 16),
                Text('Appium port', style: FluentTheme.of(context).typography.bodyStrong),
                const SizedBox(height: 8),
                TextBox(
                  controller: _appiumPortController,
                  placeholder: '4723',
                  keyboardType: TextInputType.number,
                  onChanged: (value) {
                    final port = int.tryParse(value) ?? 4723;
                    ref.read(settingsProvider.notifier).setAppiumPort(port);
                  },
                ),
                const SizedBox(height: 4),
                Text(
                  'Port used to connect to or auto-start the local Appium server. Default is 4723.',
                  style: FluentTheme.of(context).typography.caption,
                ),
                const SizedBox(height: 16),
                Button(
                  child: const Text('Clear Recent Projects'),
                  onPressed: () async {
                    final db = ref.read(appDatabaseProvider);
                    await db.projectDao.clearRecentProjects();
                    ref.invalidate(recentProjectsProvider);
                  },
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _SettingsSection extends StatelessWidget {
  const _SettingsSection({required this.title, required this.children});

  final String title;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(title, style: FluentTheme.of(context).typography.subtitle),
            const SizedBox(height: 16),
            ...children,
          ],
        ),
      ),
    );
  }
}
