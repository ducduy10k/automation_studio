package com.automationstudio.groovy;

import com.fasterxml.jackson.annotation.JsonProperty;

public class LocatorEntry {
    private String strategy;
    private String value;
    private int priority;

    public LocatorEntry() {
    }

    public LocatorEntry(
            @JsonProperty("strategy") String strategy,
            @JsonProperty("value") String value,
            @JsonProperty("priority") int priority) {
        this.strategy = strategy;
        this.value = value;
        this.priority = priority;
    }

    public String getStrategy() {
        return strategy;
    }

    public void setStrategy(String strategy) {
        this.strategy = strategy;
    }

    public String getValue() {
        return value;
    }

    public void setValue(String value) {
        this.value = value;
    }

    public int getPriority() {
        return priority;
    }

    public void setPriority(int priority) {
        this.priority = priority;
    }
}
