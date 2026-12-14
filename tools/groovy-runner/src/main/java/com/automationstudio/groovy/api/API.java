package com.automationstudio.groovy.api;

import com.automationstudio.groovy.JsonProtocol;
import com.automationstudio.groovy.model.FailureHandling;
import com.fasterxml.jackson.databind.JsonNode;
import com.fasterxml.jackson.databind.ObjectMapper;

import java.io.IOException;
import java.net.URI;
import java.net.URLEncoder;
import java.net.http.HttpClient;
import java.net.http.HttpRequest;
import java.net.http.HttpResponse;
import java.nio.charset.StandardCharsets;
import java.time.Duration;
import java.util.Base64;
import java.util.Map;

/**
 * Built-in API automation keywords exposed to Groovy scripts.
 */
public final class API {

    private static final ObjectMapper MAPPER = new ObjectMapper();
    private static final HttpClient HTTP_CLIENT = HttpClient.newBuilder()
            .connectTimeout(Duration.ofSeconds(30))
            .build();

    private static final ThreadLocal<Response> LAST_RESPONSE = new ThreadLocal<>();

    private API() {
    }

    public static String sendRequest(String method, String url) {
        return sendRequest(method, url, null, null, null, null, null);
    }

    public static String sendRequest(String method, String url, Map<String, Object> headers) {
        return sendRequest(method, url, headers, null, null, null, null);
    }

    public static String sendRequest(String method, String url, Map<String, Object> headers,
                                     Map<String, Object> queryParams) {
        return sendRequest(method, url, headers, queryParams, null, null, null);
    }

    public static String sendRequest(String method, String url, Map<String, Object> headers,
                                     Map<String, Object> queryParams, String body) {
        return sendRequest(method, url, headers, queryParams, body, null, null);
    }

    public static String sendRequest(String method, String url, Map<String, Object> headers,
                                     Map<String, Object> queryParams, String body, String bodyType) {
        return sendRequest(method, url, headers, queryParams, body, bodyType, null);
    }

    public static String sendRequest(String method, String url, Map<String, Object> headers,
                                     Map<String, Object> queryParams, String body, String bodyType,
                                     String authType) {
        return sendRequest(method, url, headers, queryParams, body, bodyType, authType, null, null, null,
                null, null, true);
    }

    public static String sendRequest(String method, String url, Map<String, Object> headers,
                                     Map<String, Object> queryParams, String body, String bodyType,
                                     String authType, String authToken, String username, String password,
                                     String apiKeyName, String apiKeyValue, Boolean apiKeyInHeader) {
        return runStep("api.sendRequest", () -> {
            String fullUrl = buildUrl(url, queryParams);
            HttpRequest.Builder builder = HttpRequest.newBuilder()
                    .uri(URI.create(fullUrl))
                    .timeout(Duration.ofSeconds(30));

            applyHeaders(builder, headers);
            applyAuth(builder, authType, authToken, username, password, apiKeyName, apiKeyValue,
                    apiKeyInHeader == null || apiKeyInHeader);

            HttpRequest.BodyPublisher bodyPublisher = buildBody(body, bodyType);
            builder.method(method.toUpperCase(), bodyPublisher);

            long start = System.currentTimeMillis();
            HttpResponse<String> response = HTTP_CLIENT.send(builder.build(),
                    HttpResponse.BodyHandlers.ofString(StandardCharsets.UTF_8));
            long duration = System.currentTimeMillis() - start;

            LAST_RESPONSE.set(new Response(response.statusCode(), response.body(), response.headers().map()));
            JsonProtocol.log("info", "API " + method.toUpperCase() + " " + fullUrl + " -> " + response.statusCode() + " in " + duration + "ms");
            return response.body();
        });
    }

    public static boolean verifyStatusCode(int expected) {
        return runStep("api.verifyStatusCode", () -> {
            Response response = requireResponse();
            if (response.statusCode != expected) {
                throw new AssertionError("Expected status code " + expected + " but got " + response.statusCode);
            }
            return true;
        });
    }

    public static boolean verifyResponseContains(String expectedText) {
        return runStep("api.verifyResponseContains", () -> {
            Response response = requireResponse();
            if (response.body == null || !response.body.contains(expectedText)) {
                throw new AssertionError("Response does not contain \"" + expectedText + "\"");
            }
            return true;
        });
    }

    public static boolean verifyJsonPath(String jsonPath, String expectedValue) {
        return runStep("api.verifyJsonPath", () -> {
            Object actual = extractJsonPathInternal(jsonPath);
            String actualString = actual == null ? "" : actual.toString();
            if (!actualString.equals(expectedValue)) {
                throw new AssertionError("JSON path \"" + jsonPath + "\" expected \"" + expectedValue + "\" but got \"" + actualString + "\"");
            }
            return true;
        });
    }

    public static Object setVariableFromResponse(String variableName, String jsonPath) {
        return runStep("api.setVariableFromResponse", () -> extractJsonPathInternal(jsonPath));
    }

    public static Object setVariableFromResponse(String variableName) {
        return runStep("api.setVariableFromResponse", () -> {
            Response response = requireResponse();
            return response.body;
        });
    }

    public static String getLastResponse() {
        Response response = LAST_RESPONSE.get();
        return response == null ? "" : response.body;
    }

    public static String sendSavedRequest(String requestId) {
        return runStep("api.sendSavedRequest", () -> {
            Map<String, Object> requestMap = loadSavedRequest(requestId);
            String method = String.valueOf(requestMap.getOrDefault("method", "GET"));
            String url = String.valueOf(requestMap.getOrDefault("url", ""));
            @SuppressWarnings("unchecked")
            Map<String, Object> headers = (Map<String, Object>) requestMap.get("headers");
            @SuppressWarnings("unchecked")
            Map<String, Object> queryParams = (Map<String, Object>) requestMap.get("queryParams");
            String body = (String) requestMap.get("body");
            String bodyType = (String) requestMap.get("bodyType");
            String authType = null;
            String authToken = null;
            String username = null;
            String password = null;
            String apiKeyName = null;
            String apiKeyValue = null;
            Boolean apiKeyInHeader = true;
            @SuppressWarnings("unchecked")
            Map<String, Object> auth = (Map<String, Object>) requestMap.get("auth");
            if (auth != null) {
                authType = (String) auth.get("type");
                authToken = (String) auth.get("token");
                username = (String) auth.get("username");
                password = (String) auth.get("password");
                apiKeyName = (String) auth.get("apiKeyName");
                apiKeyValue = (String) auth.get("apiKeyValue");
                if (auth.get("apiKeyInHeader") instanceof Boolean) {
                    apiKeyInHeader = (Boolean) auth.get("apiKeyInHeader");
                }
            }
            return sendRequest(method, url, headers, queryParams, body, bodyType, authType,
                    authToken, username, password, apiKeyName, apiKeyValue, apiKeyInHeader);
        });
    }

    @SuppressWarnings("unchecked")
    private static Map<String, Object> loadSavedRequest(String requestId) throws IOException {
        java.io.File file = new java.io.File("api-requests.json");
        if (!file.exists()) {
            throw new IllegalStateException("api-requests.json not found");
        }
        Map<String, Object> root = MAPPER.readValue(file, Map.class);
        Map<String, Object> request = (Map<String, Object>) root.get(requestId);
        if (request == null) {
            throw new IllegalStateException("Saved API request not found: " + requestId);
        }
        return request;
    }

    private static Object extractJsonPathInternal(String jsonPath) throws IOException {
        Response response = requireResponse();
        JsonNode root = MAPPER.readTree(response.body);
        return evaluateJsonPath(root, jsonPath);
    }

    private static Object evaluateJsonPath(JsonNode root, String path) {
        String trimmed = path.trim();
        if ("$".equals(trimmed) || trimmed.isEmpty()) {
            return jsonNodeToValue(root);
        }
        String[] segments = parseJsonPath(trimmed);
        JsonNode current = root;
        for (String segment : segments) {
            if (current == null || current.isMissingNode()) {
                return null;
            }
            if (segment.matches("\\d+")) {
                int index = Integer.parseInt(segment);
                current = current.isArray() && index >= 0 && index < current.size()
                        ? current.get(index)
                        : null;
            } else {
                current = current.isObject() ? current.get(segment) : null;
            }
        }
        return current == null || current.isMissingNode() ? null : jsonNodeToValue(current);
    }

    private static String[] parseJsonPath(String path) {
        String cleaned = path.startsWith("$") ? path.substring(1).trim() : path.trim();
        if (cleaned.isEmpty()) {
            return new String[0];
        }
        java.util.List<String> segments = new java.util.ArrayList<>();
        StringBuilder buffer = new StringBuilder();
        boolean inBracket = false;
        for (int i = 0; i < cleaned.length(); i++) {
            char ch = cleaned.charAt(i);
            if (ch == '[') {
                if (buffer.length() > 0) {
                    segments.add(buffer.toString());
                    buffer.setLength(0);
                }
                inBracket = true;
            } else if (ch == ']') {
                if (buffer.length() > 0) {
                    segments.add(buffer.toString());
                    buffer.setLength(0);
                }
                inBracket = false;
            } else if (ch == '.' && !inBracket) {
                if (buffer.length() > 0) {
                    segments.add(buffer.toString());
                    buffer.setLength(0);
                }
            } else {
                buffer.append(ch);
            }
        }
        if (buffer.length() > 0) {
            segments.add(buffer.toString());
        }
        return segments.toArray(new String[0]);
    }

    private static Object jsonNodeToValue(JsonNode node) {
        if (node.isTextual()) return node.asText();
        if (node.isNumber()) return node.numberValue();
        if (node.isBoolean()) return node.asBoolean();
        if (node.isNull()) return null;
        if (node.isArray() || node.isObject()) {
            try {
                return MAPPER.writeValueAsString(node);
            } catch (Exception e) {
                return node.toString();
            }
        }
        return node.toString();
    }

    private static String buildUrl(String url, Map<String, Object> queryParams) {
        if (queryParams == null || queryParams.isEmpty()) {
            return url;
        }
        StringBuilder sb = new StringBuilder(url);
        sb.append(url.contains("?") ? "&" : "?");
        boolean first = true;
        for (Map.Entry<String, Object> entry : queryParams.entrySet()) {
            if (!first) sb.append("&");
            sb.append(URLEncoder.encode(entry.getKey(), StandardCharsets.UTF_8))
                    .append("=")
                    .append(URLEncoder.encode(String.valueOf(entry.getValue()), StandardCharsets.UTF_8));
            first = false;
        }
        return sb.toString();
    }

    private static void applyHeaders(HttpRequest.Builder builder, Map<String, Object> headers) {
        if (headers == null) return;
        for (Map.Entry<String, Object> entry : headers.entrySet()) {
            builder.header(entry.getKey(), String.valueOf(entry.getValue()));
        }
    }

    private static void applyAuth(HttpRequest.Builder builder, String authType, String authToken,
                                  String username, String password, String apiKeyName, String apiKeyValue,
                                  boolean apiKeyInHeader) {
        if (authType == null || authType.isBlank()) return;
        switch (authType.toLowerCase()) {
            case "bearer":
                if (authToken != null && !authToken.isBlank()) {
                    builder.header("Authorization", "Bearer " + authToken);
                }
                break;
            case "basic":
                String user = username == null ? "" : username;
                String pass = password == null ? "" : password;
                String credentials = Base64.getEncoder().encodeToString((user + ":" + pass).getBytes(StandardCharsets.UTF_8));
                builder.header("Authorization", "Basic " + credentials);
                break;
            case "apikey":
                if (apiKeyName != null && apiKeyValue != null) {
                    if (apiKeyInHeader) {
                        builder.header(apiKeyName, apiKeyValue);
                    }
                }
                break;
        }
    }

    private static HttpRequest.BodyPublisher buildBody(String body, String bodyType) {
        if (body == null || body.isBlank()) {
            return HttpRequest.BodyPublishers.noBody();
        }
        if (bodyType != null) {
            String lower = bodyType.toLowerCase();
            if ("json".equals(lower) || "text".equals(lower) || "xml".equals(lower) || "form".equals(lower)) {
                return HttpRequest.BodyPublishers.ofString(body, StandardCharsets.UTF_8);
            }
        }
        return HttpRequest.BodyPublishers.ofString(body, StandardCharsets.UTF_8);
    }

    private static Response requireResponse() {
        Response response = LAST_RESPONSE.get();
        if (response == null) {
            throw new IllegalStateException("No API response available. Call sendRequest first.");
        }
        return response;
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

    private static class Response {
        final int statusCode;
        final String body;
        final Map<String, java.util.List<String>> headers;

        Response(int statusCode, String body, Map<String, java.util.List<String>> headers) {
            this.statusCode = statusCode;
            this.body = body;
            this.headers = headers;
        }
    }
}
