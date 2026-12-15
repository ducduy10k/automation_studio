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
    private MobileSessionConfig config = new MobileSessionConfig(null);

    public void setVariables(Map<String, Object> variables) {
        config = new MobileSessionConfig(variables);
    }

    public void setSelectedDevice(Map<String, Object> device) {
        config.setSelectedDevice(device);
    }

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
        boolean isAndroid = config.resolvePlatform(platform).equals("android");
        merged.put(isAndroid ? "appium:appPackage" : "appium:bundleId", bundleId);
        startSession(platform, merged);
    }

    public void startSession(String platform, Map<String, Object> capabilities) {
        String serverUrl = System.getProperty("appium.serverUrl", "http://localhost:4723");
        try {
            URI uri = URI.create(serverUrl);
            platform = config.resolvePlatform(platform);
            Map<String, Object> merged = config.capabilities(platform, capabilities);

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
            StringBuilder detail = new StringBuilder(String.valueOf(e.getMessage()));
            Throwable cause = e.getCause();
            java.util.Set<Throwable> seen = java.util.Collections.newSetFromMap(new java.util.IdentityHashMap<>());
            seen.add(e);
            while (cause != null && seen.add(cause)) {
                detail.append("\nCaused by: ").append(cause.getClass().getSimpleName())
                        .append(": ").append(cause.getMessage());
                cause = cause.getCause();
            }
            throw new RuntimeException("Failed to start Appium session at " + serverUrl + ": " + detail, e);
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
