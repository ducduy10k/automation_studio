# Plugin SDK

Automation Studio supports loading external plugins from a `Plugins/` folder.
This lets end-users drop in pre-built libraries after the app is built.

## Supported plugin types

| Type | File | How it runs |
|------|------|-------------|
| `java` | `.jar` | Spawned in a local JVM; communicates via JSON-RPC over stdin/stdout |
| `native` | `.so` / `.dll` / `.dylib` | Loaded through Dart FFI |
| `dart` | `.dart` | Reserved for future Dart-in-isolate plugins |

## Plugin folder layout

Each plugin must be a folder containing at least a `plugin.json` manifest.

```
Plugins/
  my-java-plugin/
    plugin.json
    my-java-plugin.jar
  my-native-plugin/
    plugin.json
    libmyplugin.so
```

The IDE scans two locations:

1. Global: `<Documents>/AutomationStudio/Plugins/`
2. Project-specific: `<ProjectPath>/Plugins/`

Project plugins take precedence when IDs conflict.

## Manifest (`plugin.json`)

```json
{
  "id": "com.example.myplugin",
  "name": "My Java Plugin",
  "version": "1.0.0",
  "type": "java",
  "description": "Sample plugin written in Java",
  "author": "Example Author",
  "entryPoint": "my-java-plugin.jar",
  "mainClass": "com.example.myplugin.Main",
  "keywords": [
    {
      "id": "MyPlugin.greet",
      "displayName": "Greet",
      "category": "MyPlugin",
      "description": "Returns a greeting message",
      "parameters": [
        {
          "name": "name",
          "type": "string",
          "required": true,
          "description": "Who to greet"
        }
      ],
      "returnType": "string",
      "defaultTimeoutMs": 10000
    }
  ],
  "config": {}
}
```

### Fields

| Field | Required | Description |
|-------|----------|-------------|
| `id` | yes | Unique plugin identifier |
| `name` | yes | Human-readable name |
| `version` | yes | Plugin version |
| `type` | yes | `java`, `native`, or `dart` |
| `entryPoint` | yes* | Path to `.jar`, `.so`/`.dll`/`.dylib`, or `.dart` |
| `mainClass` | for `java` without `Main-Class` manifest | Fully qualified main class |
| `keywords` | no | Keywords contributed by the plugin |

## Java plugin protocol

Java plugins are started with `java -cp <jar> <mainClass>` (or `java -jar <jar>`).
The plugin reads one JSON-RPC request per line from stdin and writes one
JSON-RPC response per line to stdout.

### Request format

```json
{"jsonrpc":"2.0","id":"uuid","method":"greet","params":{"name":"World"}}
```

### Response format

```json
{"jsonrpc":"2.0","id":"uuid","result":{"message":"Hello, World"}}
```

### Error format

```json
{"jsonrpc":"2.0","id":"uuid","error":"Something went wrong"}
```

### Minimal Java example

```java
package com.example.myplugin;

import java.util.Scanner;
import com.google.gson.Gson;
import com.google.gson.JsonObject;

public class Main {
  private static final Gson gson = new Gson();

  public static void main(String[] args) {
    Scanner scanner = new Scanner(System.in);
    while (scanner.hasNextLine()) {
      String line = scanner.nextLine();
      JsonObject request = gson.fromJson(line, JsonObject.class);
      String id = request.get("id").getAsString();
      String method = request.get("method").getAsString();
      JsonObject params = request.getAsJsonObject("params");

      JsonObject result = new JsonObject();
      if ("greet".equals(method)) {
        String name = params.get("name").getAsString();
        result.addProperty("message", "Hello, " + name);
      }

      JsonObject response = new JsonObject();
      response.addProperty("jsonrpc", "2.0");
      response.addProperty("id", id);
      response.add("result", result);
      System.out.println(response);
    }
  }
}
```

Build it with:

```bash
javac -cp gson-2.x.jar com/example/myplugin/Main.java
jar cvfe my-java-plugin.jar com.example.myplugin.Main com/example/myplugin/Main.class
```

Copy the resulting folder to `Plugins/` and load it from the **Plugin Manager**.

## Native plugin contract

Native plugins must expose a C ABI. Dart FFI loads the library from
`entryPoint`. You are responsible for declaring the FFI signatures in your
plugin bridge or custom keyword code.

## Security notes

- Plugins run with the same privileges as the IDE process.
- Java plugins spawn a separate JVM, which isolates crashes but not resource
  access.
- Only load plugins from trusted sources.
