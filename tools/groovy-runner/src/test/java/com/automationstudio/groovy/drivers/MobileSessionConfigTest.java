package com.automationstudio.groovy.drivers;

import junit.framework.TestCase;
import java.util.HashMap;
import java.util.List;
import java.util.Map;

public class MobileSessionConfigTest extends TestCase {
    public void testLoggedCapabilitiesResolveProfileAndInstalledPackage() {
        MobileSessionConfig config = new MobileSessionConfig(Map.of("deviceName", "Pixel 7", "platform", "Android"));
        Map<String, Object> input = Map.of("deviceName", "${deviceName}", "appium:app", "com.example.app");
        Map<String, Object> caps = config.capabilities("${platform}", input);
        assertEquals("Pixel 7", caps.get("appium:deviceName"));
        assertEquals("com.example.app", caps.get("appium:appPackage"));
        assertEquals("UiAutomator2", caps.get("appium:automationName"));
        assertEquals("Android", caps.get("platformName"));
        assertFalse(caps.containsKey("appium:app"));
        assertEquals("${deviceName}", input.get("deviceName"));
    }

    public void testAppFilesAndUrlsRemainInstallableApps() {
        MobileSessionConfig config = new MobileSessionConfig(Map.of("root", "/tmp/apps"));
        for (String app : List.of("${root}/test.apk", "demo.apk", "https://example.com/test.apk", "/tmp/Test.app")) {
            Map<String, Object> caps = config.capabilities("ios", Map.of("app", app));
            assertEquals(app.replace("${root}", "/tmp/apps"), caps.get("appium:app"));
            assertEquals("XCUITest", caps.get("appium:automationName"));
        }
        assertEquals("com.example.app", config.capabilities("ios", Map.of("app", "com.example.app")).get("appium:bundleId"));
    }

    public void testNestedOptionsAndTypedVariables() {
        MobileSessionConfig config = new MobileSessionConfig(Map.of("reset", true, "port", 8201));
        Map<String, Object> caps = config.capabilities("android", Map.of(
                "appium:options", Map.of("noReset", "${reset}", "automationName", "Espresso", "systemPort", "${port}"),
                "sauce:options", Map.of("tags", List.of("mobile"))));
        Map<?, ?> options = (Map<?, ?>) caps.get("appium:options");
        assertEquals(true, options.get("noReset"));
        assertEquals(8201, options.get("systemPort"));
        assertFalse(caps.containsKey("appium:automationName"));
        assertTrue(caps.containsKey("sauce:options"));
    }

    public void testExplicitNamespacedCapabilityWins() {
        Map<String, Object> input = new HashMap<>();
        input.put("deviceName", "old");
        input.put("appium:deviceName", "new");
        input.put("browserName", "Chrome");
        Map<String, Object> caps = new MobileSessionConfig(null).capabilities("android", input);
        assertEquals("new", caps.get("appium:deviceName"));
        assertEquals("Chrome", caps.get("browserName"));
    }

    public void testMissingAndCircularVariablesFailBeforeConnecting() {
        for (Map<String, Object> vars : List.of(Map.<String, Object>of(), Map.<String, Object>of("deviceName", "${deviceName}"))) {
            try {
                new MobileSessionConfig(vars).capabilities("android", Map.of("deviceName", "${deviceName}"));
                fail("Expected a profile variable error");
            } catch (IllegalArgumentException expected) {
                assertTrue(expected.getMessage().contains("deviceName"));
            }
        }
    }

    public void testSelectedDeviceStartsWithoutProfileVariablesAndOverridesStaleDevice() {
        MobileSessionConfig config = new MobileSessionConfig(Map.of());
        config.setSelectedDevice(Map.of("platformName", "iOS", "deviceName", "iPhone", "udid", "real-udid", "platformVersion", "18.0"));
        Map<String, Object> input = Map.of("deviceName", "${deviceName}", "appium:udid", "old-udid",
                "appium:options", Map.of("deviceName", "${missing}", "udid", "nested-old", "noReset", true));
        Map<String, Object> caps = config.capabilities("${mobilePlatform}", input);
        assertEquals("ios", config.resolvePlatform(null));
        assertEquals("iOS", caps.get("platformName"));
        assertEquals("XCUITest", caps.get("appium:automationName"));
        assertEquals("iPhone", caps.get("appium:deviceName"));
        assertEquals("real-udid", caps.get("appium:udid"));
        assertEquals("18.0", caps.get("appium:platformVersion"));
        Map<?, ?> nested = (Map<?, ?>) caps.get("appium:options");
        assertFalse(nested.containsKey("udid"));
        assertFalse(nested.containsKey("deviceName"));
        assertEquals(true, nested.get("noReset"));
        assertEquals("${deviceName}", input.get("deviceName"));
    }

    public void testMissingDeviceDoesNotSilentlyDefaultToAndroid() {
        try {
            new MobileSessionConfig(Map.of()).capabilities(null, Map.of());
            fail("Expected device selection error");
        } catch (IllegalArgumentException expected) {
            assertTrue(expected.getMessage().contains("Select a device"));
        }
    }

    public void testRedirectingLauncherDefaultsToAnyActivityInTargetPackage() {
        MobileSessionConfig config = new MobileSessionConfig(Map.of());
        Map<String, Object> input = Map.of("app", "com.example.redirecting");
        Map<String, Object> caps = config.capabilities("android", input);
        assertEquals("*", caps.get("appium:appWaitActivity"));
        assertEquals("com.example.redirecting", caps.get("appium:appWaitPackage"));
        assertFalse(input.containsKey("appWaitActivity"));
        assertEquals("*", config.capabilities("android", Map.of("app", "/tmp/demo.apk")).get("appium:appWaitActivity"));
    }

    public void testExplicitActivityWaitsArePreservedIncludingNestedOptions() {
        MobileSessionConfig config = new MobileSessionConfig(Map.of());
        Map<String, Object> caps = config.capabilities("android", Map.of("appPackage", "com.example.app",
                "appWaitActivity", "com.example.Login", "appWaitPackage", "com.example.auth"));
        assertEquals("com.example.Login", caps.get("appium:appWaitActivity"));
        assertEquals("com.example.auth", caps.get("appium:appWaitPackage"));
        caps = config.capabilities("android", Map.of("appium:options", Map.of(
                "appPackage", "com.example.app", "appWaitActivity", "com.example.Login", "appWaitPackage", "com.example.auth")));
        assertFalse(caps.containsKey("appium:appWaitActivity"));
        assertFalse(caps.containsKey("appium:appWaitPackage"));
        caps = config.capabilities("android", Map.of("appium:options", Map.of("appPackage", "com.example.nested")));
        assertEquals("com.example.nested", caps.get("appium:appWaitPackage"));
    }

    public void testActivityWaitDefaultsDoNotAffectIosBrowserOrOtherDrivers() {
        MobileSessionConfig config = new MobileSessionConfig(Map.of());
        assertFalse(config.capabilities("ios", Map.of("bundleId", "com.example.app")).containsKey("appium:appWaitActivity"));
        assertFalse(config.capabilities("android", Map.of("browserName", "Chrome")).containsKey("appium:appWaitActivity"));
        assertFalse(config.capabilities("android", Map.of("appPackage", "com.example.app", "automationName", "Espresso"))
                .containsKey("appium:appWaitActivity"));
    }
}
