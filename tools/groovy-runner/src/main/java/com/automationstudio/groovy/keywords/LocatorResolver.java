package com.automationstudio.groovy.keywords;

import com.automationstudio.groovy.LocatorEntry;
import com.automationstudio.groovy.ObjectRepository;
import com.automationstudio.groovy.TestObject;
import org.openqa.selenium.By;

import java.util.ArrayList;
import java.util.List;
import java.util.Map;

/**
 * Resolves Selenium {@link By} locators from keyword parameters.
 */
public final class LocatorResolver {

    private LocatorResolver() {
    }

    public static List<By> resolveAll(Map<String, Object> params, ObjectRepository objects) {
        List<By> result = new ArrayList<>();

        String objectId = stringParam(params, "object");
        if (objectId != null) {
            TestObject object = objects.get(objectId);
            if (object != null && object.getLocators() != null) {
                object.getLocators().stream()
                        .sorted((a, b) -> Integer.compare(b.getPriority(), a.getPriority()))
                        .map(LocatorResolver::toBy)
                        .forEach(result::add);
            }
        }

        String locator = stringParam(params, "locator");
        if (locator != null) {
            String strategy = stringParam(params, "strategy");
            result.add(toBy(locator, strategy));
        }

        if (result.isEmpty()) {
            throw new IllegalArgumentException("No locator provided. Supply 'object' or 'locator'.");
        }

        return result;
    }

    public static By resolve(Map<String, Object> params, ObjectRepository objects) {
        return resolveAll(params, objects).get(0);
    }

    public static List<By> resolveAll(TestObject object) {
        List<By> result = new ArrayList<>();
        if (object != null && object.getLocators() != null) {
            object.getLocators().stream()
                    .sorted((a, b) -> Integer.compare(b.getPriority(), a.getPriority()))
                    .map(LocatorResolver::toBy)
                    .forEach(result::add);
        }
        if (result.isEmpty()) {
            throw new IllegalArgumentException("No locators for object: " + object.getName());
        }
        return result;
    }

    private static By toBy(LocatorEntry entry) {
        return toBy(entry.getValue(), entry.getStrategy());
    }

    private static By toBy(String value, String strategy) {
        if (strategy == null) {
            strategy = "cssSelector";
        }
        return switch (strategy.toLowerCase()) {
            case "xpath" -> By.xpath(value);
            case "id" -> By.id(value);
            case "name" -> By.name(value);
            case "classname", "class" -> By.className(value);
            case "tagname", "tag" -> By.tagName(value);
            case "linktext" -> By.linkText(value);
            case "partiallinktext" -> By.partialLinkText(value);
            case "cssselector", "css" -> By.cssSelector(value);
            case "attribute" -> By.cssSelector(normalizeAttributeSelector(value));
            default -> throw new IllegalArgumentException("Unknown locator strategy: " + strategy);
        };
    }

    private static String normalizeAttributeSelector(String value) {
        String trimmed = value.trim();
        if (trimmed.startsWith("[") && trimmed.endsWith("]")) {
            return trimmed;
        }
        return "[" + trimmed + "]";
    }

    static String stringParam(Map<String, Object> params, String key) {
        Object value = params.get(key);
        if (value == null) {
            return null;
        }
        return value.toString();
    }
}
