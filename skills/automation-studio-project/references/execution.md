# Execution

## Locate tools

Discover the installed headless executable; do not confuse the Flutter GUI binary with it. Validate `--help` before choosing flags. In a macOS bundle it is normally `Contents/MacOS/automation_studio_cli`; an installer may create an `automation_studio` alias. Windows uses the corresponding `.exe`.

For a compatible source checkout, the single-test entry point is:

```bash
dart run /path/to/automation_studio/bin/automation_studio_cli.dart run /path/to/project/TestCases/test.json --profile default
```

Run from the IDE checkout if package resolution requires it. Check `--help` first: if current imports transitively require `dart:ui` (for example through path_provider), plain Dart cannot run this source CLI; use the installed native CLI or a Flutter execution environment. Do not claim a source CLI works merely because its file exists. For mobile append `--device <serial-or-udid>`; optional `--appium-port <port>` defaults to 4723. This CLI discovers the selected device and feeds its runtime context to Java. It requires Java 17+, the runner JAR, and platform-specific browser/Appium dependencies.

The other source entry point, `bin/automation_studio.dart`, exposes project export/build workflows and imports Flutter-dependent code. Do not assume `dart run` can execute it in a plain Dart process, despite older README examples. Inspect the installed tool's actual capabilities before promising project-wide or suite execution.

The source `bin/doctor.dart` is a standalone environment diagnostic. In a source checkout the runner is built with `mvn test package` under `tools/groovy-runner`; `build.sh` additionally updates the build log. Do not rebuild or change the user's IDE installation merely to author a test project if a compatible runner is already installed.

`AUTOMATION_STUDIO_RUNNER_JAR` can select an existing JAR. Resolve the path in the user's environment; never copy the author's absolute path. All portable packages need a runner version that supports device context and no-platform mobile overloads.

## Example commands

```bash
/path/to/automation_studio_cli run /path/to/project/TestCases/mobile-start.json --profile default --device DEVICE_ID
python3 /path/to/skill/scripts/project_tool.py validate /path/to/project
```

Use the actual test filenames the helper prints. Preserve CLI exit status when saving logs; avoid a pipeline that masks a failed command. `Result: PASS` and successful step evidence belong to the actual executed scenario, not a structurally similar example.

## Static versus live validation

The helper validates project format, graph references and registered parameters. It cannot verify locators against a live app, compile arbitrary Groovy, provision WebDriverAgent, validate signing, or prove a business assertion. Explicitly label smoke tests, unexecuted tests and blocked runs.

For failures, inspect the first causal error: device not found, session startup, element lookup, or assertion mismatch. Use CLI/device hierarchy evidence before changing configuration. Stop after repeating an unchanged environmental blocker and report the concrete missing input; do not disable required checks to obtain a green log.
