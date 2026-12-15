# Runtime notes

The registry snapshot lists authoring metadata. Execution is generated Groovy calling the Java runner, not every Dart engine advertised in the IDE. Check actual support when a keyword or parameter is absent from the snapshot or fails at runtime.

## Web

The Java `WebUI` runtime uses Selenium; browser/driver availability matters even though older product descriptions mention CDP. Use repository object IDs for element actions. Web presence/visibility waits and verify methods can return false instead of throwing. For a required checkpoint use a Groovy assertion, e.g. `assert WebUI.waitForElementVisible(findTestObject('id'), 10)`. Do not treat an unasserted return value as proof that the screen was reached. Capture stable DOM attributes from the user's target; do not create guessed login locators or assume example.com is their app. Always close the browser after the scenario when cleanup is intended.

## API

`api.sendRequest` accepts method, URL, headers, queryParams, body and auth fields in the keyword catalog. Use typed JSON maps for headers/query parameters and a string for body. A new API smoke test may use a user-provided read-only endpoint and `api.verifyStatusCode` with the agreed expectation. `api.verifyResponseContains` and `api.verifyJsonPath` throw on mismatch. Supported JSON paths in the Java implementation are limited; do not assume a full third-party JSONPath engine.

Saved requests require runtime `api-requests.json` in the runner working directory. The Java argument `--api-requests` alone does not prove the Dart CLI has serialized that file. Prefer inline `api.sendRequest` in portable projects until the selected entry point's saved-request flow is verified. Do not invent or test destructive endpoints from a generic project-creation request.

## Assertions and source selection

- With `keywordDriven`, the generator reads `steps`; keep `scriptSource` null.
- With `groovy`, the runner evaluates `scriptSource`; changing only steps does not change execution.
- Many mobile checks return false without raising. Assert their return value in Groovy, or use a throwing checkpoint.
- Step `expectedValue`, `condition`, `timeoutMs` and failure-handling metadata are not universally implemented by the generator. Confirm their generated code before relying on them.
- `optional`/`continueOnFailure` may allow completion without the user's required outcome. A run reaching its end is insufficient evidence if failures were suppressed.
- Prefer a clear supported subset over generating desktop/database/performance keywords from the project platform label alone.
