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
}
