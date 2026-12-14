package com.automationstudio.groovy;

/**
 * Simple logger exposed to Groovy scripts.
 */
public class GroovyLogger {

    public void info(String message) {
        JsonProtocol.log("info", message);
    }

    public void warn(String message) {
        JsonProtocol.log("warning", message);
    }

    public void error(String message) {
        JsonProtocol.log("error", message);
    }

    public void success(String message) {
        JsonProtocol.log("success", message);
    }
}
