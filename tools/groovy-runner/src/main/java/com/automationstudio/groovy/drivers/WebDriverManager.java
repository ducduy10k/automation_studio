package com.automationstudio.groovy.drivers;

import org.openqa.selenium.WebDriver;
import org.openqa.selenium.chrome.ChromeDriver;
import org.openqa.selenium.chrome.ChromeOptions;
import org.openqa.selenium.edge.EdgeDriver;
import org.openqa.selenium.edge.EdgeOptions;
import org.openqa.selenium.firefox.FirefoxDriver;
import org.openqa.selenium.firefox.FirefoxOptions;

/**
 * Manages a single Selenium WebDriver instance for the lifetime of a Groovy script.
 */
public class WebDriverManager {

    private WebDriver driver;

    public WebDriver getDriver() {
        if (driver == null) {
            throw new IllegalStateException("Browser is not open. Call web.openBrowser first.");
        }
        return driver;
    }

    public boolean isOpen() {
        try {
            return driver != null && !driver.toString().contains("null");
        } catch (Exception e) {
            return false;
        }
    }

    public void openBrowser(String browserName, Boolean headless) {
        String name = browserName == null ? "chrome" : browserName.toLowerCase();
        boolean headlessMode = headless != null && headless;

        switch (name) {
            case "chrome":
            case "chromium":
            case "googlechrome":
                ChromeOptions chromeOptions = new ChromeOptions();
                if (headlessMode) {
                    chromeOptions.addArguments("--headless=new");
                }
                chromeOptions.addArguments("--no-sandbox", "--disable-dev-shm-usage");
                driver = new ChromeDriver(chromeOptions);
                break;
            case "firefox":
            case "gecko":
                FirefoxOptions firefoxOptions = new FirefoxOptions();
                if (headlessMode) {
                    firefoxOptions.addArguments("--headless");
                }
                driver = new FirefoxDriver(firefoxOptions);
                break;
            case "edge":
                EdgeOptions edgeOptions = new EdgeOptions();
                if (headlessMode) {
                    edgeOptions.addArguments("--headless=new");
                }
                driver = new EdgeDriver(edgeOptions);
                break;
            default:
                throw new IllegalArgumentException("Unsupported browser: " + browserName);
        }
    }

    public void openBrowserWithBinary(String executablePath, Boolean headless) {
        ChromeOptions options = new ChromeOptions();
        if (executablePath != null && !executablePath.isBlank()) {
            options.setBinary(executablePath);
        }
        if (headless != null && headless) {
            options.addArguments("--headless=new");
        }
        options.addArguments("--no-sandbox", "--disable-dev-shm-usage");
        driver = new ChromeDriver(options);
    }

    public void closeBrowser() {
        if (driver != null) {
            try {
                driver.quit();
            } catch (Exception ignored) {
            } finally {
                driver = null;
            }
        }
    }
}
