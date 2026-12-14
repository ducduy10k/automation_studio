# Architecture Overview

Automation Testing Studio follows a **modular, feature-first, layered architecture**.

## Architectural Principles

1. **Single Flutter project** — all code lives in one repository.
2. **Dart-only business logic** — no separate Node.js/Python/Rust backend.
3. **Dependency inversion** — engines and services depend on abstractions.
4. **UI/execution separation** — long-running tests never block Flutter rendering.
5. **Offline-first** — local testing works without internet where technically possible.
6. **Security by default** — secrets are never stored in plain text.

## Layered Architecture

```
┌─────────────────────────────────────────────────────────────┐
│                    Presentation Layer                        │
│  Flutter UI | Screens | Widgets | Riverpod Providers         │
├─────────────────────────────────────────────────────────────┤
│                   Application Layer                          │
│  Use Cases | Feature Coordinators | DTOs | State Machines    │
├─────────────────────────────────────────────────────────────┤
│                     Domain Layer                             │
│  Entities | Value Objects | Domain Services | Interfaces     │
├─────────────────────────────────────────────────────────────┤
│                  Automation Engine Layer                     │
│  Web Engine | Mobile Engine | API Engine | DB Engine | etc.  │
├─────────────────────────────────────────────────────────────┤
│                    Protocol Layer                            │
│  CDP | WebDriver | WebDriver BiDi | ADB | HTTP | WebSocket   │
├─────────────────────────────────────────────────────────────┤
│                 Infrastructure Layer                         │
│  Process Manager | File System | Secure Storage | Git | CLI  │
├─────────────────────────────────────────────────────────────┤
│                  Persistence Layer                           │
│  Drift + SQLite | JSON/YAML Project Files | Preferences      │
├─────────────────────────────────────────────────────────────┤
│                    Plugin Layer                              │
│  Static Extensions | External Process Plugins (JSON-RPC)     │
└─────────────────────────────────────────────────────────────┘
```

## Project Structure

```
lib/
├── app/              # Application shell
│   ├── routing/      # Router configuration
│   ├── theme/        # Design system, light/dark themes
│   └── configuration/ # App config, constants
├── core/             # Shared core modules
│   ├── errors/       # Failure types, exception handling
│   ├── logging/      # Structured logging
│   ├── security/     # Secret storage, credential management
│   ├── events/       # Event bus for decoupled communication
│   ├── process/      # External process management
│   ├── networking/   # HTTP/WebSocket utilities
│   ├── storage/      # Local file and key-value storage
│   └── interfaces/   # Core abstractions
├── protocols/        # Low-level protocol clients
│   ├── cdp/          # Chrome DevTools Protocol
│   ├── webdriver/    # W3C WebDriver
│   ├── bidi/         # WebDriver BiDi
│   └── adb/          # Android Debug Bridge
├── engines/          # Automation engines
│   ├── web/          # Web automation via CDP
│   ├── mobile/       # Mobile automation via Appium
│   ├── api/          # API testing engine
│   ├── desktop/      # Desktop automation
│   ├── database/     # Database testing
│   └── performance/  # Load testing
├── runtime/          # Test execution runtime
│   ├── runner/       # Test runner
│   ├── keywords/     # Keyword registry and implementations
│   ├── scheduler/    # Execution scheduling
│   ├── debugger/     # Step debugger
│   ├── variables/    # Variable resolution
│   └── execution_context/ # Shared context during execution
├── features/         # Feature modules
│   ├── workspace/
│   ├── project_manager/
│   ├── test_cases/
│   ├── test_suites/
│   ├── object_repository/
│   ├── web_spy/
│   ├── web_recorder/
│   ├── mobile_spy/
│   ├── mobile_recorder/
│   ├── api_client/
│   ├── performance/
│   ├── reports/
│   ├── environment_doctor/
│   ├── integrations/
│   ├── ai_assistant/
│   └── settings/
└── shared/           # Shared widgets, models, utilities
    ├── widgets/
    ├── models/
    └── utilities/
```

## Execution Flow

```
User clicks Run
      │
      ▼
Test Runner loads Test Case (JSON/YAML/DSL)
      │
      ▼
Variable Resolver resolves global/local/env variables
      │
      ▼
Keyword Dispatcher selects engine adapter
      │
      ▼
Engine executes step (Web/Mobile/API/DB/Desktop)
      │
      ▼
Assertion & Error Handling
      │
      ▼
Report Generator produces execution report
```

## Concurrency Model

- UI runs on the main isolate.
- Each test run executes in a separate Dart isolate or external process.
- Parallel test execution uses multiple isolates.
- CDP/Appium communication uses async/await with cancellable futures.

## Security Considerations

- Secrets stored in OS secure storage (Keychain/Windows Credential/Linux secret-service).
- Sensitive values redacted from logs.
- Test scripts and plugins treated as untrusted executable content.
- CDP/Appium endpoints bound to localhost only by default.
- No shell command concatenation with untrusted input.
