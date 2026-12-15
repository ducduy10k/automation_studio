# Groovy Runner Build Log

This file records every build of `target/groovy-runner-0.1.0.jar`. Use it to decide whether you need to rebuild the runner.

**Rule of thumb:** if any source file under `src/main/java/` or `pom.xml` changed after the last logged build, you must rebuild.

| # | Date | Commit | JAR SHA-256 | Changed Files | Reason / Notes |
|---|------|--------|-------------|---------------|----------------|
| 11 | 2026-12-15 | `cf94d1a` | `53b5c991993d5c211119ffb83017cce3646a5a03f4a4c6ed8cf4e0d27656c791` | tools/groovy-runner/src/main/java/com/automationstudio/groovy/GroovyRunner.java,tools/groovy-runner/src/main/java/com/automationstudio/groovy/drivers/AppiumDriverManager.java tools/groovy-runner/src/main/java/com/automationstudio/groovy/drivers/MobileSessionConfig.java,tools/groovy-runner/src/main/java/com/automationstudio/groovy/mobile/Mobile.java | Handle Android launcher redirects with package-scoped activity waiting |
| 10 | 2026-12-15 | `cf94d1a` | `a30da6230b7dd3a3aa9647981c626c0c825c22e4789a78d25437d84458da55e7` | tools/groovy-runner/src/main/java/com/automationstudio/groovy/GroovyRunner.java,tools/groovy-runner/src/main/java/com/automationstudio/groovy/drivers/AppiumDriverManager.java tools/groovy-runner/src/main/java/com/automationstudio/groovy/drivers/MobileSessionConfig.java,tools/groovy-runner/src/main/java/com/automationstudio/groovy/mobile/Mobile.java | Use selected device runtime context for mobile startup without platform inputs |
| 9 | 2026-12-15 | `b15c488` | `cfc3859f06fb96bd955f547db26493644f3b42dae63aa63de817e76b0c9797a5` | tools/groovy-runner/pom.xml,tools/groovy-runner/src/main/java/com/automationstudio/groovy/GroovyRunner.java tools/groovy-runner/src/main/java/com/automationstudio/groovy/drivers/AppiumDriverManager.java,tools/groovy-runner/src/main/java/com/automationstudio/groovy/drivers/MobileSessionConfig.java tools/groovy-runner/src/main/java/com/automationstudio/groovy/mobile/Mobile.java | Forward selected mobile device capabilities from execution profile |
| 8 | 2026-12-14 | `b15c488` | `8ab954e46fba57f90938215e2ba7b57e2509ab18f4092085e097a355cd69e10a` | tools/groovy-runner/pom.xml,tools/groovy-runner/src/main/java/com/automationstudio/groovy/GroovyRunner.java tools/groovy-runner/src/main/java/com/automationstudio/groovy/drivers/AppiumDriverManager.java,tools/groovy-runner/src/main/java/com/automationstudio/groovy/mobile/Mobile.java | Resolve mobile profile variables, normalize W3C capabilities and installed app identifiers, retain Appium connection causes |
| 7 | 2026-12-11 | `bad233c` | `01eccc3c4cf7cd47b7da6a4fb272399794d16ae1a214ec3e9d4a5c57f05c83a4` | automation_studio/tools/groovy-runner/src/main/java/com/automationstudio/groovy/drivers/AppiumDriverManager.java,automation_studio/tools/groovy-runner/src/main/java/com/automationstudio/groovy/mobile/Mobile.java | Add mobile.startExistingApplication keyword |
| 6 | 2026-12-11 | `60cdc28` | `00b779c1e590cd54b1d73dc260c3b353c72f97cb94c1f08805fed93bab5d7a49` | automation_studio/tools/groovy-runner/src/main/java/com/automationstudio/groovy/mobile/Mobile.java | Add Group 5 mobile keywords: pressBack, openNotifications, executeMobileCommand |
| 5 | 2026-12-11 | `60cdc28` | `680b2d987817abe77d6e4fde12767f9dc4c712bd509e26998a1a1447d5a7f697` | automation_studio/tools/groovy-runner/src/main/java/com/automationstudio/groovy/mobile/Mobile.java | Add Group 4 mobile keywords: device width/height/orientation, context switching |
| 4 | 2026-12-11 | `60cdc28` | `72cc5fc4e1e3ae4a732707d77be1226d1d0b4c68419a97a0493ad1bc80233e02` | automation_studio/tools/groovy-runner/src/main/java/com/automationstudio/groovy/mobile/Mobile.java | Add Group 3 mobile keywords: doubleTap, longPress, dragAndDrop, swipeWithDuration |
| 3 | 2026-12-11 | `60cdc28` | `543e70ab32495285bc71c91d95e530657e57765ed84ce09ab3df2468a3c91d33` | automation_studio/tools/groovy-runner/src/main/java/com/automationstudio/groovy/mobile/Mobile.java | Add Group 2 mobile keywords: clearText, sendKeys, hideKeyboard |
| 2 | 2026-12-11 | `60cdc28` | `c3fa55341b1e2d96c90436bb7ba1f0012d92abf1385f3b7100c8c40c15aff7d7` | automation_studio/tools/groovy-runner/src/main/java/com/automationstudio/groovy/mobile/Mobile.java | Add Group 1 mobile keywords: verification and wait |
| 1 | 2026-12-10 | `60cdc28` | `a9ff77b502cf831c318169fbd1b96f2d9fdb0adaf6f3e3811a8441d989808316` | `drivers/AppiumDriverManager.java`, `mobile/Mobile.java` | Added full mobile keyword set (tap/setText/getText/verifyElementExist/scrollToText/swipe/closeApplication) with timeout overloads. |

---

## How to add a new entry

Run the helper script (it builds and appends a row automatically):

```bash
cd automation_studio/tools/groovy-runner
./build.sh "Your reason for rebuilding"
```

Or manually rebuild and append a row using the SHA-256 from:

```bash
sha256sum target/groovy-runner-0.1.0.jar
```
