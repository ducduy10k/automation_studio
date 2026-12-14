package com.automationstudio.groovy.drivers;

import io.appium.java_client.AppiumDriver;
import io.appium.java_client.android.AndroidDriver;
import io.appium.java_client.ios.IOSDriver;
import org.openqa.selenium.remote.DesiredCapabilities;

import java.net.URI;
import java.util.HashMap;
import java.util.Map;

/**
 * Manages a single Appium driver instance for mobile automation.
 */
public class AppiumDriverManager {

    private AppiumDriver driver;

    public AppiumDriver getDriver() {
        if (driver == null) {
            throw new IllegalStateException("Mobile session is not started. Call mobile.startApplication first.");
        }
        return driver;
    }

    public void startSession(String platform, String appPath) {
        Map<String, Object> capabilities = new HashMap<>();
        if (appPath != null && !appPath.isEmpty()) {
            capabilities.put("appium:app", appPath);
        }
        startSession(platform, capabilities);
    }

    public void startSession(String platform, String bundleId, Map<String, Object> capabilities) {
        Map<String, Object> merged = capabilities == null ? new HashMap<>() : new HashMap<>(capabilities);
        boolean isAndroid = platform.equalsIgnoreCase("android");
        merged.put(isAndroid ? "appium:appPackage" : "appium:bundleId", bundleId);
        startSession(platform, merged);
    }

    public void startSession(String platform, Map<String, Object> capabilities) {
        String serverUrl = System.getProperty("appium.serverUrl", "http://localhost:4723");
        try {
            URI uri = URI.create(serverUrl);
            Map<String, Object> merged = capabilities == null ? new HashMap<>() : new HashMap<>(capabilities);

            // Default automationName if the user did not provide a non-empty one.
            boolean hasAutomationName = merged.entrySet().stream()
                    .anyMatch(e -> (e.getKey().equalsIgnoreCase("automationName")
                            || e.getKey().equalsIgnoreCase("appium:automationName"))
                            && e.getValue() != null
                            && !e.getValue().toString().trim().isEmpty());
            if (!hasAutomationName) {
                String defaultAutomation = platform.equalsIgnoreCase("android") ? "UiAutomator2" : "XCUITest";
                merged.put("appium:automationName", defaultAutomation);
            }

            DesiredCaps desired = new DesiredCaps(merged);

            switch (platform.toLowerCase()) {
                case "android":
                    driver = new AndroidDriver(uri.toURL(), desired);
                    break;
                case "ios":
                    driver = new IOSDriver(uri.toURL(), desired);
                    break;
                default:
                    throw new IllegalArgumentException("Unsupported mobile platform: " + platform);
            }
        } catch (Exception e) {
            throw new RuntimeException("Failed to start Appium session: " + e.getMessage(), e);
        }
    }

    public void closeSession() {
        if (driver != null) {
            try {
                driver.quit();
            } catch (Exception ignored) {
            } finally {
                driver = null;
            }
        }
    }

    /**
     * Thin wrapper to adapt a plain Map to Appium's DesiredCapabilities constructor.
     */
    private static class DesiredCaps extends DesiredCapabilities {
        DesiredCaps(Map<String, Object> capabilities) {
            if (capabilities != null) {
                capabilities.forEach(this::setCapability);
            }
        }
    }
}
