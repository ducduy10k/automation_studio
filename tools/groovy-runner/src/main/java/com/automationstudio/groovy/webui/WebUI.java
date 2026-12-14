package com.automationstudio.groovy.webui;

import com.automationstudio.groovy.JsonProtocol;
import com.automationstudio.groovy.ObjectRepository;
import com.automationstudio.groovy.TestObject;
import com.automationstudio.groovy.drivers.WebDriverManager;
import com.automationstudio.groovy.model.FailureHandling;
import org.openqa.selenium.By;
import org.openqa.selenium.WebDriver;
import org.openqa.selenium.WebElement;
import org.openqa.selenium.interactions.Actions;
import org.openqa.selenium.support.ui.ExpectedConditions;
import org.openqa.selenium.support.ui.Select;
import org.openqa.selenium.support.ui.WebDriverWait;

import java.time.Duration;
import java.util.List;
import java.util.Set;

/**
 * Built-in web automation keywords exposed to Groovy scripts.
 *
 * <p>These methods mirror the API commonly used in automation scripts while
 * being backed by the Automation Studio runtime instead of any vendor runtime.</p>
 */
public final class WebUI {

    private static final WebDriverManager MANAGER = new WebDriverManager();

    private WebUI() {
    }

    public static void openBrowser(String url) {
        openBrowser(url, false);
    }

    public static void openBrowser() {
        openBrowser(null, false);
    }

    public static void openBrowser(String url, boolean headless) {
        runStep("web.openBrowser", () -> {
            MANAGER.openBrowser(null, headless);
            if (url != null && !url.isBlank()) {
                MANAGER.getDriver().get(url);
            }
            return null;
        });
    }

    public static void navigateToUrl(String url) {
        runStep("web.navigateToUrl", () -> {
            MANAGER.getDriver().get(url);
            return null;
        });
    }

    public static void maximizeWindow() {
        runStep("web.maximizeWindow", () -> {
            MANAGER.getDriver().manage().window().maximize();
            return null;
        });
    }

    public static void click(TestObject object) {
        click(object, FailureHandling.STOP_ON_FAILURE);
    }

    public static void click(TestObject object, FailureHandling handling) {
        runStep("web.click", () -> {
            WebElement element = findElement(object);
            element.click();
            return null;
        }, handling);
    }

    public static void setText(TestObject object, String text) {
        setText(object, text, FailureHandling.STOP_ON_FAILURE);
    }

    public static void setText(TestObject object, String text, FailureHandling handling) {
        runStep("web.setText", () -> {
            WebElement element = findElement(object);
            element.clear();
            element.sendKeys(text);
            return null;
        }, handling);
    }

    public static boolean verifyElementPresent(TestObject object, int timeoutSeconds) {
        return verifyElementPresent(object, timeoutSeconds, FailureHandling.STOP_ON_FAILURE);
    }

    public static boolean verifyElementPresent(TestObject object, int timeoutSeconds, FailureHandling handling) {
        return runStep("web.verifyElementPresent", () -> {
            try {
                MANAGER.getDriver().manage().timeouts().implicitlyWait(Duration.ofSeconds(timeoutSeconds));
                List<WebElement> elements = MANAGER.getDriver().findElements(resolveFirst(object));
                return !elements.isEmpty();
            } finally {
                MANAGER.getDriver().manage().timeouts().implicitlyWait(Duration.ofSeconds(0));
            }
        }, handling);
    }

    public static boolean waitForElementVisible(TestObject object, int timeoutSeconds) {
        return waitForElementVisible(object, timeoutSeconds, FailureHandling.STOP_ON_FAILURE);
    }

    public static boolean waitForElementVisible(TestObject object, int timeoutSeconds, FailureHandling handling) {
        return runStep("web.waitForElementVisible", () -> {
            long deadline = System.currentTimeMillis() + timeoutSeconds * 1000L;
            while (System.currentTimeMillis() < deadline) {
                List<WebElement> elements = MANAGER.getDriver().findElements(resolveFirst(object));
                if (!elements.isEmpty() && elements.get(0).isDisplayed()) {
                    return true;
                }
                Thread.sleep(250);
            }
            return false;
        }, handling);
    }

    public static boolean waitForElementPresent(TestObject object, int timeoutSeconds) {
        return verifyElementPresent(object, timeoutSeconds);
    }

    public static void waitForPageLoad(int timeoutSeconds) {
        runStep("web.waitForPageLoad", () -> {
            long deadline = System.currentTimeMillis() + timeoutSeconds * 1000L;
            while (System.currentTimeMillis() < deadline) {
                if (MANAGER.getDriver().getTitle() != null) {
                    break;
                }
                Thread.sleep(250);
            }
            return null;
        });
    }

    public static void delay(int seconds) {
        runStep("web.delay", () -> {
            Thread.sleep(seconds * 1000L);
            return null;
        });
    }

    public static String takeScreenshot() {
        return runStep("web.takeScreenshot", () ->
                ((org.openqa.selenium.TakesScreenshot) MANAGER.getDriver())
                        .getScreenshotAs(org.openqa.selenium.OutputType.BASE64),
                FailureHandling.STOP_ON_FAILURE);
    }

    public static void closeBrowser() {
        runStep("web.closeBrowser", () -> {
            MANAGER.closeBrowser();
            return null;
        });
    }

    // ==================== Navigation ====================

    public static void back() {
        runStep("web.back", () -> {
            MANAGER.getDriver().navigate().back();
            return null;
        });
    }

    public static void forward() {
        runStep("web.forward", () -> {
            MANAGER.getDriver().navigate().forward();
            return null;
        });
    }

    public static void refresh() {
        runStep("web.refresh", () -> {
            MANAGER.getDriver().navigate().refresh();
            return null;
        });
    }

    public static void switchToWindowIndex(int index) {
        runStep("web.switchToWindowIndex", () -> {
            List<String> handles = List.copyOf(MANAGER.getDriver().getWindowHandles());
            if (index < 0 || index >= handles.size()) {
                throw new IndexOutOfBoundsException("Window index " + index + " out of range");
            }
            MANAGER.getDriver().switchTo().window(handles.get(index));
            return null;
        });
    }

    public static void switchToWindowTitle(String title) {
        runStep("web.switchToWindowTitle", () -> {
            WebDriver driver = MANAGER.getDriver();
            String current = driver.getWindowHandle();
            Set<String> handles = driver.getWindowHandles();
            for (String handle : handles) {
                driver.switchTo().window(handle);
                if (driver.getTitle().contains(title)) {
                    return null;
                }
            }
            driver.switchTo().window(current);
            throw new RuntimeException("No window with title \"" + title + "\" found");
        });
    }

    public static void switchToWindowUrl(String url) {
        runStep("web.switchToWindowUrl", () -> {
            WebDriver driver = MANAGER.getDriver();
            String current = driver.getWindowHandle();
            Set<String> handles = driver.getWindowHandles();
            for (String handle : handles) {
                driver.switchTo().window(handle);
                if (driver.getCurrentUrl().contains(url)) {
                    return null;
                }
            }
            driver.switchTo().window(current);
            throw new RuntimeException("No window with URL \"" + url + "\" found");
        });
    }

    // ==================== Element interaction ====================

    public static void doubleClick(TestObject object) {
        doubleClick(object, FailureHandling.STOP_ON_FAILURE);
    }

    public static void doubleClick(TestObject object, FailureHandling handling) {
        runStep("web.doubleClick", () -> {
            WebElement element = findElement(object);
            new Actions(MANAGER.getDriver()).doubleClick(element).perform();
            return null;
        }, handling);
    }

    public static void rightClick(TestObject object) {
        rightClick(object, FailureHandling.STOP_ON_FAILURE);
    }

    public static void rightClick(TestObject object, FailureHandling handling) {
        runStep("web.rightClick", () -> {
            WebElement element = findElement(object);
            new Actions(MANAGER.getDriver()).contextClick(element).perform();
            return null;
        }, handling);
    }

    public static void sendKeys(TestObject object, String text) {
        sendKeys(object, text, FailureHandling.STOP_ON_FAILURE);
    }

    public static void sendKeys(TestObject object, String text, FailureHandling handling) {
        runStep("web.sendKeys", () -> {
            WebElement element = findElement(object);
            element.sendKeys(text);
            return null;
        }, handling);
    }

    public static void clearText(TestObject object) {
        clearText(object, FailureHandling.STOP_ON_FAILURE);
    }

    public static void clearText(TestObject object, FailureHandling handling) {
        runStep("web.clearText", () -> {
            WebElement element = findElement(object);
            element.clear();
            return null;
        }, handling);
    }

    public static void selectOptionByValue(TestObject object, String value, boolean isRegex) {
        selectOptionByValue(object, value, isRegex, FailureHandling.STOP_ON_FAILURE);
    }

    public static void selectOptionByValue(TestObject object, String value, boolean isRegex, FailureHandling handling) {
        runStep("web.selectOptionByValue", () -> {
            WebElement element = findElement(object);
            Select select = new Select(element);
            if (isRegex) {
                List<WebElement> options = select.getOptions();
                for (WebElement option : options) {
                    if (option.getAttribute("value").matches(value)) {
                        select.selectByValue(option.getAttribute("value"));
                        return null;
                    }
                }
                throw new RuntimeException("No option value matches regex: " + value);
            }
            select.selectByValue(value);
            return null;
        }, handling);
    }

    public static void selectOptionByLabel(TestObject object, String label, boolean isRegex) {
        selectOptionByLabel(object, label, isRegex, FailureHandling.STOP_ON_FAILURE);
    }

    public static void selectOptionByLabel(TestObject object, String label, boolean isRegex, FailureHandling handling) {
        runStep("web.selectOptionByLabel", () -> {
            WebElement element = findElement(object);
            Select select = new Select(element);
            if (isRegex) {
                List<WebElement> options = select.getOptions();
                for (WebElement option : options) {
                    if (option.getText().matches(label)) {
                        select.selectByVisibleText(option.getText());
                        return null;
                    }
                }
                throw new RuntimeException("No option label matches regex: " + label);
            }
            select.selectByVisibleText(label);
            return null;
        }, handling);
    }

    public static void selectOptionByIndex(TestObject object, int index) {
        selectOptionByIndex(object, index, FailureHandling.STOP_ON_FAILURE);
    }

    public static void selectOptionByIndex(TestObject object, int index, FailureHandling handling) {
        runStep("web.selectOptionByIndex", () -> {
            WebElement element = findElement(object);
            new Select(element).selectByIndex(index);
            return null;
        }, handling);
    }

    public static void check(TestObject object) {
        check(object, FailureHandling.STOP_ON_FAILURE);
    }

    public static void check(TestObject object, FailureHandling handling) {
        runStep("web.check", () -> {
            WebElement element = findElement(object);
            if (!element.isSelected()) {
                element.click();
            }
            return null;
        }, handling);
    }

    public static void uncheck(TestObject object) {
        uncheck(object, FailureHandling.STOP_ON_FAILURE);
    }

    public static void uncheck(TestObject object, FailureHandling handling) {
        runStep("web.uncheck", () -> {
            WebElement element = findElement(object);
            if (element.isSelected()) {
                element.click();
            }
            return null;
        }, handling);
    }

    public static void uploadFile(TestObject object, String filePath) {
        uploadFile(object, filePath, FailureHandling.STOP_ON_FAILURE);
    }

    public static void uploadFile(TestObject object, String filePath, FailureHandling handling) {
        runStep("web.uploadFile", () -> {
            WebElement element = findElement(object);
            element.sendKeys(filePath);
            return null;
        }, handling);
    }

    // ==================== Wait ====================

    public static boolean waitForElementClickable(TestObject object, int timeoutSeconds) {
        return waitForElementClickable(object, timeoutSeconds, FailureHandling.STOP_ON_FAILURE);
    }

    public static boolean waitForElementClickable(TestObject object, int timeoutSeconds, FailureHandling handling) {
        return runStep("web.waitForElementClickable", () -> {
            WebDriverWait wait = new WebDriverWait(MANAGER.getDriver(), Duration.ofSeconds(timeoutSeconds));
            wait.until(ExpectedConditions.elementToBeClickable(resolveFirst(object)));
            return true;
        }, handling);
    }

    public static boolean waitForElementNotPresent(TestObject object, int timeoutSeconds) {
        return waitForElementNotPresent(object, timeoutSeconds, FailureHandling.STOP_ON_FAILURE);
    }

    public static boolean waitForElementNotPresent(TestObject object, int timeoutSeconds, FailureHandling handling) {
        return runStep("web.waitForElementNotPresent", () -> {
            WebDriverWait wait = new WebDriverWait(MANAGER.getDriver(), Duration.ofSeconds(timeoutSeconds));
            return wait.until(ExpectedConditions.invisibilityOfElementLocated(resolveFirst(object)));
        }, handling);
    }

    public static boolean waitForElementNotVisible(TestObject object, int timeoutSeconds) {
        return waitForElementNotVisible(object, timeoutSeconds, FailureHandling.STOP_ON_FAILURE);
    }

    public static boolean waitForElementNotVisible(TestObject object, int timeoutSeconds, FailureHandling handling) {
        return runStep("web.waitForElementNotVisible", () -> {
            WebDriverWait wait = new WebDriverWait(MANAGER.getDriver(), Duration.ofSeconds(timeoutSeconds));
            return wait.until(ExpectedConditions.invisibilityOfElementLocated(resolveFirst(object)));
        }, handling);
    }

    private static WebElement findElement(TestObject object) {
        List<By> locators = resolveAll(object);
        for (By by : locators) {
            List<WebElement> elements = MANAGER.getDriver().findElements(by);
            if (!elements.isEmpty()) {
                return elements.get(0);
            }
        }
        throw new RuntimeException("Element not found: " + object.getName());
    }

    private static List<By> resolveAll(TestObject object) {
        return com.automationstudio.groovy.keywords.LocatorResolver.resolveAll(object);
    }

    private static By resolveFirst(TestObject object) {
        List<By> locators = resolveAll(object);
        if (locators.isEmpty()) {
            throw new RuntimeException("No locators for object: " + object.getName());
        }
        return locators.get(0);
    }

    private static void runStep(String keywordId, StepAction action) {
        runStep(keywordId, action, FailureHandling.STOP_ON_FAILURE);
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
