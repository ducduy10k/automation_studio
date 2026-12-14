package com.automationstudio.groovy;

import com.fasterxml.jackson.core.JsonProcessingException;
import com.fasterxml.jackson.databind.ObjectMapper;
import com.fasterxml.jackson.databind.node.ObjectNode;

/**
 * Prints structured JSON messages to stdout for the Flutter side to consume.
 */
public final class JsonProtocol {

    private static final ObjectMapper MAPPER = new ObjectMapper();

    private JsonProtocol() {
    }

    public static void log(String level, String message) {
        emit("log", newNode()
                .put("level", level)
                .put("message", message));
    }

    public static void stepStarted(String keywordId) {
        emit("stepStarted", newNode().put("keywordId", keywordId));
    }

    public static void stepFinished(String keywordId, boolean success, long durationMs, String output, String error) {
        ObjectNode node = newNode()
                .put("keywordId", keywordId)
                .put("success", success)
                .put("durationMs", durationMs);
        if (output != null) {
            node.put("output", output);
        }
        if (error != null) {
            node.put("error", error);
        }
        emit("stepFinished", node);
    }

    public static void result(boolean success, long durationMs, String error) {
        ObjectNode node = newNode()
                .put("success", success)
                .put("durationMs", durationMs);
        if (error != null) {
            node.put("error", error);
        }
        emit("result", node);
    }

    private static ObjectNode newNode() {
        return MAPPER.createObjectNode();
    }

    private static void emit(String type, ObjectNode payload) {
        ObjectNode root = newNode().put("type", type);
        root.setAll(payload);
        try {
            System.out.println(MAPPER.writeValueAsString(root));
            System.out.flush();
        } catch (JsonProcessingException e) {
            throw new RuntimeException("Failed to serialize protocol message", e);
        }
    }
}
