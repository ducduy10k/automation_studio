# Automation Testing Studio

A production-grade, extensible, cross-platform automation testing IDE built with Flutter and Dart. Inspired by modern test automation tools, Appium Inspector, Postman and performance testing platforms.

## Supported Platforms

- Windows
- macOS
- Linux

## Supported Automation Types

- Web Automation Testing (via Chrome DevTools Protocol)
- Mobile Automation Testing (via Appium)
- API Testing
- Database Testing
- Performance Testing
- Desktop Automation Testing
- AI-assisted Testing

## Architecture

This project follows a modular, feature-first architecture:

```
lib/
├── app/              # Application shell, routing, theme, configuration
├── core/             # Shared core: errors, logging, events, process, storage, interfaces
├── protocols/        # Protocol implementations: CDP, WebDriver, BiDi, ADB
├── engines/          # Automation engines: web, mobile, api, desktop, database, performance
├── runtime/          # Test runtime: runner, keywords, scheduler, debugger, variables
├── features/         # Feature modules: project manager, test designer, object repository, etc.
└── shared/           # Shared widgets, models, utilities
```

## Development Status

See [docs/ROADMAP.md](docs/ROADMAP.md) and [docs/DEVELOPMENT_STATUS.md](docs/DEVELOPMENT_STATUS.md).

## Getting Started

### Prerequisites

- Flutter SDK >= 3.24.0
- Dart SDK >= 3.5.0
- Chrome or Chromium (for Web Automation)
- Node.js (for Appium Server)
- JDK 17+ and Maven 3.9+ (for the Groovy test runner)

### Run the app

```bash
flutter pub get
(cd tools/groovy-runner && mvn clean package)
flutter run -d linux    # or windows / macos
```

macOS builds bundle the runner JAR automatically, including `flutter run` and
`flutter build macos`. Build the JAR first, or set
`AUTOMATION_STUDIO_RUNNER_JAR` to an existing JAR's absolute path before building.

### Build the macOS installer

Run `./scripts/build_macos.sh` from this repository, or invoke the script by its
absolute path from any directory. It builds the Groovy runner, release app and
headless CLI, bundles them, signs and checks the app, and creates
`build/macos/Automation Studio.dmg`. Open the DMG and drag `automation_studio.app`
to Applications, replacing the previous version after quitting it.

The installed app includes its runner and Flutter/Dart runtime. Java 17+ remains
required on the test machine; mobile execution also needs Appium, the platform
driver and a configured device. Test projects and profiles remain separate user
data and are not embedded in the installer.

### Run tests

```bash
flutter analyze
flutter test
```

## Running Tests Without the Flutter UI

The Flutter IDE is only an editor. Test execution is performed by the standalone Java/Groovy runner in `tools/groovy-runner`, which can be invoked directly from the command line for CI/CD or production runs.

### 1. Build the Java runner

```bash
cd tools/groovy-runner
mvn clean package
```

The fat JAR is produced at `tools/groovy-runner/target/groovy-runner-0.1.0.jar`.

### 2. Export test cases to Groovy scripts

From the project root:

```bash
dart /path/to/automation_studio/bin/automation_studio.dart export --project .
```

This writes `.groovy` scripts to the `Scripts/` directory.

### 3. Run a Groovy script directly

```bash
/path/to/automation_studio/tools/groovy-runner/run.sh \
  --script Scripts/<folder>/<test-case>.groovy \
  --objects ObjectRepository \
  --variables Profiles/default.json
```

This runs the test through the Java runner without starting the Flutter IDE, which is optimal for CI/CD and performance.

### 4. Build a distributable package

For production deployment or sharing with a team, build the project into a self-contained package. This is also available from the IDE toolbar via the **Build Package** button.

```bash
dart bin/automation_studio.dart build --project /path/to/project --output ./dist
```

Options:

- `--profile <name>` — include only specific profiles (repeatable)
- `--zip` — archive the output to `./dist.zip`
- `--runner-jar <path>` — use a custom runner JAR

The output contains Groovy scripts, exported test suites, object repository, selected profiles, the Java runner JAR, and launcher scripts. Run it without Flutter:

```bash
# Single test case
./dist/run.sh Scripts/<folder>/<test-case>.groovy [profile]

# Test suite
./dist/run.sh Scripts/Suites/<suite>.groovy [profile]
```

### Run from the command line

Automation Studio also ships a headless CLI for running test cases without the GUI. The CLI is a native executable bundled with the app installer.

See [docs/CLI.md](docs/CLI.md) for full details. Quick example after installation:

```bash
automation_studio run \
  ./sample_project/TestCases/demo.json \
  --profile default
```

### Build platform installers

Scripts in `scripts/` build the Flutter app, the Java runner, and the headless CLI into a platform-specific bundle:

```bash
# macOS
./scripts/build_macos.sh

# Linux
./scripts/build_linux.sh

# Windows (PowerShell)
.\scripts\build_windows.ps1
```

## License

Proprietary - All rights reserved.
