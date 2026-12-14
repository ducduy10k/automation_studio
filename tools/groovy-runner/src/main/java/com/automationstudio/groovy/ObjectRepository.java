package com.automationstudio.groovy;

import java.util.Map;

/**
 * Provides Groovy scripts with access to the object repository.
 */
public class ObjectRepository {
    private static ObjectRepository current;

    private final Map<String, TestObject> objects;

    public ObjectRepository(Map<String, TestObject> objects) {
        this.objects = objects;
    }

    public static void setCurrent(ObjectRepository repository) {
        current = repository;
    }

    /**
     * Finds a test object by path or id.
     *
     * <p>Supported formats:
     * <ul>
     *   <li>{@code folder/id}</li>
     *   <li>{@code folder/name}</li>
     *   <li>{@code id}</li>
     *   <li>{@code name}</li>
     * </ul>
     */
    public static TestObject findTestObject(String path) {
        if (current == null) {
            throw new IllegalStateException("ObjectRepository not initialized");
        }
        return current.resolve(path);
    }

    public TestObject get(String id) {
        return objects.get(id);
    }

    public TestObject findByName(String name) {
        return objects.values().stream()
                .filter(o -> o.getName().equals(name))
                .findFirst()
                .orElse(null);
    }

    private TestObject resolve(String path) {
        if (path == null || path.isBlank()) {
            throw new IllegalArgumentException("Object path is required");
        }

        String normalized = path.replace('\\', '/');
        String lastSegment = normalized.contains("/")
                ? normalized.substring(normalized.lastIndexOf('/') + 1)
                : normalized;

        // Try exact id match first.
        TestObject object = objects.get(lastSegment);
        if (object != null) {
            return object;
        }

        // Try folderPath/id match.
        for (TestObject candidate : objects.values()) {
            String folder = candidate.getFolderPath() == null ? "" : candidate.getFolderPath().replace('\\', '/');
            String candidatePath = folder.isEmpty() ? candidate.getId() : folder + "/" + candidate.getId();
            if (candidatePath.equals(normalized)) {
                return candidate;
            }
        }

        // Try name match.
        object = findByName(lastSegment);
        if (object != null) {
            return object;
        }

        throw new IllegalArgumentException("Object not found: " + path);
    }
}
