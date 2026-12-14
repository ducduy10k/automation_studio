# Development Roadmap

## Phase 0 — Setup (Weeks 1–3)

- [x] Project structure created
- [ ] Dependency configuration (`pubspec.yaml`, `analysis_options.yaml`)
- [ ] Core interfaces defined
- [ ] ADRs and architecture documentation
- [ ] CI pipeline (analyze, format, test)

## Phase 1 — Foundation (Months 1–3)

- [ ] Desktop shell with resizable panels and multi-tab workspace
- [ ] Project creation, import, export
- [ ] Project Explorer tree view
- [ ] SQLite persistence with Drift
- [ ] Event bus and structured logging
- [ ] Process manager for external tools
- [ ] Environment Doctor with actionable diagnostics
- [ ] Core abstractions: engine, keyword, test case, execution context

## Phase 2 — Web Automation (Months 4–9)

- [ ] Native Dart CDP client
- [ ] Browser discovery and launch
- [ ] Locator engine (CSS, XPath, ID, text, attributes)
- [ ] Actionability engine with auto-wait
- [ ] Core WebUI keywords
- [ ] Web Spy / Object Inspector
- [ ] Web Recorder

## Phase 3 — Test Runtime & Designer (Months 10–13)

- [ ] Object Repository
- [ ] Test Case Designer (Manual Mode + Script Mode)
- [ ] Keyword Registry
- [ ] Test Runner with sequential execution
- [ ] Debugger (breakpoints, step, resume)
- [ ] Execution logs and basic reports

## Phase 4 — API & Database Testing (Months 14–16)

- [ ] API Client (REST, SOAP, GraphQL, WebSocket)
- [ ] Request collections and environments
- [ ] Response assertions and data extraction
- [ ] Import/export Postman collections
- [ ] Database adapters (SQLite, PostgreSQL, MySQL)

## Phase 5 — Mobile Automation (Months 17–22)

- [ ] Appium HTTP client
- [ ] Appium Server Manager
- [ ] Android Device Manager
- [ ] Mobile Spy / Inspector
- [ ] Mobile Recorder (via controlled UI)
- [ ] iOS support via remote/local Appium

## Phase 6 — Advanced Execution (Months 23–26)

- [ ] Test suites and suite collections
- [ ] Parallel execution
- [ ] Data-driven testing
- [ ] Retry policies and hooks
- [ ] CLI runner
- [ ] CI/CD integration templates

## Phase 7 — Performance & Desktop (Months 27–35)

- [ ] Native Dart HTTP load testing engine
- [ ] Performance dashboards
- [ ] JMeter integration (optional)
- [ ] Desktop automation adapters (Windows UIA, macOS Accessibility, Linux AT-SPI)
- [ ] Firefox/Safari support via WebDriver BiDi/W3C WebDriver

## Phase 8 — AI & Extensibility (Months 36–39)

- [ ] AI provider abstraction
- [ ] AI test generation
- [ ] AI failure analysis
- [ ] AI self-healing with evidence
- [ ] Plugin SDK (JSON-RPC external plugins)

## Phase 9 — Production Hardening (Months 40–42)

- [ ] Integration tests
- [ ] Security review
- [ ] Memory profiling
- [ ] Installer packaging
- [ ] Documentation
- [ ] Beta release

## Current Focus

Phase 0 — Project setup and foundation.
