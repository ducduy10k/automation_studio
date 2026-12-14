# Feature Matrix

## Legend

- ✅ Implemented (has working code, may need polish)
- 🚧 Partially Implemented (core exists but incomplete)
- ⏳ Planned
- ❌ Not Planned

## Core Platform

| Feature | Status | Notes |
|---------|--------|-------|
| Project Management | ✅ | Create/open project, Tests Explorer tree, context menu, Drift persistence |
| Test Case Management | ✅ | Model + UI list/editor, save/load JSON to disk |
| Test Suite Management | ✅ | Model + provider + explorer UI with test case selection |
| Object Repository | ✅ | Model + provider + spy/recorder integration, explorer UI with search and editor |
| Execution Profiles | ✅ | Model + provider + profile editor with variables |
| Global Variables | ✅ | VariableResolver + profile editor UI |
| Manual Mode | ✅ | Step editor with add/delete/save |
| Script Mode | 🚧 | Manual/Script toggle, generated script + basic parser |
| Keyword Engine | ✅ | Registry + Web/Mobile keywords implemented |
| Test Runner | ✅ | Sequential execution, setup/teardown, cancellation, object resolution |
| Run Log / Console | ✅ | Live log panel in Test Case Designer with step results and errors |
| Debugger | ⏳ | Phase 3 |
| Reporting | ✅ | Execution history + run result cards with step details |
| Environment Doctor | ✅ | Diagnoses Flutter, Dart, Node, Chrome, JAVA_HOME, ANDROID_HOME |
| CLI Runner | 🚧 | `doctor` + `run --project` commands |
| CI/CD Integration | ⏳ | Phase 6 |
| Plugin SDK | ✅ | Discovery, load/unload, Java JAR + native library support |

## Automation Engines

| Feature | Status | Notes |
|---------|--------|-------|
| Web Testing (CDP) | ✅ | CDP client, browser launch, locator engine, actionability engine, keywords |
| Mobile Testing (Appium) | ✅ | Appium W3C client, server manager, device manager, keywords |
| API Testing | 🚧 | UI + Dio service, basic request/response |
| Database Testing | ⏳ | Phase 4 |
| Performance Testing | 🚧 | Engine shell, no actual load generation yet |
| Desktop Testing | ⏳ | Phase 7 |

## Recording & Inspection

| Feature | Status | Notes |
|---------|--------|-------|
| Web Spy | ✅ | Inspector service, DOM tree, element details, highlight |
| Web Recorder | ✅ | Capture element to Object Repository, generate click/setText/verify steps |
| Mobile Spy | ✅ | Screenshot, UI tree, element details, device/app selection |
| Mobile Recorder | ✅ | Capture element to Object Repository, generate tap/setText/verify steps |
| Desktop Spy | ⏳ | Phase 7 |
| Desktop Recorder | ⏳ | Phase 7 |

## AI & Integrations

| Feature | Status | Notes |
|---------|--------|-------|
| AI Test Generation | ⏳ | Phase 8 |
| AI Failure Analysis | ⏳ | Phase 8 |
| AI Self-healing | ⏳ | Phase 8 |
| MCP Client | ⏳ | Phase 8 |
| Git Integration | ⏳ | Phase 6 |
| Jira Integration | ⏳ | Phase 8 |
