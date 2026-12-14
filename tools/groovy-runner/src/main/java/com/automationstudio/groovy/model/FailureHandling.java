package com.automationstudio.groovy.model;

/**
 * Controls how the runner behaves when a step fails.
 */
public enum FailureHandling {
    STOP_ON_FAILURE,
    CONTINUE_ON_FAILURE,
    OPTIONAL
}
