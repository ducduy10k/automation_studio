# Automation Studio CLI

Automation Studio cung cấp một command-line interface (CLI) để chạy kiểm thử từ terminal mà không cần mở giao diện desktop. CLI này được build thành file thực thi native độc lập, không yêu cầu Dart hay Flutter ở máy ngưởi dùng cuối.

## Cấu trúc lệnh

```bash
automation_studio run <đường-dẫn-test-case> [--profile <tên-profile>]
```

- `<đường-dẫn-test-case>`: đường dẫn đến file `.json` của test case hoặc file `.groovy`.
- `--profile`: tên profile trong thư mục `Profiles/` của project. Mặc định là `default`.

Ví dụ:

```bash
automation_studio run \
  project_demo/automation_demo/TestCases/demo.json \
  --profile default
```

## Build CLI

CLI nằm trong `bin/automation_studio_cli.dart` và được build bằng `dart build cli`.

```bash
cd automation_studio
dart build cli -t bin/automation_studio_cli.dart -o build/cli
```

Output:

```text
build/cli/bundle/
  bin/automation_studio_cli
  lib/libdartaotautomation_studio_cli.so
  lib/libsqlite3.so
```

File `bin/automation_studio_cli` là binary native đã bao gồm Dart runtime. Ngưởi dùng cuối không cần cài Dart.

## Bundle toàn bộ app + CLI

Có sẵn script build cho từng platform trong thư mục `scripts/`:

### macOS

```bash
./scripts/build_macos.sh
```

Kết quả:

```text
build/macos/Build/Products/Release/automation_studio.app
build/macos/Automation Studio.dmg
```

Script đọc tên `.app` từ metadata Flutter và ký lại bundle sau khi thêm CLI/JAR. Mặc định dùng chữ ký ad-hoc cho bản build local; có thể truyền identity qua `AUTOMATION_STUDIO_CODESIGN_IDENTITY`.

`.dmg` đã chứa sẵn app bundle và shortcut `Applications` để ngưởi dùng kéo thả.

Nội dung `.app`:

```text
automation_studio.app/
  Contents/MacOS/
    automation_studio        ← Flutter GUI
    automation_studio_cli    ← CLI headless
  Contents/lib/              ← Dart runtime libs
  Contents/Resources/tools/
    groovy-runner-0.1.0.jar  ← Java runner
```

Sau khi cài đặt:

```bash
ln -s /Applications/automation_studio.app/Contents/MacOS/automation_studio_cli \
      /usr/local/bin/automation_studio
```

### Linux

```bash
./scripts/build_linux.sh
```

Kết quả:

```text
build/linux_x64_bundle/Automation Studio/
  automation_studio         ← Flutter GUI
  lib/                      ← Flutter runtime libs
  data/                     ← Flutter assets
  cli/
    bin/automation_studio_cli
    lib/                    ← Dart runtime libs
    tools/
      groovy-runner-0.1.0.jar
```

Sau khi cài đặt:

```bash
sudo cp -R "build/linux_x64_bundle/Automation Studio"/* /opt/automation-studio/
sudo ln -sf /opt/automation-studio/cli/bin/automation_studio_cli /usr/local/bin/automation_studio
```

### Windows

```powershell
.\scripts\build_windows.ps1
```

Kết quả:

```text
build\windows_x64_bundle\Automation Studio\
  automation_studio.exe
  automation_studio_cli.exe
  *.dll
  data\
  tools\
    groovy-runner-0.1.0.jar
```

Sau khi cài đặt, thêm thư mục cài đặt vào PATH.

## Cài đặt shortcut `automation_studio`

Sau khi cài app, mở **Settings → Command Line** và bấm **Install CLI Shortcut**. App sẽ tự động:

- **macOS**: tạo symlink `/usr/local/bin/automation_studio`.
- **Linux**: tạo symlink `~/.local/bin/automation_studio`.
- **Windows**: thêm thư mục cài đặt vào user PATH.

Trên macOS/Linux có thể hiện dialog yêu cầu password. Sau khi cài, mở terminal mới và gõ:

```bash
automation_studio run project_demo/automation_demo/TestCases/demo.json --profile default
```

Nếu không muốn dùng shortcut, vẫn có thể chạy trực tiếp:

```bash
/Applications/automation_studio.app/Contents/MacOS/automation_studio_cli run \
  project_demo/automation_demo/TestCases/demo.json \
  --profile default
```

## Cách CLI tìm runner JAR

CLI tự động tìm `groovy-runner-0.1.0.jar` theo thứ tự:

1. Biến môi trường `AUTOMATION_STUDIO_RUNNER_JAR` (nếu set).
2. Tương đối với binary CLI:
   - `../Resources/tools/groovy-runner-0.1.0.jar` (macOS)
   - `../tools/groovy-runner-0.1.0.jar` (Linux/Windows)
   - `tools/groovy-runner-0.1.0.jar` (cùng thư mục)
3. Tìm trong cây project hoặc thư mục hiện tại.
4. `/opt/automation-studio/tools/groovy-runner-0.1.0.jar`.

Nhờ vậy, sau khi cài đặt đúng cấu trúc bundle, ngưởi dùng chỉ cần gõ:

```bash
automation_studio run project_demo/automation_demo/TestCases/demo.json --profile default
```

không cần set env hay chỉ định JAR.

## Profile variables

CLI tự động đọc file `Profiles/<profile>.json` và lấy object trong key `variables` để truyền vào script Groovy dưới dạng `vars`.

Ví dụ `Profiles/default.json`:

```json
{
  "variables": {
    "baseUrl": "https://example.com",
    "username": "demo"
  }
}
```

Trong script Groovy:

```groovy
WebUI.navigateToUrl(vars.baseUrl)
```

## Object Repository

CLI load toàn bộ object từ `ObjectRepository/` của project (đệ quy cả subfolder) và truyền vào Java runner.

## Library JAR tùy chỉnh

Nếu project có thư mục `libs/` chứa các file `.jar` (ví dụ `dcrb-token-utils.jar`), CLI sẽ tự động thêm chúng vào classpath khi chạy test.

## Mã thoát

- `0` — chạy thành công (PASS).
- `1` — chạy thất bại (FAIL), thiếu tham số, hoặc không tìm thấy project/test case.

## Lưu ý

- CLI chỉ hỗ trợ chạy **một test case** hoặc **một file Groovy** mỗi lần. Chạy toàn bộ test suite từ CLI có thể thực hiện bằng cách export suite ra file Groovy và truyền file đó vào CLI.
- Máy ngưởi dùng vẫn cần có Java runtime để chạy Groovy runner.
