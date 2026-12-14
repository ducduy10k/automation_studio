package com.automationstudio.groovy;

import com.fasterxml.jackson.annotation.JsonProperty;
import java.util.List;

public class TestObject {
    private String id;
    private String name;
    private String type;
    private String folderPath;
    private List<LocatorEntry> locators;

    public TestObject() {
    }

    public TestObject(
            @JsonProperty("id") String id,
            @JsonProperty("name") String name,
            @JsonProperty("type") String type,
            @JsonProperty("locators") List<LocatorEntry> locators) {
        this.id = id;
        this.name = name;
        this.type = type;
        this.locators = locators;
    }

    public String getId() {
        return id;
    }

    public void setId(String id) {
        this.id = id;
    }

    public String getName() {
        return name;
    }

    public void setName(String name) {
        this.name = name;
    }

    public String getType() {
        return type;
    }

    public void setType(String type) {
        this.type = type;
    }

    public String getFolderPath() {
        return folderPath;
    }

    public void setFolderPath(String folderPath) {
        this.folderPath = folderPath;
    }

    public List<LocatorEntry> getLocators() {
        return locators;
    }

    public void setLocators(List<LocatorEntry> locators) {
        this.locators = locators;
    }
}
