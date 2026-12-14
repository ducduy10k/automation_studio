import 'dart:convert';
import 'dart:io';

import 'package:flutter/services.dart' show rootBundle;
import 'package:logging/logging.dart' as logging;
import 'package:path/path.dart' as p;
import 'package:uuid/uuid.dart';

import '../../../core/interfaces/test_case.dart';
import '../../../core/storage/local_storage.dart';
import '../../../core/utils/slugify.dart';
import '../../object_repository/models/test_object.dart';
import '../../profiles/models/execution_profile.dart';
import '../models/project.dart';
import '../models/project_template.dart';

/// Creates projects from templates.
class ProjectTemplateService {
  ProjectTemplateService._();

  static final _logger = logging.Logger('ProjectTemplateService');

  /// Asset path to the bundled mobile demo APK.
  static const _exampleApkAsset = 'assets/examples/mobile_demo_app.apk';

  /// Relative path inside the project where the example APK is copied.
  static const _exampleApkProjectPath = 'apps/mobile_demo_app.apk';

  /// Creates a project at [parentPath] using the given [template].
  /// Returns the created [Project].
  static Future<Project> createProject({
    required String name,
    required String parentPath,
    required ProjectTemplate template,
    Map<String, String> defaultVariables = const {},
    bool includeExample = false,
  }) async {
    final safeName = _safeName(name);
    if (safeName.isEmpty) {
      throw ArgumentError('Project name cannot be empty after sanitization');
    }
    final projectPath = p.join(parentPath, safeName);
    _logger.info('Creating project at $projectPath');

    await LocalStorage.ensureDirectory(projectPath);

    final project = Project.create(
      name: name,
      path: projectPath,
      description: template.description,
      platforms: template.platforms.isEmpty
          ? ProjectPlatforms.all
          : template.platforms,
    );

    await _createFolderStructure(projectPath);
    await LocalStorage.writeJson(
      p.join(projectPath, 'project.json'),
      project.toJson(),
    );

    // If the user asked for a real mobile example, copy the bundled APK and
    // point the default profile to the local copy.
    String? exampleApkPath;
    if (includeExample && template.platforms.contains('mobile')) {
      exampleApkPath = await _copyExampleApk(projectPath);
      if (exampleApkPath != null) {
        defaultVariables = {...defaultVariables, 'appPath': exampleApkPath};
      }
    }

    if (defaultVariables.isNotEmpty) {
      await _writeDefaultProfile(projectPath, defaultVariables);
    }

    if (template.platforms.contains('web')) {
      if (template.id == 'example-web' || template.id == 'example-web-mobile') {
        await _writeWebExample(
          projectPath,
          baseUrl: defaultVariables['baseUrl'] ?? 'https://example.com',
        );
      }
    }

    if (template.platforms.contains('mobile')) {
      if (exampleApkPath != null) {
        await _writeRealMobileExample(
          projectPath,
          appPath: exampleApkPath,
        );
      } else if (template.id == 'example-mobile' ||
          template.id == 'example-web-mobile') {
        await _writeMobileExample(
          projectPath,
          appPath: defaultVariables['appPath'] ?? 'com.example.app',
          deviceName: defaultVariables['deviceName'] ?? 'Pixel 7',
        );
      }
    }

    await _writeReadme(projectPath, project);

    return project;
  }

  static Future<void> _writeDefaultProfile(
    String projectPath,
    Map<String, String> variables,
  ) async {
    final profile = ExecutionProfile.create(
      name: 'default',
      description: 'Default profile created with the project.',
      variables: variables,
    );
    await LocalStorage.writeJson(
      p.join(projectPath, 'Profiles', 'default.json'),
      profile.toJson(),
    );
  }

  static Future<void> _createFolderStructure(String projectPath) async {
    final folders = [
      'TestCases',
      'ObjectRepository',
      'TestSuites',
      'TestListeners',
      'DataFiles',
      'APIRequests',
      'Keywords',
      'Checkpoints',
      'Profiles',
      'Reports',
      'Include',
      'Plugins',
      'apps',
    ];
    for (final folder in folders) {
      await LocalStorage.ensureDirectory(p.join(projectPath, folder));
    }

    await _writeGitignore(projectPath);
    await _writeBuildGradle(projectPath);
    await _writeConsoleProperties(projectPath);
  }

  static Future<void> _writeGitignore(String projectPath) async {
    final file = File(p.join(projectPath, '.gitignore'));
    await file.writeAsString(
      <String>[
        '# Automation Studio project',
        '.cache/',
        'bin/',
        'Reports/*/',
        'Reports/*/**',
        '!Reports/.gitkeep',
        '*.log',
        '*.tmp',
        '.idea/',
        '.vscode/',
        'node_modules/',
        'build/',
        'dist/',
      ].join('\n'),
    );
  }

  static Future<void> _writeBuildGradle(String projectPath) async {
    final file = File(p.join(projectPath, 'build.gradle'));
    await file.writeAsString(
      <String>[
        'plugins {',
        "    id 'java'",
        '}',
        '',
        'repositories {',
        '    mavenCentral()',
        '}',
        '',
        'dependencies {',
        "    implementation 'org.seleniumhq.selenium:selenium-java:4.21.0'",
        "    implementation 'io.appium:java-client:9.2.2'",
        "    testImplementation 'org.junit.jupiter:junit-jupiter:5.10.2'",
        '}',
        '',
        'test {',
        '    useJUnitPlatform()',
        '}',
      ].join('\n'),
    );
  }

  static Future<void> _writeConsoleProperties(String projectPath) async {
    final file = File(p.join(projectPath, 'console.properties'));
    await file.writeAsString(
      <String>[
        '# Automation Studio execution settings',
        'execution.default.timeout=30',
        'execution.default.openReportAfterExecuting=false',
        'execution.default.quitDriversAfterExecutingTestCase=true',
        'execution.default.quitDriversAfterExecutingTestSuite=true',
      ].join('\n'),
    );
  }

  static Future<String?> _copyExampleApk(String projectPath) async {
    try {
      final data = await rootBundle.load(_exampleApkAsset);
      final dest = File(p.join(projectPath, _exampleApkProjectPath));
      await dest.create(recursive: true);
      await dest.writeAsBytes(data.buffer.asUint8List());
      _logger.info('Copied example APK to ${dest.path}');
      return dest.path;
    } on Exception catch (e, st) {
      _logger.warning('Failed to copy example APK: $e\n$st');
      return null;
    }
  }

  static Future<void> _writeWebExample(
    String projectPath, {
    String baseUrl = 'https://example.com',
  }) async {
    const object = TestObject(
      id: 'sample-search-input',
      name: 'Search Input',
      type: TestObjectType.web,
      folderPath: 'Web',
      locators: [
        LocatorEntry(strategy: 'cssSelector', value: 'input[name="q"]', priority: 1),
        LocatorEntry(strategy: 'xpath', value: '//input[@name="q"]', priority: 0),
      ],
      description: 'Search input on the example search page.',
    );

    final testCase = TestCase(
      id: const Uuid().v4(),
      name: 'Sample Web Search Test',
      description: 'Opens a browser, navigates to an example page, and verifies the search input is present.',
      tags: const ['web', 'sample'],
      steps: const [
        TestStep(
          id: 'step-1',
          keywordId: 'web.openBrowser',
          parameters: {'headless': false},
          comment: 'Launch the browser',
        ),
        TestStep(
          id: 'step-2',
          keywordId: 'web.navigateToUrl',
          parameters: {'url': '\${baseUrl}'},
          comment: 'Navigate to the default site',
        ),
        TestStep(
          id: 'step-3',
          keywordId: 'web.verifyElementPresent',
          objectId: 'sample-search-input',
          parameters: {'locator': 'input[name="q"]'},
          comment: 'Verify the search input is present',
        ),
        TestStep(
          id: 'step-4',
          keywordId: 'web.closeBrowser',
          comment: 'Close the browser',
        ),
      ],
    );

    await _writeObject(projectPath, object);
    await _writeTestCase(projectPath, testCase);
  }

  static Future<void> _writeMobileExample(
    String projectPath, {
    String appPath = 'com.example.app',
    String deviceName = 'Pixel 7',
  }) async {
    const object = TestObject(
      id: 'sample-app-button',
      name: 'Sample App Button',
      type: TestObjectType.mobile,
      folderPath: 'Mobile',
      locators: [
        LocatorEntry(strategy: 'accessibility id', value: 'sampleButton', priority: 1),
        LocatorEntry(strategy: 'xpath', value: '//android.widget.Button[@content-desc="sampleButton"]', priority: 0),
      ],
      description: 'A sample button in the mobile app.',
    );

    final testCase = TestCase(
      id: const Uuid().v4(),
      name: 'Sample Mobile Tap Test',
      description: 'Starts a mobile session and taps the sample button.',
      tags: const ['mobile', 'sample'],
      steps: [
        TestStep(
          id: 'step-1',
          keywordId: 'mobile.startApplication',
          parameters: {
            'platform': '\${mobilePlatform}',
            'appPath': '\${appPath}',
            'capabilities': {
              'deviceName': '\${deviceName}',
              'automationName': 'UiAutomator2',
            },
          },
          comment: 'Start the mobile application',
        ),
        const TestStep(
          id: 'step-2',
          keywordId: 'mobile.tap',
          objectId: 'sample-app-button',
          parameters: {
            'locator': 'sampleButton',
            'strategy': 'accessibility id',
          },
          comment: 'Tap the sample button',
        ),
        const TestStep(
          id: 'step-3',
          keywordId: 'mobile.takeScreenshot',
          outputVariable: 'screenshot',
          comment: 'Capture a screenshot',
        ),
        const TestStep(
          id: 'step-4',
          keywordId: 'mobile.closeSession',
          comment: 'Close the mobile session',
        ),
      ],
    );

    await _writeObject(projectPath, object);
    await _writeTestCase(projectPath, testCase);
  }

  /// Writes the full mobile login example using the bundled demo APK.
  static Future<void> _writeRealMobileExample(
    String projectPath, {
    required String appPath,
  }) async {
    const usernameObject = TestObject(
      id: 'username-input',
      name: 'Username Input',
      type: TestObjectType.mobile,
      folderPath: 'Login',
      locators: [
        LocatorEntry(strategy: 'accessibility id', value: 'username_input', priority: 0),
      ],
      description: 'Username text field on the login screen.',
    );
    const passwordObject = TestObject(
      id: 'password-input',
      name: 'Password Input',
      type: TestObjectType.mobile,
      folderPath: 'Login',
      locators: [
        LocatorEntry(strategy: 'accessibility id', value: 'password_input', priority: 0),
      ],
      description: 'Password text field on the login screen.',
    );
    const loginButtonObject = TestObject(
      id: 'login-button',
      name: 'Login Button',
      type: TestObjectType.mobile,
      folderPath: 'Login',
      locators: [
        LocatorEntry(strategy: 'accessibility id', value: 'login_button', priority: 0),
      ],
      description: 'Login submit button on the login screen.',
    );
    const messageObject = TestObject(
      id: 'login-message',
      name: 'Login Message',
      type: TestObjectType.mobile,
      folderPath: 'Login',
      locators: [
        LocatorEntry(strategy: 'accessibility id', value: 'login_message', priority: 0),
      ],
      description: 'Success or error message displayed after login attempt.',
    );

    final testCase = TestCase(
      id: const Uuid().v4(),
      name: 'Mobile Login Example',
      description:
          'Launches the bundled mobile demo app, logs in with admin/123456, and verifies the success message.',
      tags: const ['mobile', 'sample', 'login'],
      profile: 'default',
      steps: [
        TestStep(
          id: 'step-1',
          keywordId: 'mobile.startApplication',
          parameters: {
            'platform': 'Android',
            'appPath': appPath,
            'capabilities': {
              'automationName': 'UiAutomator2',
            },
          },
          comment: 'Launch the bundled mobile demo app on Android',
        ),
        const TestStep(
          id: 'step-2',
          keywordId: 'mobile.setText',
          objectId: 'username-input',
          parameters: {
            'text': 'admin',
            'locator': 'username_input',
            'strategy': 'accessibility id',
          },
          comment: 'Enter username',
        ),
        const TestStep(
          id: 'step-3',
          keywordId: 'mobile.setText',
          objectId: 'password-input',
          parameters: {
            'text': '123456',
            'locator': 'password_input',
            'strategy': 'accessibility id',
          },
          comment: 'Enter password',
        ),
        const TestStep(
          id: 'step-4',
          keywordId: 'mobile.tap',
          objectId: 'login-button',
          parameters: {
            'locator': 'login_button',
            'strategy': 'accessibility id',
          },
          comment: 'Tap the login button',
        ),
        const TestStep(
          id: 'step-5',
          keywordId: 'mobile.verifyElementText',
          objectId: 'login-message',
          parameters: {
            'text': 'Login successful! Welcome, admin.',
            'locator': 'login_message',
            'strategy': 'accessibility id',
          },
          comment: 'Verify the success message is shown',
        ),
        const TestStep(
          id: 'step-6',
          keywordId: 'mobile.takeScreenshot',
          outputVariable: 'screenshot',
          comment: 'Capture a screenshot of the logged-in screen',
        ),
        const TestStep(
          id: 'step-7',
          keywordId: 'mobile.closeApplication',
          comment: 'Close the app and end the session',
        ),
      ],
    );

    await _writeObject(projectPath, usernameObject);
    await _writeObject(projectPath, passwordObject);
    await _writeObject(projectPath, loginButtonObject);
    await _writeObject(projectPath, messageObject);
    await _writeTestCase(projectPath, testCase);
  }

  static Future<void> _writeObject(String projectPath, TestObject object) async {
    final dir = Directory(p.join(projectPath, 'ObjectRepository'));
    await dir.create(recursive: true);
    final file = File(p.join(dir.path, '${object.name}.json'));
    await file.writeAsString(
      const JsonEncoder.withIndent('  ').convert(object.toJson()),
    );
  }

  static Future<void> _writeTestCase(String projectPath, TestCase testCase) async {
    final dir = Directory(p.join(projectPath, 'TestCases'));
    await dir.create(recursive: true);
    final fileName = '${slugify(testCase.name)}.json';
    final file = File(p.join(dir.path, fileName));
    await file.writeAsString(
      const JsonEncoder.withIndent('  ').convert(testCase.toJson()),
    );
  }

  static Future<void> _writeReadme(String projectPath, Project project) async {
    final file = File(p.join(projectPath, 'README.md'));
    final buffer = StringBuffer()
      ..writeln('# ${project.name}')
      ..writeln()
      ..writeln(project.description ?? 'Automation Studio project.')
      ..writeln()
      ..writeln('## Platforms')
      ..writeln(project.platforms.map((p) => '- $p').join('\n'))
      ..writeln()
      ..writeln('## Folder Structure')
      ..writeln('- Profiles: environment and execution profiles')
      ..writeln('- TestCases: test case definitions')
      ..writeln('- ObjectRepository: shared test objects and locators')
      ..writeln('- TestSuites: test suite definitions')
      ..writeln('- DataFiles: test data files')
      ..writeln('- Checkpoints: verification baseline snapshots')
      ..writeln('- Keywords: custom keyword scripts')
      ..writeln('- TestListeners: event listeners and hooks')
      ..writeln('- Reports: execution reports and logs')
      ..writeln('- Include: included files and shared resources')
      ..writeln('- Plugins: external plugin libraries')
      ..writeln('- apps: bundled mobile application binaries')
      ..writeln('')
      ..writeln('## Configuration files')
      ..writeln('- .gitignore: ignored files for version control')
      ..writeln('- build.gradle: Java plugin and dependency build file')
      ..writeln('- console.properties: execution console settings')
      ..writeln()
      ..writeln('## Running without the Flutter UI')
      ..writeln()
      ..writeln('1. Build the Java runner (one time):')
      ..writeln('   cd /path/to/automation_studio/tools/groovy-runner')
      ..writeln('   mvn clean package')
      ..writeln()
      ..writeln('2. Export test cases to Groovy scripts:')
      ..writeln('   dart bin/automation_studio.dart export --project .')
      ..writeln()
      ..writeln('3. Run a Groovy script directly:')
      ..writeln(r"""   /path/to/automation_studio/tools/groovy-runner/run.sh \\""")
      ..writeln(r"""     --script Scripts/<test-case>/<test-case>.groovy \\""")
      ..writeln(r"""     --objects ObjectRepository \\""")
      ..writeln('     --variables Profiles/default.json')
      ..writeln()
      ..writeln('This runs the test through the Java runner without starting the Flutter IDE.');
    await file.writeAsString(buffer.toString());
  }

  static String _safeName(String name) {
    return name
        .trim()
        .replaceAll(RegExp(r'[^\p{L}\p{N}\s-]', unicode: true), '')
        .replaceAll(RegExp(r'\s+'), '_');
  }
}
