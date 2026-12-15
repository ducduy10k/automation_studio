# Groovy Runner

Java/Groovy runtime for executing Automation Studio test scripts.

Scripts are plain Groovy files that import Automation Studio runtime classes and call them directly.

## Requirements

- JDK 17 or later
- Apache Maven 3.9 or later
- For web tests: ChromeDriver / GeckoDriver / EdgeDriver on PATH (or a browser-managed driver)
- For mobile tests: Appium server running on `http://localhost:4723`

## Build

Use the helper script to build and automatically record the build in [BUILD_LOG.md](BUILD_LOG.md):

```bash
cd automation_studio/tools/groovy-runner
./build.sh "Reason for rebuilding"
```

Or build manually with Maven:

```bash
cd automation_studio/tools/groovy-runner
mvn clean package
```

The fat JAR is produced at:

```
target/groovy-runner-0.1.0.jar
```

### When to rebuild

You **must** rebuild the JAR after changing any of the following:

- Java source files under `src/main/java/`
- `pom.xml` (dependencies, versions, build config)

You **do not** need to rebuild after changing:

- Dart/Flutter IDE code
- Test case JSON, Object Repository, Profiles, translations

Check [BUILD_LOG.md](BUILD_LOG.md) to see the last build date, commit, SHA-256 checksum, and which Java files changed since then.

## Run

```bash
java -jar target/groovy-runner-0.1.0.jar \
  --script /path/to/test.groovy \
  --objects /path/to/objects.json \
  --variables /path/to/variables.json
```

`--objects` accepts either a single JSON file (flat map of objects) or a directory of individual object JSON files. `--variables` accepts either a flat JSON map or an Automation Studio profile JSON with a top-level `variables` field.

## Groovy Script API

Scripts are authored as plain Groovy code. Import the runtime classes you need and call their static methods.

### Web example

```groovy
import com.automationstudio.groovy.model.FailureHandling
import com.automationstudio.groovy.webui.WebUI
import static com.automationstudio.groovy.ObjectRepository.findTestObject

WebUI.openBrowser('https://example.com')
WebUI.setText(findTestObject('Login/username'), vars.username)
WebUI.setText(findTestObject('Login/password'), vars.password)
WebUI.click(findTestObject('Login/btn_login'), FailureHandling.STOP_ON_FAILURE)
WebUI.waitForElementVisible(findTestObject('Dashboard/header'), 10)
WebUI.closeBrowser()
```

### Mobile example

```groovy
import com.automationstudio.groovy.mobile.Mobile
import static com.automationstudio.groovy.ObjectRepository.findTestObject

Mobile.startApplication('android', [platformName: 'Android'])
Mobile.tap(findTestObject('Login/btn_login'))
Mobile.closeSession()
```

### Bindings

The following variables are automatically available inside a Groovy script:

- `vars` — map of profile/execution variables (`vars.baseUrl`)
- `GlobalVariable` — alias for `vars` (`GlobalVariable.baseUrl`)
- `log` — logger (`log.info(message)`, `log.warn(message)`, `log.error(message)`)

### Supported Keywords

#### Web (`WebUI`)

- `WebUI.openBrowser(url)`
- `WebUI.openBrowser(url, headless)`
- `WebUI.navigateToUrl(url)`
- `WebUI.maximizeWindow()`
- `WebUI.click(testObject)`
- `WebUI.click(testObject, failureHandling)`
- `WebUI.setText(testObject, text)`
- `WebUI.setText(testObject, text, failureHandling)`
- `WebUI.verifyElementPresent(testObject, timeoutSeconds)`
- `WebUI.verifyElementPresent(testObject, timeoutSeconds, failureHandling)`
- `WebUI.waitForElementVisible(testObject, timeoutSeconds)`
- `WebUI.waitForElementVisible(testObject, timeoutSeconds, failureHandling)`
- `WebUI.waitForPageLoad(timeoutSeconds)`
- `WebUI.delay(seconds)`
- `WebUI.takeScreenshot()`
- `WebUI.closeBrowser()`

#### Mobile (`Mobile`)

- `Mobile.startApplication(platform, capabilities)`
- `Mobile.tap(testObject)`
- `Mobile.tap(testObject, failureHandling)`
- `Mobile.setText(testObject, text)`
- `Mobile.setText(testObject, text, failureHandling)`
- `Mobile.verifyElementPresent(testObject)`
- `Mobile.verifyElementPresent(testObject, failureHandling)`
- `Mobile.takeScreenshot()`
- `Mobile.closeSession()`

### Failure handling

```groovy
import com.automationstudio.groovy.model.FailureHandling

WebUI.click(findTestObject('Optional/banner'), FailureHandling.OPTIONAL)
```

Available values: `STOP_ON_FAILURE`, `CONTINUE_ON_FAILURE`, `OPTIONAL`.

## Protocol

The runner prints structured JSON messages to stdout, one per line:

```json
{"type":"log","level":"info","message":"..."}
{"type":"stepStarted","keywordId":"web.openBrowser"}
{"type":"stepFinished","keywordId":"web.openBrowser","success":true,"durationMs":120}
{"type":"result","success":true,"durationMs":500}
```

Flutter consumes these messages to update the run log and report.

### Selected mobile device

The desktop device picker supplies runtime device settings separately from profile
variables. The headless CLI accepts `--device <serial-or-udid>` and discovers its
platform. The Java runner receives these settings as `--device /path/to/device.json`
(`platformName`, `deviceName`, `udid`, optional `platformVersion`).

New mobile scripts omit platform and device arguments:

```groovy
Mobile.startApplication('/path/to/app.apk')
Mobile.startExistingApplication('vn.n2d.study_words', [noReset: true])
```

The selected device takes precedence over stale device capabilities in old steps.
An app path or package/bundle ID still identifies which application to open.
Legacy platform-based overloads remain supported for existing scripts.

Android UiAutomator2 startup accepts a redirect from the launcher to another
activity in the target app by default (`appWaitActivity: '*'`, with
`appWaitPackage` constrained to the target package). This supports splash/proxy
launchers without hardcoding the destination activity. Explicit wait capabilities,
including those under `appium:options`, are preserved. For APK paths, Appium
resolves the package from the APK. Test steps should still wait for their target
screen elements after startup.
