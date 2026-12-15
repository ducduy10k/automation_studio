package com.automationstudio.groovy;

import com.automationstudio.groovy.mobile.Mobile;
import com.automationstudio.groovy.webui.WebUI;
import com.fasterxml.jackson.core.type.TypeReference;
import com.fasterxml.jackson.databind.DeserializationFeature;
import com.fasterxml.jackson.databind.JsonNode;
import com.fasterxml.jackson.databind.ObjectMapper;
import groovy.lang.Binding;
import groovy.lang.GroovyShell;

import java.io.File;
import java.io.IOException;
import java.util.HashMap;
import java.util.Map;

/**
 * Executes a Groovy test script with access to the Automation Studio runtime.
 *
 * <p>Usage:
 * <pre>
 *   java -jar groovy-runner.jar \
 *       --script test.groovy \
 *       --objects objects.json \
 *       --variables variables.json
 * </pre>
 * </p>
 */
public class GroovyRunner {

    private static final ObjectMapper MAPPER = new ObjectMapper()
            .configure(DeserializationFeature.FAIL_ON_UNKNOWN_PROPERTIES, false);

    public static void main(String[] args) throws Exception {
        String scriptPath = null;
        String objectsPath = null;
        String variablesPath = null;
        String apiRequestsPath = null;
        String devicePath = null;

        for (int i = 0; i < args.length; i++) {
            switch (args[i]) {
                case "--script":
                    scriptPath = args[++i];
                    break;
                case "--objects":
                    objectsPath = args[++i];
                    break;
                case "--variables":
                    variablesPath = args[++i];
                    break;
                case "--device":
                    devicePath = args[++i];
                    break;
                case "--api-requests":
                    apiRequestsPath = args[++i];
                    break;
                default:
                    throw new IllegalArgumentException("Unknown argument: " + args[i]);
            }
        }

        if (scriptPath == null) {
            System.err.println("Missing required argument: --script");
            System.exit(2);
        }

        long start = System.currentTimeMillis();
        try {
            Map<String, TestObject> objects = loadObjects(objectsPath);
            Map<String, Object> variables = loadVariables(variablesPath);
            Mobile.setVariables(variables);
            Mobile.setSelectedDevice(loadVariables(devicePath));

            ObjectRepository objectRepository = new ObjectRepository(objects);
            ObjectRepository.setCurrent(objectRepository);

            Binding binding = new Binding();
            binding.setVariable("WebUI", WebUI.class);
            binding.setVariable("Mobile", Mobile.class);
            binding.setVariable("objects", objectRepository);
            binding.setVariable("vars", variables);
            binding.setVariable("GlobalVariable", variables);
            binding.setVariable("log", new GroovyLogger());

            GroovyShell shell = new GroovyShell(binding);
            shell.evaluate(new File(scriptPath));

            long duration = System.currentTimeMillis() - start;
            JsonProtocol.result(true, duration, null);
            System.exit(0);
        } catch (Exception e) {
            long duration = System.currentTimeMillis() - start;
            JsonProtocol.log("error", e.getMessage());
            JsonProtocol.result(false, duration, e.getMessage());
            System.exit(1);
        }
    }

    private static Map<String, TestObject> loadObjects(String path) throws IOException {
        if (path == null) {
            return new HashMap<>();
        }
        File file = new File(path);
        if (file.isDirectory()) {
            Map<String, TestObject> result = new HashMap<>();
            collectObjects(file, result);
            return result;
        }
        return MAPPER.readValue(file, new TypeReference<Map<String, TestObject>>() {});
    }

    private static void collectObjects(File dir, Map<String, TestObject> result) throws IOException {
        File[] children = dir.listFiles();
        if (children == null) {
            return;
        }
        for (File child : children) {
            if (child.isDirectory()) {
                collectObjects(child, result);
            } else if (child.getName().endsWith(".json")) {
                JsonNode node = MAPPER.readTree(child);
                if (node.isObject() && node.has("id")) {
                    TestObject object = MAPPER.treeToValue(node, TestObject.class);
                    result.put(object.getId(), object);
                } else {
                    Map<String, TestObject> partial = MAPPER.convertValue(node, new TypeReference<Map<String, TestObject>>() {});
                    result.putAll(partial);
                }
            }
        }
    }

    private static Map<String, Object> loadVariables(String path) throws IOException {
        if (path == null) {
            return new HashMap<>();
        }
        JsonNode node = MAPPER.readTree(new File(path));
        if (node.isObject() && node.has("variables")) {
            return MAPPER.convertValue(node.get("variables"), new TypeReference<Map<String, Object>>() {});
        }
        return MAPPER.convertValue(node, new TypeReference<Map<String, Object>>() {});
    }
}
