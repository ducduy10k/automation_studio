package com.automationstudio.groovy.drivers;

import java.util.ArrayList;
import java.util.HashMap;
import java.util.HashSet;
import java.util.List;
import java.util.Map;
import java.util.Set;
import java.util.regex.Matcher;
import java.util.regex.Pattern;

/** Resolves profile values and prepares W3C mobile capabilities before connecting. */
public final class MobileSessionConfig {
    private static final Pattern VARIABLE = Pattern.compile("\\$\\{([^{}]+)}");
    private static final Set<String> STANDARD = Set.of(
            "browserName", "browserVersion", "platformName", "acceptInsecureCerts",
            "pageLoadStrategy", "proxy", "setWindowRect", "timeouts",
            "unhandledPromptBehavior", "strictFileInteractability", "webSocketUrl");
    private final Map<String, Object> variables;

    public MobileSessionConfig(Map<String, Object> variables) {
        this.variables = variables == null ? Map.of() : new HashMap<>(variables);
    }

    public String resolvePlatform(String platform) {
        String resolved = String.valueOf(resolve(platform, new HashSet<>()));
        if (!resolved.equalsIgnoreCase("android") && !resolved.equalsIgnoreCase("ios")) {
            throw new IllegalArgumentException("Unsupported mobile platform: " + resolved);
        }
        return resolved.toLowerCase(java.util.Locale.ROOT);
    }

    public Map<String, Object> capabilities(String platform, Map<String, Object> input) {
        boolean android = resolvePlatform(platform).equals("android");
        Map<String, Object> result = new HashMap<>();
        if (input != null) {
            input.forEach((key, value) -> {
                String name = key.contains(":") || STANDARD.contains(key) ? key : "appium:" + key;
                // Explicitly namespaced values take precedence over legacy aliases.
                if (name.equals(key) || !input.containsKey(name)) {
                    result.put(name, resolve(value, new HashSet<>()));
                }
            });
        }
        result.put("platformName", android ? "Android" : "iOS");
        Object automation = result.get("appium:automationName");
        Object options = result.get("appium:options");
        Object nestedAutomation = options instanceof Map ? ((Map<?, ?>) options).get("automationName") : null;
        if ((automation == null || automation.toString().isBlank()) && nestedAutomation == null) {
            result.put("appium:automationName", android ? "UiAutomator2" : "XCUITest");
        }
        Object app = result.get("appium:app");
        if (app instanceof String && isApplicationId((String) app)) {
            result.remove("appium:app");
            result.putIfAbsent(android ? "appium:appPackage" : "appium:bundleId", app);
        }
        return result;
    }

    private static boolean isApplicationId(String value) {
        return value.matches("[A-Za-z_][A-Za-z0-9_-]*(\\.[A-Za-z_][A-Za-z0-9_-]*)+")
                && !value.toLowerCase(java.util.Locale.ROOT).matches(".*\\.(apk|aab|ipa|zip)$");
    }

    private Object resolve(Object value, Set<String> resolving) {
        if (value instanceof Map) {
            Map<String, Object> result = new HashMap<>();
            ((Map<?, ?>) value).forEach((key, item) -> result.put(key.toString(), resolve(item, resolving)));
            return result;
        }
        if (value instanceof List) {
            List<Object> result = new ArrayList<>();
            for (Object item : (List<?>) value) result.add(resolve(item, resolving));
            return result;
        }
        if (!(value instanceof CharSequence)) return value;
        String raw = value.toString();
        Matcher matcher = VARIABLE.matcher(raw);
        StringBuffer result = new StringBuffer();
        while (matcher.find()) {
            String name = matcher.group(1).trim();
            if (!variables.containsKey(name) || variables.get(name) == null) {
                throw new IllegalArgumentException("Missing mobile profile variable: " + name
                        + ". Set it in the execution profile before running the test.");
            }
            if (!resolving.add(name)) throw new IllegalArgumentException("Circular mobile profile variable: " + name);
            Object replacement = resolve(variables.get(name), resolving);
            resolving.remove(name);
            if (matcher.start() == 0 && matcher.end() == raw.length()) return replacement;
            matcher.appendReplacement(result, Matcher.quoteReplacement(String.valueOf(replacement)));
        }
        matcher.appendTail(result);
        return result.toString();
    }
}
