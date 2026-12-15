# Project format

This describes the repository models, not a Katalon project format. JSON is UTF-8. Use absolute `project.json.path` for the current location; update it when relocating a project. The IDE loads this stored path.

## Layout

```text
project.json
TestCases/*.json              # may contain subdirectories
ObjectRepository/*.json       # may contain subdirectories
TestSuites/*.json
Profiles/default.json
APIRequests/ Keywords/ TestListeners/ DataFiles/ Checkpoints/
Reports/ Include/ Plugins/ apps/
```

The first four collections and profile should be present for generated projects; the helper also creates the IDE's other conventional folders. `Scripts/` is exported output, not the source of keyword-driven tests. An installed project does not require the Flutter IDE source tree.

## Project and profile

```json
{"id":"unique-project-id","name":"Checkout Tests","path":"/absolute/path/checkout-tests","description":"Checkout regression","platforms":["web"],"createdAt":"2026-01-01T00:00:00Z","updatedAt":"2026-01-01T00:00:00Z"}
```

Platform values are `web`, `mobile`, `api`, `desktop`, `database`, `performance`. The current built-in keyword registry has web, mobile, API and control keywords; the other project labels do not prove an implemented executable workflow.

```json
{"id":"unique-profile-id","name":"default","description":"Local test settings","variables":{"baseUrl":"https://your-authorized-target.example"}}
```

Profile values are strings. Keyword-driven string values support `${baseUrl}`; a full variable reference is generated as `vars.baseUrl`. Raw Groovy reads `vars.baseUrl` or `GlobalVariable.baseUrl`. A profile's display name, UUID, and filename stem differ: use a matching filename and name for new profiles and pass the filename stem explicitly with CLI `--profile`. Do not assume the IDE's `Profiles/.default` marker is honored by every runner entry point. Never create a second profile file with the same ID.

Secrets must come from the user's authorized secret workflow/local uncommitted data. Do not invent `${env.TOKEN}` or assume automatic environment substitution: this runner does not provide that contract. Do not commit production credentials.

## Test and steps

```json
{
  "id":"unique-test-id","name":"Settings opens","description":"Verify settings navigation",
  "tags":["smoke"],"profile":"default","timeoutMs":null,
  "failureHandling":"stopOnFailure","scriptLanguage":"keywordDriven","scriptSource":null,"imports":[],
  "steps":[
    {"id":"unique-step-id","keywordId":"mobile.startExistingApplication","objectId":null,
     "parameters":{"bundleId":"com.example.myapp","capabilities":{"noReset":true}},
     "outputVariable":null,"timeoutMs":null,"failureHandling":null,"enabled":true,
     "comment":"Open the authorized installed app","expectedValue":null,"condition":null,"children":[]}
  ]
}
```

Required model fields are `id`, `name` for a test and `id`, `keywordId` for each step. Use the explicit defaults above for portable authoring. Test languages: `keywordDriven`, `groovy`. Failure modes: `stopOnFailure`, `continueOnFailure`, `optional`; use the latter two only when intended. Control steps use `children` and their documented parameters. Timeout metadata is milliseconds, while many keyword parameters named `timeout` are seconds; read the keyword definition.

For Groovy tests supply nonempty `scriptSource` and required imports, e.g. `import com.automationstudio.groovy.mobile.Mobile`. `imports` contains full import statements. User scripts should close sessions in `finally` where cleanup is required. Output variables are local generated `def` values, not automatically profile variables.

## Object repository

```json
{"id":"settings-language","name":"Language row","type":"mobile","folderPath":"Settings",
 "locators":[{"strategy":"xpath","value":"//*[@resource-id='setting.application.language']","priority":10}],
 "properties":{},"description":"Locator observed in the target's native tree","screenshotPath":null}
```

`type` is `web`, `mobile`, `desktop`, or `api`. Locator priority is an integer, highest first. `properties` is a string-to-string map. The example selector is illustrative; inspect the user's own application before using one. A step uses `objectId: "settings-language"`; a Groovy call can use `findTestObject('Settings/Language row')`. Prefer IDs for unambiguous references; names can collide.

## Suite

```json
{"id":"unique-suite-id","name":"Smoke","description":"Startup and navigation","testCaseIds":["unique-test-id"],"profile":"default","tags":["smoke"]}
```

`testCaseIds` contains test IDs, not filenames or paths. The single-test headless CLI has no `--suite` switch. Run a suite through the IDE or a verified export/package workflow.

## Source of truth in an IDE checkout

- `lib/core/interfaces/test_case.dart`
- `lib/features/project_manager/models/project.dart`
- `lib/features/profiles/models/execution_profile.dart`
- `lib/features/object_repository/models/test_object.dart`
- `lib/features/test_suites/models/test_suite.dart`
- `lib/runtime/generators/groovy_code_generator.dart`
- `tools/groovy-runner/src/main/java/com/automationstudio/groovy/`
