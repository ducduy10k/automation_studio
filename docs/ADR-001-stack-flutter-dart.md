# ADR-001: Technology Stack — Flutter + Dart

## Status

Accepted

## Context

We need to build a cross-platform Automation Testing IDE for Windows, macOS and Linux. The product must support:

- Web automation testing
- Mobile automation testing
- API testing
- Database testing
- Performance testing
- Desktop automation testing
- AI-assisted testing

The master prompt mandates a single-language stack using Flutter Desktop and Dart, excluding Electron, Tauri, Playwright and Selenium as core engines.

## Decision

Use **Flutter Desktop** for the application UI and **Dart** for all business logic, automation orchestration and CLI tooling.

### Core stack

| Layer | Technology |
|-------|------------|
| Desktop UI | Flutter Desktop (Windows, macOS, Linux) |
| Language | Dart |
| State management | flutter_riverpod |
| Local persistence | Drift + SQLite |
| HTTP client | Dio |
| WebSocket | web_socket_channel |
| UI kit | Fluent UI + custom Material 3 design system |
| Code editor | re_editor |
| Charts | fl_chart |

### Automation engines

| Type | Engine |
|------|--------|
| Web | Chrome DevTools Protocol (CDP) native Dart client |
| Mobile | Appium W3C WebDriver HTTP API |
| API | Dart Dio HTTP engine |
| Database | Dart database drivers (SQLite, PostgreSQL, MySQL) |
| Performance | Native Dart HTTP load generator |
| Desktop | Platform native APIs via Dart FFI |

## Consequences

### Positive

- Single language across UI, business logic, automation engines and CLI.
- High-performance, small bundle size compared to Electron.
- Consistent cross-platform UI rendering.
- Strong async/await and isolate support for concurrent test execution.
- Dart can compile CLI tools to native executables.

### Negative

- Smaller ecosystem for automation testing compared to JavaScript/Python.
- Must implement CDP client and WebDriver BiDi adapters ourselves.
- Flutter desktop is less mature than Electron for complex IDE features.
- Fewer third-party libraries for desktop-specific behaviors.
- Harder to hire Flutter desktop developers than React/Electron developers.

## Alternatives considered

### Electron + JavaScript/TypeScript

Rejected because the master prompt explicitly excludes Electron and requires a single Dart codebase. Electron would also produce larger bundles and higher memory usage.

### Tauri + Rust + Web frontend

Rejected because it introduces Rust as a second language and does not align with the single-language Dart requirement.

### Flutter + Rust FFI for engines

Rejected for the initial architecture. Dart FFI is reserved for platform-specific native functionality only when absolutely necessary.

## Notes

- Node.js is allowed as an external runtime required by Appium Server.
- External tools (Chrome, Appium, JMeter) are integrated through adapters, not rewritten.
- This ADR may be revisited if a specific module proves infeasible in pure Dart.
