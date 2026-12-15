package com.automationstudio.groovy.mobile;

import com.automationstudio.groovy.JsonProtocol;
import com.automationstudio.groovy.TestObject;
import com.automationstudio.groovy.drivers.AppiumDriverManager;
import com.automationstudio.groovy.model.FailureHandling;
import com.fasterxml.jackson.core.type.TypeReference;
import com.fasterxml.jackson.databind.ObjectMapper;
import io.appium.java_client.AppiumBy;
import io.appium.java_client.AppiumDriver;
import org.openqa.selenium.By;
import org.openqa.selenium.Dimension;
import org.openqa.selenium.WebElement;
import org.openqa.selenium.interactions.PointerInput;
import org.openqa.selenium.interactions.Sequence;

import java.time.Duration;
import java.util.Collections;
import java.util.List;
import java.util.Map;

/**
 * Built-in mobile automation keywords exposed to Groovy scripts.
 */
public final class Mobile {

    private static final AppiumDriverManager MANAGER = new AppiumDriverManager();

    private Mobile() {
    }

    public static void setVariables(Map<String, Object> variables) {
        MANAGER.setVariables(variables);
    }

    public static void setSelectedDevice(Map<String, Object> device) {
        MANAGER.setSelectedDevice(device);
    }

    public static void startApplication() {
        startApplication((Map<String, Object>) null);
    }

    public static void startApplication(String appOrPlatform, Map<String, Object> capabilities) {
        runStep("mobile.startApplication", () -> {
            if (isLegacyPlatform(appOrPlatform)) {
                MANAGER.startSession(appOrPlatform, capabilities);
            } else {
                Map<String, Object> merged = capabilities == null ? new java.util.HashMap<>() : new java.util.HashMap<>(capabilities);
                if (appOrPlatform != null && !appOrPlatform.isBlank()) merged.put("appium:app", appOrPlatform);
                MANAGER.startSession(null, merged);
            }
            return null;
        });
    }

    public static void startApplication(String platform, String appPath) {
        runStep("mobile.startApplication", () -> {
            MANAGER.startSession(platform, appPath);
            return null;
        });
    }

    /** A single argument is the app path; Android/iOS remain accepted for old scripts. */
    public static void startApplication(String appOrPlatform) {
        startApplication(appOrPlatform, (Map<String, Object>) null);
    }

    private static boolean isLegacyPlatform(String value) {
        return "android".equalsIgnoreCase(value) || "ios".equalsIgnoreCase(value);
    }

    public static void startApplication(Map<String, Object> capabilities) {
        startApplication((String) null, capabilities);
    }

    public static void startApplication(String platform, String appPath, Map<String, Object> capabilities) {
        runStep("mobile.startApplication", () -> {
            Map<String, Object> merged = capabilities == null ? new java.util.HashMap<>() : new java.util.HashMap<>(capabilities);
            if (appPath != null && !appPath.isEmpty()) {
                merged.put("appium:app", appPath);
            }
            MANAGER.startSession(platform, merged);
            return null;
        });
    }

    public static void startApplication(String platform, String appPath, String capabilities) {
        startApplication(platform, appPath, parseCapabilities(capabilities));
    }

    public static void startExistingApplication(String bundleId) {
        startExistingApplication((String) null, bundleId, (Map<String, Object>) null);
    }

    public static void startExistingApplication(String bundleId, Map<String, Object> capabilities) {
        startExistingApplication((String) null, bundleId, capabilities);
    }

    public static void startExistingApplication(String platform, String bundleId) {
        startExistingApplication(platform, bundleId, (Map<String, Object>) null);
    }

    public static void startExistingApplication(String platform, String bundleId, Map<String, Object> capabilities) {
        runStep("mobile.startExistingApplication", () -> {
            MANAGER.startSession(platform, bundleId, capabilities);
            return null;
        });
    }

    public static void startExistingApplication(String platform, String bundleId, String capabilities) {
        startExistingApplication(platform, bundleId, parseCapabilities(capabilities));
    }

    private static Map<String, Object> parseCapabilities(String raw) {
        Map<String, Object> result = new java.util.HashMap<>();
        if (raw == null) {
            return result;
        }
        String trimmed = raw.trim();
        if (trimmed.isEmpty()) {
            return result;
        }
        try {
            ObjectMapper mapper = new ObjectMapper();
            Map<String, Object> parsed = mapper.readValue(trimmed, new TypeReference<Map<String, Object>>() {});
            if (parsed != null) {
                return parsed;
            }
        } catch (Exception ignored) {
            // Fall through to simple `{k: v}` parsing (e.g. Dart Map.toString()).
        }
        if (trimmed.startsWith("{") && trimmed.endsWith("}")) {
            String inner = trimmed.substring(1, trimmed.length() - 1).trim();
            if (!inner.isEmpty()) {
                for (String part : inner.split(",")) {
                    int idx = part.indexOf(':');
                    if (idx > 0) {
                        String key = part.substring(0, idx).trim();
                        String val = part.substring(idx + 1).trim();
                        if (!key.isEmpty()) {
                            result.put(key, val);
                        }
                    }
                }
            }
        }
        return result;
    }

    public static void closeApplication() {
        runStep("mobile.closeApplication", () -> {
            MANAGER.closeSession();
            return null;
        });
    }

    public static void closeSession() {
        closeApplication();
    }

    public static void tap(TestObject object) {
        tap(object, 10);
    }

    public static void tap(TestObject object, int timeoutInSeconds) {
        tap(object, timeoutInSeconds, FailureHandling.STOP_ON_FAILURE);
    }

    public static void tap(TestObject object, FailureHandling handling) {
        tap(object, 10, handling);
    }

    public static void tap(TestObject object, int timeoutInSeconds, FailureHandling handling) {
        runStep("mobile.tap", () -> {
            WebElement element = findElement(object, timeoutInSeconds);
            element.click();
            return null;
        }, handling);
    }

    public static void doubleTap(TestObject object) {
        doubleTap(object, 10);
    }

    public static void doubleTap(TestObject object, int timeoutInSeconds) {
        doubleTap(object, timeoutInSeconds, FailureHandling.STOP_ON_FAILURE);
    }

    public static void doubleTap(TestObject object, FailureHandling handling) {
        doubleTap(object, 10, handling);
    }

    public static void doubleTap(TestObject object, int timeoutInSeconds, FailureHandling handling) {
        runStep("mobile.doubleTap", () -> {
            WebElement element = findElement(object, timeoutInSeconds);
            AppiumDriver driver = MANAGER.getDriver();
            PointerInput finger = new PointerInput(PointerInput.Kind.TOUCH, "finger");
            Sequence seq = new Sequence(finger, 1)
                    .addAction(finger.createPointerMove(Duration.ZERO, PointerInput.Origin.fromElement(element), 0, 0))
                    .addAction(finger.createPointerDown(PointerInput.MouseButton.LEFT.asArg()))
                    .addAction(finger.createPointerUp(PointerInput.MouseButton.LEFT.asArg()))
                    .addAction(finger.createPointerMove(Duration.ZERO, PointerInput.Origin.fromElement(element), 0, 0))
                    .addAction(finger.createPointerDown(PointerInput.MouseButton.LEFT.asArg()))
                    .addAction(finger.createPointerUp(PointerInput.MouseButton.LEFT.asArg()));
            driver.perform(Collections.singletonList(seq));
            return null;
        }, handling);
    }

    public static void longPress(TestObject object) {
        longPress(object, 2000);
    }

    public static void longPress(TestObject object, int durationMs) {
        longPress(object, durationMs, 10);
    }

    public static void longPress(TestObject object, int durationMs, int timeoutInSeconds) {
        longPress(object, durationMs, timeoutInSeconds, FailureHandling.STOP_ON_FAILURE);
    }

    public static void longPress(TestObject object, int durationMs, FailureHandling handling) {
        longPress(object, durationMs, 10, handling);
    }

    public static void longPress(TestObject object, int durationMs, int timeoutInSeconds, FailureHandling handling) {
        runStep("mobile.longPress", () -> {
            WebElement element = findElement(object, timeoutInSeconds);
            AppiumDriver driver = MANAGER.getDriver();
            PointerInput finger = new PointerInput(PointerInput.Kind.TOUCH, "finger");
            Sequence seq = new Sequence(finger, 1)
                    .addAction(finger.createPointerMove(Duration.ZERO, PointerInput.Origin.fromElement(element), 0, 0))
                    .addAction(finger.createPointerDown(PointerInput.MouseButton.LEFT.asArg()))
                    .addAction(finger.createPointerMove(Duration.ofMillis(durationMs), PointerInput.Origin.fromElement(element), 0, 0))
                    .addAction(finger.createPointerUp(PointerInput.MouseButton.LEFT.asArg()));
            driver.perform(Collections.singletonList(seq));
            return null;
        }, handling);
    }

    public static void dragAndDrop(TestObject source, TestObject target) {
        dragAndDrop(source, target, 10);
    }

    public static void dragAndDrop(TestObject source, TestObject target, int timeoutInSeconds) {
        dragAndDrop(source, target, timeoutInSeconds, FailureHandling.STOP_ON_FAILURE);
    }

    public static void dragAndDrop(TestObject source, TestObject target, FailureHandling handling) {
        dragAndDrop(source, target, 10, handling);
    }

    public static void dragAndDrop(TestObject source, TestObject target, int timeoutInSeconds, FailureHandling handling) {
        runStep("mobile.dragAndDrop", () -> {
            WebElement sourceElement = findElement(source, timeoutInSeconds);
            WebElement targetElement = findElement(target, timeoutInSeconds);
            AppiumDriver driver = MANAGER.getDriver();
            PointerInput finger = new PointerInput(PointerInput.Kind.TOUCH, "finger");
            Sequence seq = new Sequence(finger, 1)
                    .addAction(finger.createPointerMove(Duration.ZERO, PointerInput.Origin.fromElement(sourceElement), 0, 0))
                    .addAction(finger.createPointerDown(PointerInput.MouseButton.LEFT.asArg()))
                    .addAction(finger.createPointerMove(Duration.ofMillis(500), PointerInput.Origin.fromElement(targetElement), 0, 0))
                    .addAction(finger.createPointerUp(PointerInput.MouseButton.LEFT.asArg()));
            driver.perform(Collections.singletonList(seq));
            return null;
        }, handling);
    }

    public static void swipeWithDuration(int startX, int startY, int endX, int endY, int durationMs) {
        runStep("mobile.swipeWithDuration", () -> {
            AppiumDriver driver = MANAGER.getDriver();
            PointerInput finger = new PointerInput(PointerInput.Kind.TOUCH, "finger");
            Sequence seq = new Sequence(finger, 1)
                    .addAction(finger.createPointerMove(Duration.ZERO, PointerInput.Origin.viewport(), startX, startY))
                    .addAction(finger.createPointerDown(PointerInput.MouseButton.LEFT.asArg()))
                    .addAction(finger.createPointerMove(Duration.ofMillis(durationMs), PointerInput.Origin.viewport(), endX, endY))
                    .addAction(finger.createPointerUp(PointerInput.MouseButton.LEFT.asArg()));
            driver.perform(Collections.singletonList(seq));
            return null;
        });
    }

    public static int getDeviceWidth() {
        return runStep("mobile.getDeviceWidth", () -> {
            AppiumDriver driver = MANAGER.getDriver();
            Dimension size = driver.manage().window().getSize();
            return size.getWidth();
        });
    }

    public static int getDeviceHeight() {
        return runStep("mobile.getDeviceHeight", () -> {
            AppiumDriver driver = MANAGER.getDriver();
            Dimension size = driver.manage().window().getSize();
            return size.getHeight();
        });
    }

    public static String getDeviceOrientation() {
        return runStep("mobile.getDeviceOrientation", () -> {
            AppiumDriver driver = MANAGER.getDriver();
            return (String) driver.execute("getOrientation", Map.of()).getValue();
        });
    }

    public static void setDeviceOrientation(String orientation) {
        runStep("mobile.setDeviceOrientation", () -> {
            AppiumDriver driver = MANAGER.getDriver();
            driver.execute("setOrientation", Map.of("orientation", orientation.toUpperCase()));
            return null;
        });
    }

    @SuppressWarnings("unchecked")
    public static void switchToWebView() {
        runStep("mobile.switchToWebView", () -> {
            AppiumDriver driver = MANAGER.getDriver();
            List<String> contexts = (List<String>) driver.execute("getContexts", Map.of());
            String target = null;
            for (String context : contexts) {
                if (context.toUpperCase().contains("WEBVIEW")) {
                    target = context;
                    break;
                }
            }
            if (target == null) {
                throw new RuntimeException("No WebView context found");
            }
            driver.execute("switchToContext", Map.of("name", target));
            return null;
        });
    }

    public static void switchToWebView(String context) {
        runStep("mobile.switchToWebView", () -> {
            AppiumDriver driver = MANAGER.getDriver();
            driver.execute("switchToContext", Map.of("name", context));
            return null;
        });
    }

    public static void switchToNativeApp() {
        runStep("mobile.switchToNativeApp", () -> {
            AppiumDriver driver = MANAGER.getDriver();
            driver.execute("switchToContext", Map.of("name", "NATIVE_APP"));
            return null;
        });
    }

    public static String getCurrentContext() {
        return runStep("mobile.getCurrentContext", () -> {
            AppiumDriver driver = MANAGER.getDriver();
            return (String) driver.execute("getCurrentContextHandle", Map.of()).getValue();
        });
    }

    public static void pressBack() {
        runStep("mobile.pressBack", () -> {
            AppiumDriver driver = MANAGER.getDriver();
            driver.execute("pressBack", Map.of());
            return null;
        });
    }

    public static void openNotifications() {
        runStep("mobile.openNotifications", () -> {
            AppiumDriver driver = MANAGER.getDriver();
            driver.execute("openNotifications", Map.of());
            return null;
        });
    }

    public static Map<String, Object> executeMobileCommand(String command) {
        return executeMobileCommand(command, null);
    }

    @SuppressWarnings("unchecked")
    public static Map<String, Object> executeMobileCommand(String command, Map<String, Object> arguments) {
        return runStep("mobile.executeMobileCommand", () -> {
            AppiumDriver driver = MANAGER.getDriver();
            Map<String, Object> payload = new java.util.HashMap<>();
            payload.put("command", command);
            if (arguments != null) {
                payload.put("args", arguments);
            }
            Object result = driver.executeScript("mobile: " + command, payload);
            if (result instanceof Map) {
                return (Map<String, Object>) result;
            }
            Map<String, Object> wrapped = new java.util.HashMap<>();
            wrapped.put("result", result);
            return wrapped;
        });
    }

    public static void setText(TestObject object, String text) {
        setText(object, text, 10);
    }

    public static void setText(TestObject object, String text, int timeoutInSeconds) {
        setText(object, text, timeoutInSeconds, FailureHandling.STOP_ON_FAILURE);
    }

    public static void setText(TestObject object, String text, FailureHandling handling) {
        setText(object, text, 10, handling);
    }

    public static void setText(TestObject object, String text, int timeoutInSeconds, FailureHandling handling) {
        runStep("mobile.setText", () -> {
            WebElement element = findElement(object, timeoutInSeconds);
            element.clear();
            element.sendKeys(text);
            return null;
        }, handling);
    }

    public static void clearText(TestObject object) {
        clearText(object, 10);
    }

    public static void clearText(TestObject object, int timeoutInSeconds) {
        clearText(object, timeoutInSeconds, FailureHandling.STOP_ON_FAILURE);
    }

    public static void clearText(TestObject object, FailureHandling handling) {
        clearText(object, 10, handling);
    }

    public static void clearText(TestObject object, int timeoutInSeconds, FailureHandling handling) {
        runStep("mobile.clearText", () -> {
            WebElement element = findElement(object, timeoutInSeconds);
            element.clear();
            return null;
        }, handling);
    }

    public static void sendKeys(TestObject object, String text) {
        sendKeys(object, text, 10);
    }

    public static void sendKeys(TestObject object, String text, int timeoutInSeconds) {
        sendKeys(object, text, timeoutInSeconds, FailureHandling.STOP_ON_FAILURE);
    }

    public static void sendKeys(TestObject object, String text, FailureHandling handling) {
        sendKeys(object, text, 10, handling);
    }

    public static void sendKeys(TestObject object, String text, int timeoutInSeconds, FailureHandling handling) {
        runStep("mobile.sendKeys", () -> {
            WebElement element = findElement(object, timeoutInSeconds);
            element.sendKeys(text);
            return null;
        }, handling);
    }

    public static void hideKeyboard() {
        hideKeyboard(FailureHandling.STOP_ON_FAILURE);
    }

    public static void hideKeyboard(FailureHandling handling) {
        runStep("mobile.hideKeyboard", () -> {
            AppiumDriver driver = MANAGER.getDriver();
            driver.executeScript("mobile: hideKeyboard", Collections.emptyMap());
            return null;
        }, handling);
    }

    public static String getText(TestObject object) {
        return getText(object, 10);
    }

    public static String getText(TestObject object, int timeoutInSeconds) {
        return getText(object, timeoutInSeconds, FailureHandling.STOP_ON_FAILURE);
    }

    public static String getText(TestObject object, int timeoutInSeconds, FailureHandling handling) {
        return runStep("mobile.getText", () -> {
            WebElement element = findElement(object, timeoutInSeconds);
            return element.getText();
        }, handling);
    }

    public static boolean verifyElementExist(TestObject object) {
        return verifyElementExist(object, 10);
    }

    public static boolean verifyElementExist(TestObject object, int timeoutInSeconds) {
        return verifyElementExist(object, timeoutInSeconds, FailureHandling.STOP_ON_FAILURE);
    }

    public static boolean verifyElementExist(TestObject object, FailureHandling handling) {
        return verifyElementExist(object, 10, handling);
    }

    public static boolean verifyElementExist(TestObject object, int timeoutInSeconds, FailureHandling handling) {
        return runStep("mobile.verifyElementExist", () -> {
            AppiumDriver driver = MANAGER.getDriver();
            for (By by : resolveAll(object)) {
                if (!driver.findElements(by).isEmpty()) {
                    return true;
                }
            }
            return false;
        }, handling);
    }

    public static boolean verifyElementPresent(TestObject object) {
        return verifyElementExist(object);
    }

    public static boolean verifyElementPresent(TestObject object, int timeoutInSeconds) {
        return verifyElementExist(object, timeoutInSeconds);
    }

    public static boolean verifyElementPresent(TestObject object, int timeoutInSeconds, FailureHandling handling) {
        return verifyElementExist(object, timeoutInSeconds, handling);
    }

    public static boolean verifyElementNotExist(TestObject object) {
        return verifyElementNotExist(object, 10);
    }

    public static boolean verifyElementNotExist(TestObject object, int timeoutInSeconds) {
        return verifyElementNotExist(object, timeoutInSeconds, FailureHandling.STOP_ON_FAILURE);
    }

    public static boolean verifyElementNotExist(TestObject object, FailureHandling handling) {
        return verifyElementNotExist(object, 10, handling);
    }

    public static boolean verifyElementNotExist(TestObject object, int timeoutInSeconds, FailureHandling handling) {
        return runStep("mobile.verifyElementNotExist", () -> !elementExists(object, timeoutInSeconds), handling);
    }

    public static boolean verifyElementNotPresent(TestObject object) {
        return verifyElementNotExist(object);
    }

    public static boolean verifyElementNotPresent(TestObject object, int timeoutInSeconds) {
        return verifyElementNotExist(object, timeoutInSeconds);
    }

    public static boolean verifyElementNotPresent(TestObject object, int timeoutInSeconds, FailureHandling handling) {
        return verifyElementNotExist(object, timeoutInSeconds, handling);
    }

    public static boolean verifyElementVisible(TestObject object) {
        return verifyElementVisible(object, 10);
    }

    public static boolean verifyElementVisible(TestObject object, int timeoutInSeconds) {
        return verifyElementVisible(object, timeoutInSeconds, FailureHandling.STOP_ON_FAILURE);
    }

    public static boolean verifyElementVisible(TestObject object, FailureHandling handling) {
        return verifyElementVisible(object, 10, handling);
    }

    public static boolean verifyElementVisible(TestObject object, int timeoutInSeconds, FailureHandling handling) {
        return runStep("mobile.verifyElementVisible", () -> findElement(object, timeoutInSeconds).isDisplayed(), handling);
    }

    public static boolean verifyElementNotVisible(TestObject object) {
        return verifyElementNotVisible(object, 10);
    }

    public static boolean verifyElementNotVisible(TestObject object, int timeoutInSeconds) {
        return verifyElementNotVisible(object, timeoutInSeconds, FailureHandling.STOP_ON_FAILURE);
    }

    public static boolean verifyElementNotVisible(TestObject object, FailureHandling handling) {
        return verifyElementNotVisible(object, 10, handling);
    }

    public static boolean verifyElementNotVisible(TestObject object, int timeoutInSeconds, FailureHandling handling) {
        return runStep("mobile.verifyElementNotVisible", () -> !findElement(object, timeoutInSeconds).isDisplayed(), handling);
    }

    public static boolean verifyElementText(TestObject object, String text) {
        return verifyElementText(object, text, 10);
    }

    public static boolean verifyElementText(TestObject object, String text, int timeoutInSeconds) {
        return verifyElementText(object, text, timeoutInSeconds, FailureHandling.STOP_ON_FAILURE);
    }

    public static boolean verifyElementText(TestObject object, String text, FailureHandling handling) {
        return verifyElementText(object, text, 10, handling);
    }

    public static boolean verifyElementText(TestObject object, String text, int timeoutInSeconds, FailureHandling handling) {
        return runStep("mobile.verifyElementText", () -> text.equals(findElement(object, timeoutInSeconds).getText()), handling);
    }

    public static boolean verifyElementChecked(TestObject object) {
        return verifyElementChecked(object, 10);
    }

    public static boolean verifyElementChecked(TestObject object, int timeoutInSeconds) {
        return verifyElementChecked(object, timeoutInSeconds, FailureHandling.STOP_ON_FAILURE);
    }

    public static boolean verifyElementChecked(TestObject object, FailureHandling handling) {
        return verifyElementChecked(object, 10, handling);
    }

    public static boolean verifyElementChecked(TestObject object, int timeoutInSeconds, FailureHandling handling) {
        return runStep("mobile.verifyElementChecked", () -> findElement(object, timeoutInSeconds).isSelected(), handling);
    }

    public static boolean verifyElementNotChecked(TestObject object) {
        return verifyElementNotChecked(object, 10);
    }

    public static boolean verifyElementNotChecked(TestObject object, int timeoutInSeconds) {
        return verifyElementNotChecked(object, timeoutInSeconds, FailureHandling.STOP_ON_FAILURE);
    }

    public static boolean verifyElementNotChecked(TestObject object, FailureHandling handling) {
        return verifyElementNotChecked(object, 10, handling);
    }

    public static boolean verifyElementNotChecked(TestObject object, int timeoutInSeconds, FailureHandling handling) {
        return runStep("mobile.verifyElementNotChecked", () -> !findElement(object, timeoutInSeconds).isSelected(), handling);
    }

    public static boolean verifyElementHasAttribute(TestObject object, String attribute) {
        return verifyElementHasAttribute(object, attribute, 10);
    }

    public static boolean verifyElementHasAttribute(TestObject object, String attribute, int timeoutInSeconds) {
        return verifyElementHasAttribute(object, attribute, timeoutInSeconds, FailureHandling.STOP_ON_FAILURE);
    }

    public static boolean verifyElementHasAttribute(TestObject object, String attribute, FailureHandling handling) {
        return verifyElementHasAttribute(object, attribute, 10, handling);
    }

    public static boolean verifyElementHasAttribute(TestObject object, String attribute, int timeoutInSeconds, FailureHandling handling) {
        return runStep("mobile.verifyElementHasAttribute", () -> findElement(object, timeoutInSeconds).getAttribute(attribute) != null, handling);
    }

    public static boolean verifyElementNotHasAttribute(TestObject object, String attribute) {
        return verifyElementNotHasAttribute(object, attribute, 10);
    }

    public static boolean verifyElementNotHasAttribute(TestObject object, String attribute, int timeoutInSeconds) {
        return verifyElementNotHasAttribute(object, attribute, timeoutInSeconds, FailureHandling.STOP_ON_FAILURE);
    }

    public static boolean verifyElementNotHasAttribute(TestObject object, String attribute, FailureHandling handling) {
        return verifyElementNotHasAttribute(object, attribute, 10, handling);
    }

    public static boolean verifyElementNotHasAttribute(TestObject object, String attribute, int timeoutInSeconds, FailureHandling handling) {
        return runStep("mobile.verifyElementNotHasAttribute", () -> findElement(object, timeoutInSeconds).getAttribute(attribute) == null, handling);
    }

    public static boolean verifyElementAttributeValue(TestObject object, String attribute, String value) {
        return verifyElementAttributeValue(object, attribute, value, 10);
    }

    public static boolean verifyElementAttributeValue(TestObject object, String attribute, String value, int timeoutInSeconds) {
        return verifyElementAttributeValue(object, attribute, value, timeoutInSeconds, FailureHandling.STOP_ON_FAILURE);
    }

    public static boolean verifyElementAttributeValue(TestObject object, String attribute, String value, FailureHandling handling) {
        return verifyElementAttributeValue(object, attribute, value, 10, handling);
    }

    public static boolean verifyElementAttributeValue(TestObject object, String attribute, String value, int timeoutInSeconds, FailureHandling handling) {
        return runStep("mobile.verifyElementAttributeValue", () -> value.equals(findElement(object, timeoutInSeconds).getAttribute(attribute)), handling);
    }

    public static boolean waitForElementPresent(TestObject object) {
        return waitForElementPresent(object, 10);
    }

    public static boolean waitForElementPresent(TestObject object, int timeoutInSeconds) {
        return waitForElementPresent(object, timeoutInSeconds, FailureHandling.STOP_ON_FAILURE);
    }

    public static boolean waitForElementPresent(TestObject object, FailureHandling handling) {
        return waitForElementPresent(object, 10, handling);
    }

    public static boolean waitForElementPresent(TestObject object, int timeoutInSeconds, FailureHandling handling) {
        return runStep("mobile.waitForElementPresent", () -> {
            findElement(object, timeoutInSeconds);
            return true;
        }, handling);
    }

    public static boolean waitForElementNotPresent(TestObject object) {
        return waitForElementNotPresent(object, 10);
    }

    public static boolean waitForElementNotPresent(TestObject object, int timeoutInSeconds) {
        return waitForElementNotPresent(object, timeoutInSeconds, FailureHandling.STOP_ON_FAILURE);
    }

    public static boolean waitForElementNotPresent(TestObject object, FailureHandling handling) {
        return waitForElementNotPresent(object, 10, handling);
    }

    public static boolean waitForElementNotPresent(TestObject object, int timeoutInSeconds, FailureHandling handling) {
        return runStep("mobile.waitForElementNotPresent", () -> !elementExists(object, timeoutInSeconds), handling);
    }

    public static boolean waitForElementHasAttribute(TestObject object, String attribute) {
        return waitForElementHasAttribute(object, attribute, 10);
    }

    public static boolean waitForElementHasAttribute(TestObject object, String attribute, int timeoutInSeconds) {
        return waitForElementHasAttribute(object, attribute, timeoutInSeconds, FailureHandling.STOP_ON_FAILURE);
    }

    public static boolean waitForElementHasAttribute(TestObject object, String attribute, FailureHandling handling) {
        return waitForElementHasAttribute(object, attribute, 10, handling);
    }

    public static boolean waitForElementHasAttribute(TestObject object, String attribute, int timeoutInSeconds, FailureHandling handling) {
        return runStep("mobile.waitForElementHasAttribute", () -> {
            long deadline = System.currentTimeMillis() + (timeoutInSeconds * 1000L);
            while (System.currentTimeMillis() < deadline) {
                WebElement element = findElement(object, 1);
                if (element != null && element.getAttribute(attribute) != null) {
                    return true;
                }
                try {
                    Thread.sleep(500);
                } catch (InterruptedException e) {
                    Thread.currentThread().interrupt();
                    break;
                }
            }
            return false;
        }, handling);
    }

    public static boolean waitForElementNotHasAttribute(TestObject object, String attribute) {
        return waitForElementNotHasAttribute(object, attribute, 10);
    }

    public static boolean waitForElementNotHasAttribute(TestObject object, String attribute, int timeoutInSeconds) {
        return waitForElementNotHasAttribute(object, attribute, timeoutInSeconds, FailureHandling.STOP_ON_FAILURE);
    }

    public static boolean waitForElementNotHasAttribute(TestObject object, String attribute, FailureHandling handling) {
        return waitForElementNotHasAttribute(object, attribute, 10, handling);
    }

    public static boolean waitForElementNotHasAttribute(TestObject object, String attribute, int timeoutInSeconds, FailureHandling handling) {
        return runStep("mobile.waitForElementNotHasAttribute", () -> {
            long deadline = System.currentTimeMillis() + (timeoutInSeconds * 1000L);
            while (System.currentTimeMillis() < deadline) {
                WebElement element = findElement(object, 1);
                if (element == null || element.getAttribute(attribute) == null) {
                    return true;
                }
                try {
                    Thread.sleep(500);
                } catch (InterruptedException e) {
                    Thread.currentThread().interrupt();
                    break;
                }
            }
            return false;
        }, handling);
    }

    public static boolean waitForElementAttributeValue(TestObject object, String attribute, String value) {
        return waitForElementAttributeValue(object, attribute, value, 10);
    }

    public static boolean waitForElementAttributeValue(TestObject object, String attribute, String value, int timeoutInSeconds) {
        return waitForElementAttributeValue(object, attribute, value, timeoutInSeconds, FailureHandling.STOP_ON_FAILURE);
    }

    public static boolean waitForElementAttributeValue(TestObject object, String attribute, String value, FailureHandling handling) {
        return waitForElementAttributeValue(object, attribute, value, 10, handling);
    }

    public static boolean waitForElementAttributeValue(TestObject object, String attribute, String value, int timeoutInSeconds, FailureHandling handling) {
        return runStep("mobile.waitForElementAttributeValue", () -> {
            long deadline = System.currentTimeMillis() + (timeoutInSeconds * 1000L);
            while (System.currentTimeMillis() < deadline) {
                WebElement element = findElement(object, 1);
                if (element != null && value.equals(element.getAttribute(attribute))) {
                    return true;
                }
                try {
                    Thread.sleep(500);
                } catch (InterruptedException e) {
                    Thread.currentThread().interrupt();
                    break;
                }
            }
            return false;
        }, handling);
    }

    public static void delay(int seconds) {
        runStep("mobile.delay", () -> {
            try {
                Thread.sleep(seconds * 1000L);
            } catch (InterruptedException e) {
                Thread.currentThread().interrupt();
            }
            return null;
        });
    }

    public static void scrollToText(String text) {
        runStep("mobile.scrollToText", () -> {
            AppiumDriver driver = MANAGER.getDriver();
            // Android UiAutomator2 strategy.
            String uiAutomator = "new UiScrollable(new UiSelector().scrollable(true)).scrollIntoView(new UiSelector().text(\"" + text.replace("\"", "\\\"") + "\"))";
            driver.findElement(AppiumBy.androidUIAutomator(uiAutomator));
            return null;
        });
    }

    public static void swipe(int startX, int startY, int endX, int endY) {
        swipe(startX, startY, endX, endY, Duration.ofMillis(500));
    }

    public static void swipe(int startX, int startY, int endX, int endY, Duration duration) {
        runStep("mobile.swipe", () -> {
            AppiumDriver driver = MANAGER.getDriver();
            PointerInput finger = new PointerInput(PointerInput.Kind.TOUCH, "finger");
            Sequence swipe = new Sequence(finger, 1)
                    .addAction(finger.createPointerMove(Duration.ZERO, PointerInput.Origin.viewport(), startX, startY))
                    .addAction(finger.createPointerDown(PointerInput.MouseButton.LEFT.asArg()))
                    .addAction(finger.createPointerMove(duration, PointerInput.Origin.viewport(), endX, endY))
                    .addAction(finger.createPointerUp(PointerInput.MouseButton.LEFT.asArg()));
            driver.perform(Collections.singletonList(swipe));
            return null;
        });
    }

    public static String takeScreenshot() {
        return runStep("mobile.takeScreenshot", () ->
                ((org.openqa.selenium.TakesScreenshot) MANAGER.getDriver())
                        .getScreenshotAs(org.openqa.selenium.OutputType.BASE64));
    }

    private static WebElement findElement(TestObject object) {
        return findElement(object, 10);
    }

    private static boolean elementExists(TestObject object, int timeoutInSeconds) {
        AppiumDriver driver = MANAGER.getDriver();
        long deadline = System.currentTimeMillis() + (timeoutInSeconds * 1000L);
        while (System.currentTimeMillis() < deadline) {
            for (By by : resolveAll(object)) {
                if (!driver.findElements(by).isEmpty()) {
                    return true;
                }
            }
            try {
                Thread.sleep(500);
            } catch (InterruptedException e) {
                Thread.currentThread().interrupt();
                break;
            }
        }
        return false;
    }

    private static WebElement findElement(TestObject object, int timeoutInSeconds) {
        AppiumDriver driver = MANAGER.getDriver();
        long deadline = System.currentTimeMillis() + (timeoutInSeconds * 1000L);
        while (System.currentTimeMillis() < deadline) {
            for (By by : resolveAll(object)) {
                List<WebElement> elements = driver.findElements(by);
                if (!elements.isEmpty()) {
                    return elements.get(0);
                }
            }
            try {
                Thread.sleep(500);
            } catch (InterruptedException e) {
                Thread.currentThread().interrupt();
                break;
            }
        }
        throw new RuntimeException("Mobile element not found: " + object.getName());
    }

    private static List<By> resolveAll(TestObject object) {
        return com.automationstudio.groovy.keywords.LocatorResolver.resolveAll(object);
    }

    private static <T> T runStep(String keywordId, StepAction<T> action) {
        return runStep(keywordId, action, FailureHandling.STOP_ON_FAILURE);
    }

    private static <T> T runStep(String keywordId, StepAction<T> action, FailureHandling handling) {
        JsonProtocol.stepStarted(keywordId);
        long start = System.currentTimeMillis();
        try {
            T result = action.run();
            long duration = System.currentTimeMillis() - start;
            JsonProtocol.stepFinished(keywordId, true, duration, result == null ? null : result.toString(), null);
            return result;
        } catch (Exception e) {
            long duration = System.currentTimeMillis() - start;
            JsonProtocol.stepFinished(keywordId, false, duration, null, e.getMessage());
            if (handling == FailureHandling.STOP_ON_FAILURE) {
                throw new RuntimeException(e);
            }
            if (handling == FailureHandling.CONTINUE_ON_FAILURE) {
                JsonProtocol.log("warn", "Continuing after failure in " + keywordId + ": " + e.getMessage());
            }
            return null;
        }
    }

    @FunctionalInterface
    private interface StepAction<T> {
        T run() throws Exception;
    }
}
