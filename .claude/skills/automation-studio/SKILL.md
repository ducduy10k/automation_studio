---
name: automation-studio
description: Use this skill when working with the Automation Studio project — a Flutter-based automation testing IDE with a Groovy/Java execution runtime. Covers project structure, adding test case models, generating Groovy scripts, running tests through the Java runner, and UI features like object repository, test suites, and execution profiles.
---

# Automation Studio

## Overview

Automation Studio is a cross-platform automation testing IDE built with Flutter and Dart. The application manages test projects through a desktop UI, while all actual test execution is delegated to a standalone Groovy/Java runner.

**Core principle**: Flutter controls the UI, project state, and file generation. The Groovy runner performs all automation keyword execution.

## User Profiles

Automation Studio serves two distinct user types:

1. **IDE Developer** — builds the Automation Studio IDE itself (the Flutter desktop app distributed as `.exe`, `.dmg`, `.AppImage`, etc.).
2. **Automation Author** — uses the shipped IDE to create automation projects. An author writes test cases in the UI and later wants to **build** the project into a runnable package that can be executed without the IDE.

### Author Workflow

| Phase | Mode | Entry Point | Notes |
|-------|------|-------------|-------|
| Authoring | UI | Flutter IDE | Write test cases, object repository, profiles |
| Quick run | UI | Flutter IDE | `Run` button generates Groovy and invokes Java runner |
| Production build | Non-UI | CLI | `automation_studio build --project .` produces an optimized, distributable package |
| Production run | Non-UI | CLI | Run the built package via shell script, no Flutter overhead |

### Current Support

- ✅ Flutter IDE for authoring and quick UI runs
- ✅ Standalone Java runner for execution
- ✅ `export` command to generate `.groovy` scripts
- ✅ `build` command to package a project, runner JAR, profiles, and launcher scripts
- ✅ Test suite export to master Groovy scripts
- ✅ Build button in the IDE toolbar
- ✅ Optional zip archive output
- ✅ Profile selection during build

## Architecture

```
Flutter UI / State Management
        │
        ▼
TestCase, TestObject, TestSuite, ExecutionProfile models (JSON on disk)
        │
        ▼
GroovyCodeGenerator  ──►  test.groovy
        │
        ▼
GroovyTestRunner  ──►  java -jar tools/groovy-runner/target/groovy-runner-0.1.0.jar
        │
        ▼
Selenium / Appium drivers inside the Java runtime
```

- **Models** live in `lib/core/interfaces/` and `lib/features/*/models/`.
- **UI** lives in `lib/app/` and `lib/features/*/screens/`.
- **Runtime / bridge** lives in `lib/runtime/`.
- **Java runner** lives in `tools/groovy-runner/`.

## Project Structure

| Path | Purpose |
|------|---------|
| `lib/app/` | Workbench, theme, navigation, menu bar |
| `lib/core/` | Shared models, events, errors, storage, database |
| `lib/engines/` | Dart-side automation helpers used by spy/validation (not test execution) |
| `lib/features/object_repository/` | Test objects, locators, spy/editor |
| `lib/features/test_cases/` | Test case designer and provider |
| `lib/features/test_suites/` | Test suite management |
| `lib/features/profiles/` | Execution profiles / global variables |
| `lib/features/project_manager/` | Project creation, explorer, templates |
| `lib/features/reports/` | Test run history and logs |
| `lib/runtime/` | Test runner, Groovy generator, keyword registry |
| `tools/groovy-runner/` | Java/Groovy runtime and keyword commands |

## When to Use This Skill

Use this skill when the user asks about:

- Creating or modifying test case models (`TestCase`, `TestStep`)
- Adding new automation keywords
- Generating or editing Groovy scripts
- Running tests through the Java runner
- Working with object repository, test suites, or execution profiles
- Project templates and folder structure
- Removing external-runtime branding or keeping the runner generic

## Core Capabilities

### 1. Test Execution Flow

All test cases ultimately become Groovy scripts before execution:

1. `TestRunner.runTestCase()` is called from the UI.
2. If `scriptLanguage == ScriptLanguage.keywordDriven`, `GroovyCodeGenerator` converts steps to a Groovy script.
3. `GroovyTestRunner` writes:
   - `test.groovy` — the generated or user-provided script
   - `objects.json` — object repository entries
   - `variables.json` — profile/execution variables
4. The runner spawns `java -jar` and parses JSON events from stdout.

### 2. Keyword-Driven to Groovy Mapping

The generator (`lib/runtime/generators/groovy_code_generator.dart`) produces real Groovy scripts that import and call the runtime classes directly:

```groovy
import com.automationstudio.groovy.model.FailureHandling
import com.automationstudio.groovy.webui.WebUI
import static com.automationstudio.groovy.ObjectRepository.findTestObject

WebUI.openBrowser('https://example.com')
WebUI.setText(findTestObject('Login/username'), vars.username)
WebUI.click(findTestObject('Login/btn_login'), FailureHandling.STOP_ON_FAILURE)
def screenshot = WebUI.takeScreenshot()
```

Bindings available inside Groovy scripts:

- `WebUI.*` — web automation keywords
- `Mobile.*` — mobile automation keywords
- `findTestObject('folder/name')` — resolve a test object from the repository
- `vars` — map of profile/execution variables
- `GlobalVariable` — alias for `vars`
- `log` — logger (`log.info`, `log.success`, `log.warn`, `log.error`)

Use `${variableName}` in string step parameters to generate `vars.variableName` references.

### 3. Adding a New Built-in Keyword

1. Add the keyword class to `lib/engines/web/web_keywords.dart` or `lib/engines/mobile/mobile_keywords.dart`.
2. Implement the `Keyword` interface with `id`, `displayName`, `category`, `parameters`, and `execute`.
3. Register it in the corresponding `Map<String, Keyword>` exported by the file.
4. Add the matching static method in `tools/groovy-runner/src/main/java/.../webui/WebUI.java` or `.../mobile/Mobile.java`.

Keyword IDs in the UI use namespaces `web.*` and `mobile.*`.

### 4. Groovy Script Imports

Generated keyword-driven scripts automatically include the required imports for `FailureHandling`, `WebUI`, `Mobile`, and `findTestObject`.

The `TestCase.imports` field exists for users who author raw Groovy scripts and need additional imports. Imports are prepended to the script before execution when non-empty.

### 5. Object Repository

Test objects are stored as JSON files in the project's `ObjectRepository/` folder. Each object has:

- `id` — unique identifier used by the runner
- `name` — display name
- `type` — `web`, `mobile`, `desktop`, or `api`
- `folderPath` — UI organization only
- `locators` — ordered list of `LocatorEntry` with `strategy`, `value`, and `priority`
- `properties` — additional string metadata

The runner resolves locators by strategy names such as `xpath`, `cssSelector`, `id`, `name`, `className`, etc.

### 6. Project Templates

Templates are defined in `lib/features/project_manager/models/project_template.dart` and created by `ProjectTemplateService`. A new project receives folders:

```
TestCases/
ObjectRepository/
TestSuites/
TestListeners/
DataFiles/
Keywords/
Checkpoints/
Profiles/
Reports/
Include/
Plugins/
```

### 7. Building a Project for Distribution

Authors can build a project into a self-contained package that runs without the Flutter IDE. The build command is available in the IDE toolbar and from the CLI.

```bash
dart bin/automation_studio.dart build --project /path/to/project --output ./dist
```

Options:

- `--output <dir>` — output directory (default: `<project>/dist`)
- `--profile <name>` — include only specific profiles (repeatable)
- `--zip` — archive the output to `<output>.zip`
- `--runner-jar <path>` — use a custom runner JAR

The output package contains:

- Exported `.groovy` scripts from `TestCases/`
- Exported suite master scripts in `Scripts/Suites/`
- `ObjectRepository/` assets
- Selected `Profiles/` variables
- The Java runner fat JAR
- `run.sh` and `run.bat` launcher scripts
- `build.json` metadata

Run the built package directly:

```bash
# Run a single test case
./dist/run.sh Scripts/<folder>/<test-case>.groovy [profile]

# Run a test suite
./dist/run.sh Scripts/Suites/<suite>.groovy [profile]
```

### 8. Running the Java Runner

Build the runner once before executing tests:

```bash
cd tools/groovy-runner
mvn clean package
```

The fat JAR is produced at `tools/groovy-runner/target/groovy-runner-0.1.0.jar`.

#### Running without the Flutter UI

For CI/CD or production runs, export test cases to `.groovy` files and run them directly:

```bash
# Export all test cases from a project
dart bin/automation_studio.dart export --project /path/to/project

# Run a single exported script
./tools/groovy-runner/run.sh \
  --script /path/to/project/Scripts/<folder>/<test-case>.groovy \
  --objects /path/to/project/ObjectRepository \
  --variables /path/to/project/Profiles/default.json
```

The Flutter IDE is only an editor; the Java runner performs all execution and can run independently.

For a packaged build, use the launcher script produced by the `build` command instead of `tools/groovy-runner/run.sh`.

## Guidelines

1. **Flutter is the editor, Java is the executor**: Do not add automation execution logic directly in Dart. All execution goes through the Java/Groovy runner, which can also be invoked directly from the CLI without Flutter.
2. **Generate, don't hand-write**: Prefer keyword-driven test cases in the UI; let `GroovyCodeGenerator` produce the script.
3. **Runner-first**: When adding a keyword, implement the Java command before relying on it from Flutter.
4. **Generic naming**: Avoid hard-coding vendor-specific terms in user-facing strings, comments, or documentation.
5. **JSON persistence**: Models serialize to JSON. Preserve backward compatibility when adding fields.
6. **Event-driven UI**: Use `EventBus` to stream logs and step results from the runner back to the UI.

## Common Tasks

### Change the generated Groovy script format

Edit `lib/runtime/generators/groovy_code_generator.dart` and update `GroovyCodeGenerator.generate()`.

### Add a new step field

1. Add the field to `TestStep` in `lib/core/interfaces/test_case.dart`.
2. Update `toJson`, `fromJson`, and `copyWith`.
3. Update the generator if the field affects Groovy output.
4. Update the step editor UI in `lib/features/test_cases/` if users should edit it.

### Run a test case programmatically

```dart
final runner = TestRunner(
  eventBus: eventBus,
  projectPath: projectPath,
);

final result = await runner.runTestCase(
  testCase,
  profile: 'default',
  variables: {'baseUrl': 'https://example.com'},
  objectRepository: {'loginBtn': testObject},
);
```

### Support an external runtime

If the user wants to run scripts against an external runtime that requires imports:

1. Provide the required imports in `TestCase.imports`.
2. Ensure the external runtime is available on the target machine.
3. The runner will prepend those imports before writing `test.groovy`.

## Files to Know

- `lib/core/interfaces/test_case.dart` — `TestCase`, `TestStep`, `FailureHandling`
- `lib/features/object_repository/models/test_object.dart` — `TestObject`, `LocatorEntry`
- `lib/runtime/runner/test_runner.dart` — orchestrates execution
- `lib/runtime/runner/groovy_test_runner.dart` — spawns Java runner
- `lib/runtime/generators/groovy_code_generator.dart` — keyword-driven test case → Groovy
- `lib/runtime/generators/suite_code_generator.dart` — test suite → master Groovy script
- `lib/features/project_manager/services/groovy_export_service.dart` — export test cases and suites
- `lib/features/project_manager/services/project_build_service.dart` — build distributable package
- `lib/app/workbench/global_toolbar.dart` — IDE toolbar including Build button
- `tools/groovy-runner/src/main/java/.../GroovyRunner.java` — Java entry point
- `tools/groovy-runner/src/main/java/.../webui/WebUI.java` — web keyword implementations
- `tools/groovy-runner/src/main/java/.../mobile/Mobile.java` — mobile keyword implementations
