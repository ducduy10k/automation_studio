# Hướng dẫn tạo và cài đặt Plugin

Automation Studio hỗ trợ mở rộng khả năng thông qua **Plugin SDK**. Bạn có thể tự viết plugin để thêm keyword, xử lý dữ liệu hoặc tích hợp công cụ bên thứ ba.

> **Lưu ý:** Hiện tại runtime chỉ hoạt động đầy đủ cho **Dart plugin**. Java plugin và Native plugin vẫn còn ở dạng stub.

---

## 1. Kiến trúc Plugin

Một plugin là một **thư mục** chứa file manifest `plugin.json`. IDE sẽ quét các thư mục plugin ở hai cấp độ:

| Cấp độ | Đường dẫn |
|--------|-----------|
| **Global** (dùng cho mọi project) | `~/Documents/AutomationStudio/Plugins/<plugin_id>/` |
| **Project-specific** (chỉ project hiện tại) | `<project_path>/Plugins/<plugin_id>/` |

Khi plugin được load, các keyword khai báo trong `plugin.json` sẽ được đăng ký vào `KeywordRegistry` và xuất hiện trong Keyword Palette / Script Mode.

---

## 2. Cấu trúc file `plugin.json`

```json
{
  "id": "example.jwt",
  "name": "JWT Plugin",
  "version": "1.0.0",
  "type": "dart",
  "description": "Decode and inspect JWT tokens",
  "author": "Your Name",
  "entryPoint": "bin/main.dart",
  "keywords": [
    {
      "id": "Jwt.decode",
      "displayName": "Decode JWT",
      "category": "Jwt",
      "description": "Decode a JWT token and return payload.",
      "parameters": [
        {
          "name": "token",
          "type": "string",
          "required": true,
          "description": "The JWT token string"
        }
      ],
      "returnType": "map",
      "defaultTimeoutMs": 10000
    }
  ]
}
```

### Giải thích các trường

| Trường | Bắt buộc | Mô tả |
|--------|----------|-------|
| `id` | ✅ | ID duy nhất của plugin, nên dùng reverse-domain. |
| `name` | ✅ | Tên hiển thị. |
| `version` | ✅ | Phiên bản, ví dụ `1.0.0`. |
| `type` | ✅ | Loại plugin: `dart`, `java`, `native`. |
| `entryPoint` | ✅ (trừ một số trường hợp) | File khởi chạy. Với Dart là file `.dart`, Java là file `.jar`, Native là thư viện `.so/.dll/.dylib`. |
| `mainClass` | ✅ với Java | Tên class đầy đủ của Java main class. |
| `keywords` | ❌ | Danh sách keyword do plugin cung cấp. |

### Kiểu dữ liệu tham số / return

Các giá trị hợp lệ cho `type` và `returnType` của keyword:

| Giá trị | Ý nghĩa |
|---------|---------|
| `string` | Chuỗi |
| `integer` | Số nguyên |
| `number` | Số thực |
| `boolean` | Boolean |
| `object` | Object |
| `list` | Danh sách |
| `map` | Map |
| `any` | Bất kỳ kiểu nào |

---

## 3. Tạo Dart Plugin

Đây là cách đơn giản và khuyến nghị nhất. Plugin Dart chạy như một **process riêng** với IDE thông qua giao thức JSON trên `stdin/stdout`.

### 3.1. Cấu trúc thư mục

```text
my_plugin/
├── plugin.json
├── pubspec.yaml
└── bin/
    └── main.dart
```

### 3.2. `pubspec.yaml`

```yaml
name: my_plugin
description: My Automation Studio plugin
publish_to: 'none'
version: 1.0.0

environment:
  sdk: '>=3.5.0 <4.0.0'

dependencies:
  # Thêm package bạn cần, ví dụ:
  # crypto: ^3.0.6
```

> **Lưu ý:** Plugin Dart có thể có dependency riêng, không ảnh hưởng đến dependency của IDE.

### 3.3. `bin/main.dart`

Plugin phải đọc từng dòng JSON từ `stdin`, xử lý keyword và ghi kết quả JSON ra `stdout`.

```dart
import 'dart:convert';
import 'dart:io';

void main() {
  stdin
      .transform(utf8.decoder)
      .transform(const LineSplitter())
      .listen(_handleLine, onDone: () => exit(0));
}

void _handleLine(String line) {
  try {
    final request = jsonDecode(line) as Map<String, dynamic>;
    final id = request['id']?.toString() ?? '';
    final keyword = request['keyword']?.toString() ?? '';
    final arguments = (request['arguments'] as Map<String, dynamic>?) ?? {};

    final result = _executeKeyword(keyword, arguments);
    _sendResponse({'id': id, 'result': result});
  } on Exception catch (e) {
    _sendResponse({'id': '', 'error': e.toString()});
  }
}

void _sendResponse(Map<String, dynamic> response) {
  stdout.writeln(jsonEncode(response));
}

Object? _executeKeyword(String keyword, Map<String, dynamic> arguments) {
  switch (keyword) {
    case 'MyPlugin.sayHello':
      final name = arguments['name']?.toString() ?? 'World';
      return 'Hello, $name!';
    default:
      throw Exception('Unknown keyword: $keyword');
  }
}
```

### 3.4. Định dạng request / response

**Request từ IDE:**

```json
{
  "id": "1",
  "keyword": "MyPlugin.sayHello",
  "arguments": {
    "name": "Automation Studio"
  }
}
```

**Response thành công:**

```json
{
  "id": "1",
  "result": "Hello, Automation Studio!"
}
```

**Response lỗi:**

```json
{
  "id": "1",
  "error": "name is required"
}
```

---

## 4. Cài đặt Plugin

### 4.1. Cài qua UI

1. Mở Automation Studio.
2. Chọn **Extensions** ở Activity Bar bên trái (icon mảnh ghép).
3. Bấm **Install Plugin Folder**.
4. Chọn thư mục plugin chứa `plugin.json`.
5. Bấm **Refresh**, sau đó bấm **Load** để kích hoạt.

### 4.2. Cài thủ công

Copy toàn bộ thư mục plugin vào một trong hai đường dẫn:

```bash
# Global
mkdir -p ~/Documents/AutomationStudio/Plugins
cp -R /path/to/my_plugin ~/Documents/AutomationStudio/Plugins/

# Hoặc project-specific
cp -R /path/to/my_plugin <project_path>/Plugins/
```

Sau đó vào **Extensions** → **Refresh** → **Load**.

### 4.3. Chuẩn bị plugin Dart trước khi chạy

Nếu plugin có `pubspec.yaml` với dependency, hãy chạy:

```bash
cd /path/to/my_plugin
dart pub get
```

> Trong nhiều trường hợp `dart run` sẽ tự động chạy `pub get`, nhưng chạy thủ công giúp tránh lỗi lần load đầu tiên.

---

## 5. Sử dụng Keyword từ Plugin

### 5.1. Manual Mode

Sau khi load plugin, các keyword sẽ xuất hiện trong **Keyword Palette**. Kéo thả keyword vào steps và điền tham số.

### 5.2. Script Mode

Gọi keyword theo cú pháp:

```dart
MyPlugin.sayHello(name: "Automation Studio")
```

Ví dụ với plugin JWT mẫu:

```dart
final decoded = Jwt.decode(token: "eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9...")
final expired = Jwt.isExpired(token: "eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9...")
final role = Jwt.getClaim(token: "eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9...", claim: "role")
```

---

## 6. Ví dụ hoàn chỉnh: JWT Plugin

Plugin mẫu đã có sẵn trong repo:

```text
example_plugins/jwt_plugin/
├── plugin.json
├── pubspec.yaml
└── bin/
    └── main.dart
```

### Các keyword có sẵn

| Keyword | Tham số | Return |
|---------|---------|--------|
| `Jwt.decode` | `token` | `map` `{header, payload, signature}` |
| `Jwt.isExpired` | `token` | `boolean` |
| `Jwt.getClaim` | `token`, `claim` | `string` |

### Cài đặt nhanh

```bash
cd example_plugins/jwt_plugin
dart pub get

mkdir -p ~/Documents/AutomationStudio/Plugins
cp -R ../jwt_plugin ~/Documents/AutomationStudio/Plugins/
```

Sau đó mở app, vào **Extensions**, **Refresh** → **Load** plugin `JWT Plugin`.

---

## 7. Plugin Java / Native (Stub)

Hiện tại IDE đã có cấu trúc manifest cho `java` và `native`, nhưng runtime thực thi vẫn đang được phát triển.

| Loại | `entryPoint` | `mainClass` | Trạng thái |
|------|--------------|-------------|------------|
| `java` | Đường dẫn file `.jar` | ✅ Bắt buộc | 🚧 Stub |
| `native` | Đường dẫn thư viện `.so/.dll/.dylib` | ❌ Không cần | 🚧 Stub |
| `dart` | File `.dart` | ❌ Không cần | ✅ Hoạt động |

---

## 8. Gỡ lỗi Plugin

- Kiểm tra log console của IDE khi load/execute plugin.
- Chạy plugin thủ công để test:
  ```bash
  cd /path/to/my_plugin
  dart run bin/main.dart
  ```
  Sau đó nhập JSON request vào terminal và nhấn Enter để xem response.
- Đảm bảo `plugin.json` hợp lệ và `entryPoint` đúng đường dẫn.
- Đảm bảo plugin Dart đã `dart pub get`.

---

## 9. Tham khảo thêm

- Manifest model: [`lib/features/plugin_sdk/models/plugin_manifest.dart`](../lib/features/plugin_sdk/models/plugin_manifest.dart)
- Dart plugin runner: [`lib/features/plugin_sdk/services/dart_plugin_runner.dart`](../lib/features/plugin_sdk/services/dart_plugin_runner.dart)
- Plugin manager UI: [`lib/features/plugin_sdk/screens/plugin_manager_screen.dart`](../lib/features/plugin_sdk/screens/plugin_manager_screen.dart)
- Sample plugin: [`example_plugins/jwt_plugin/`](../example_plugins/jwt_plugin/)
