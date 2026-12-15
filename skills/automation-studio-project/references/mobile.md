# Mobile projects

## Device context

Use `mobile.startApplication` with `appPath` for an application package/path or `mobile.startExistingApplication` with `bundleId` for an installed Android package/iOS bundle. Both accept optional `capabilities` maps. New test steps and scripts omit a `platform` argument.

```groovy
Mobile.startExistingApplication('com.example.myapp', [noReset: true])
Mobile.startApplication('/absolute/path/to/test.apk')
```

Android package IDs and iOS bundle IDs may differ. Do not infer a target from the selected phone. Select the correct platform in the IDE and choose the device; CLI uses `--device <serial-or-udid>`. The chosen device is serialized separately as `device.json` and supplies `platformName`, `deviceName`, `udid` and optional `platformVersion`. Keep these out of test profiles. Do not reuse a captured device file across users or machines.

## Detection and session establishment

Android discovery uses `adb devices -l` and includes authorized devices. iOS discovery runs on macOS, combining available physical iPhones/iPads from `xcrun xcdevice list --timeout=5` with booted iOS Simulators from `xcrun simctl list devices booted -j`. Device records use the real UDID, not the CoreDevice UUID shown by `devicectl`. OS versions must be numeric, e.g. `18.0`, without build suffixes or Simulator runtime identifiers.

An iPhone appearing in the picker proves detection only. Appium must be reachable with the XCUITest driver; real-device WebDriverAgent also needs compatible Xcode, pairing/trust/developer setup and working signing. Verify those against the actual environment and driver error. Do not claim an iOS session works based only on discovery or unit tests. Keep signing choices and optional `xcodeOrgId`, `xcodeSigningId`, `updatedWDABundleId`, `webDriverAgentUrl` capabilities specific to the user's authorized setup, not globally hardcoded.

## Android launchers

The updated runner lets UiAutomator2 resolve the launcher and waits for any activity within the target package (`appWaitActivity: '*'`, target `appWaitPackage`). This handles proxy/splash redirects. It preserves explicit wait capabilities, including nested `appium:options`. It does not prove that a business screen is ready. Wait for an observed screen-specific element after launch. Retain explicit wait settings for apps intentionally handing off to a different package; do not loosen them indiscriminately.

## Locators and checks

Use actual native hierarchy evidence. In this Java runner the shared `LocatorResolver` accepts `xpath`, `id`, `name`, `className`/`class`, `tagName`/`tag`, `linkText`, `partialLinkText`, `cssSelector`/`css`, and `attribute`. The mobile runtime does not automatically support Appium-specific strings such as `accessibility id`, `-ios predicate string`, or `-android uiautomator` through repository locators. For observed Android resource IDs/content descriptions use supported XPath, e.g. `//*[@resource-id='…']` or `//*[@content-desc='…']`. On iOS use a supported XPath built from the actual tree; avoid Android widget assumptions and CSS locators.

`mobile.waitForElementPresent` throws when the element cannot be found and is suitable for a presence checkpoint. Several `mobile.verify*` methods merely return a boolean; use an explicit Groovy `assert` if false must fail the test. Do not assume `expectedValue` metadata adds an assertion.

If Android blocks screenshots with FLAG_SECURE, report the limitation. Do not bypass protection or silently remove an expected screenshot check. A user may choose a screen-element assertion instead.
