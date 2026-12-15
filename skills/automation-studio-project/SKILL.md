---
name: automation-studio-project
description: Create, edit, validate, and run user test projects for the Automation Studio IDE, including web, Android, iOS, API tests, object repositories, profiles, and suites. Use when a user wants their application tested in Automation Studio; not for developing the IDE itself or building the application under test.
---

# Automation Studio projects

Deliver a project the user can open in Automation Studio and a truthful execution status. Match the user's language. This package is portable; never reuse the skill author's device IDs, app IDs, paths, credentials, or recorded locators.

## Establish the project and target

Find the user's existing `project.json` or choose a new destination they authorized. Preserve existing IDs and files when editing. Establish the target URL, Android package/iOS bundle ID, or application package path, the requested scenarios and observable expected results. Ask only for information unavailable from connected sources or existing files; do not invent credentials, targets, or locators.

Read [project-format.md](references/project-format.md) before authoring. Read [runtime-notes.md](references/runtime-notes.md) for supported execution and assertion behavior. For mobile work also read [mobile.md](references/mobile.md). For execution read [execution.md](references/execution.md).

## Create or edit

The skill's `scripts/project_tool.py` requires Python 3 and no third-party modules. Resolve its path relative to this skill, not the user's project. For example:

```bash
python3 /path/to/skill/scripts/project_tool.py init /path/to/new-project --name "My Tests" --platform mobile --app-id com.example.myapp
python3 /path/to/skill/scripts/project_tool.py keywords mobile.startExistingApplication
python3 /path/to/skill/scripts/project_tool.py validate /path/to/new-project
```

`init` supports web (`--url`), mobile (`--app-id` or `--app-path`), and API (`--url`, optional `--expected-status`). It refuses a nonempty destination. Its generated tests are startup/transport smoke tests, not completed business scenarios. Add user-requested outcomes and real repository objects before treating the project as finished. The format supports projects combining platforms; the helper creates one platform at a time.

Prefer `scriptLanguage: "keywordDriven"` with `scriptSource: null` for tests the user will edit in the table. Use stable UUIDs, actual keyword IDs and typed parameters. Query `keywords [prefix]` or the relevant entries in [keywords.json](references/keywords.json), which is a snapshot of the IDE's registry. When a source checkout is available, resolve disagreements against its models, generator and Java implementation.

Keep object IDs separate from file names and display names. Steps reference object IDs; suites reference test IDs. Build locators from an inspected DOM or native hierarchy. Prefer supported stable attributes. Do not fill runnable tests with `sampleButton`, guessed selectors, or placeholder app packages.

Use Groovy when a scenario needs custom assertions or logic the table cannot express. The executable source is then `scriptSource`, not `steps`; keep any table representation consistent and do not round-trip arbitrary Groovy through the limited parser. Explicitly assert boolean checks when false does not throw. Metadata such as `expectedValue` alone does not create a runtime assertion.

Runtime-selected platform, UDID and device name belong to the chosen device, not profile variables or startup inputs. Profiles hold user configuration/test data. An app path or package/bundle ID belongs to the startup step. Read the mobile reference for the distinction between discovering a phone and establishing an Appium session.

## Validate and execute

Run the helper validator after edits. Resolve malformed JSON, duplicate IDs, missing object/test references and unsupported keyword parameters. Its validation is static and incomplete for arbitrary Groovy, custom keywords and runtime environment behavior; a clean result never proves a test passes.

Resolve the actual installed headless executable or source CLI as described in the execution reference. Select the real device for mobile runs. Execute within the user's target and side-effect scope; creation of a project alone does not authorize external transactions. Do not change assertions, disable failing steps or change targets just to obtain PASS.

Distinguish setup errors, startup failures, locator failures and assertion failures. After a concrete fix, rerun the affected scenario. If the device, signing, target, credentials or dependencies are unavailable, preserve the project and report the exact blocker instead of claiming success or retrying indefinitely.

## Deliver

Provide the project path, key scenarios, exact command to run, selected profile/device and status: created, statically validated, executed PASS/FAIL, or execution blocked. Cite the run log when a run occurred. State missing target-specific evidence. Tell the user to open the project folder in the IDE and reopen edited test tabs when they cache older disk contents.
