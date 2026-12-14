---
name: automation-studio-vi
description: Hướng dẫn sử dụng Automation Studio IDE dành cho ngườii dùng cuối: khởi động app, tạo dự án, viết test case, quản lý object repository, chạy test, xem báo cáo, build gói phân phối và xử lý lỗi thường gặp.
---

# Hướng dẫn sử dụng Automation Studio

Automation Studio là phần mềm IDE để tạo và chạy các kịch bản kiểm thử tự động cho web, mobile, API. Bạn không cần biết lập trình — chỉ cần kéo thả, chọn keyword và điền tham số.

> **Lưu ý**: Đây là hướng dẫn dành cho ngườii sử dụng phần mềm. Các vấn đề về cài đặt, build, hoặc phát triển IDE vui lòng liên hệ admin/dev.

## Khởi động ứng dụng

Mở Automation Studio như một ứng dụng desktop bình thường:

- **Windows**: Nhấp đúp vào shortcut `Automation Studio` trên desktop hoặc menu Start.
- **macOS**: Mở từ Launchpad hoặc thư mục Applications.
- **Linux**: Nhấp đúp vào file `automation_studio` hoặc shortcut đã tạo.

Nếu chưa có shortcut, hãy tìm file thực thi trong thư mục cài đặt và chạy trực tiếp.

## Màn hình chính (Welcome)

Khi mở app, bạn sẽ thấy màn hình welcome với các lựa chọn:

- **New Project** — tạo dự án mới
- **Open Project** — mở dự án đã có
- **Clone Git Project** — clone dự án từ Git
- **Sample Projects** — các mẫu dự án có sẵn (Web UI, API, Mobile, v.v.)
- **Documentation / Settings** — tài liệu và cài đặt

## Tạo dự án mới

1. Nhấn **New Project**.
2. Chọn template:
   - **Blank Project** — dự án trống
   - **Web Example** — có sẵn test case web mẫu
   - **Mobile Example** — có sẵn test case mobile mẫu
   - **Web + Mobile Example** — có cả hai mẫu
3. Nhập tên dự án và chọn thư mục lưu.
4. Nhấn **Create**.

Dự án sẽ được tạo với cấu trúc thư mục:

```
<project-name>/
├── TestCases/         # Các test case
├── ObjectRepository/  # Các đối tượng/locator
├── TestSuites/        # Các test suite
├── TestListeners/     # Listener/hook
├── DataFiles/         # File dữ liệu test
├── Keywords/          # Keyword tùy chỉnh
├── Checkpoints/       # Baseline kiểm tra
├── Profiles/          # Biến môi trường
├── Reports/           # Báo cáo chạy test
├── Include/           # Tài nguyên dùng chung
└── Plugins/           # Plugin bên ngoài
```

## Mở dự án có sẵn

1. Nhấn **Open Project**.
2. Chọn thư mục chứa file `project.json`.
3. IDE sẽ load toàn bộ cấu trúc dự án vào sidebar bên trái.

## Viết test case

### Nguyên tắc chọn keyword

> **Luôn ưu tiên dùng keyword có sẵn trong Automation Studio.** Xem danh sách đầy đủ và cách dùng từng keyword trong file `KEYWORDS.md`. Chỉ dùng custom keyword hoặc Groovy script thô khi yêu cầu nghiệp vụ thực sự không thể đáp ứng bởi các keyword built-in.
>
> Ví dụ: thay vì viết custom để "chờ element rồi click", hãy dùng hai keyword `waitForElementClickable` rồi `click`.

### Tạo test case mới

1. Trong sidebar, chuột phải vào thư mục `TestCases/`.
2. Chọn **New Test Case**.
3. Nhập tên và mô tả.
4. Test case mở ra ở khu vực chính giữa.

### Thêm step

1. Trong test case designer, nhấn **Add Step**.
2. Chọn keyword từ danh sách, ví dụ:
   - Web: `openBrowser`, `navigateToUrl`, `click`, `setText`, `verifyElementPresent`, `takeScreenshot`, `closeBrowser`
   - Mobile: `tap`, `setText`, `startApplication`, `closeApplication`
   - API: `sendRequest`, `verifyStatusCode`, `verifyJsonPath`
   - Control flow: `if`, `else`, `switch`, `while`, `forEach`
3. Điền các tham số:
   - **Object** — chọn từ Object Repository (nếu keyword cần)
   - **Parameters** — điền các giá trị như URL, text, timeout, v.v.
   - **Output Variable** — tên biến để lưu kết quả (ví dụ: `screenshot`)
   - **Comment** — ghi chú cho step
4. Kéo thả để sắp xếp thứ tự các step.

### Ví dụ test case web đơn giản

| Step | Keyword | Parameters | Object | Comment |
|------|---------|------------|--------|---------|
| 1 | `openBrowser` | `headless: true` | — | Mở trình duyệt headless |
| 2 | `maximizeWindow` | — | — | Phóng to cửa sổ |
| 3 | `navigateToUrl` | `url: https://example.com` | — | Truy cập trang |
| 4 | `waitForPageLoad` | `timeout: 30` | — | Chờ trang load |
| 5 | `delay` | `seconds: 3` | — | Chờ content render |
| 6 | `takeScreenshot` | — | — | Chụp màn hình |
| 7 | `closeBrowser` | — | — | Đóng trình duyệt |

## Quản lý Object Repository

Object Repository lưu các đối tượng trên UI (button, input, v.v.) để tái sử dụng trong nhiều test case.

### Thêm object mới

1. Chuột phải vào `ObjectRepository/` trong sidebar.
2. Chọn **New Test Object**.
3. Nhập:
   - **Name** — tên hiển thị
   - **Type** — `web`, `mobile`, `desktop`, `api`
   - **Folder Path** — nhóm thư mục (ví dụ: `Login`)
   - **Locators** — thêm một hoặc nhiều locator với strategy và value
     - Ví dụ: `cssSelector` = `input[name="q"]`, `xpath` = `//input[@name="q"]`
   - **Priority** — độ ưu tiên cao hơn sẽ được dùng trước

### Sử dụng object trong test case

Khi thêm step có cần object (ví dụ `click`, `setText`), chọn object từ dropdown **Object**. Hệ thống sẽ tự động dùng locator của object đó.

## Chạy test case

1. Mở test case cần chạy.
2. Nhấn nút **Run** trên toolbar hoặc trong tab test case.
3. Chọn execution profile (nếu có).
4. IDE sẽ:
   - Sinh script từ test case
   - Khởi động runner
   - Stream log và kết quả từng step về panel bên dưới

### Kết quả chạy

- **Xanh** — step pass
- **Đỏ** — step fail
- Panel log hiển thị chi tiết: thờii gian chạy, lỗi (nếu có), screenshot

## Tạo Test Suite

Test Suite cho phép chạy nhiều test case theo thứ tự.

1. Chuột phải `TestSuites/` → **New Test Suite**.
2. Kéo các test case từ sidebar vào suite.
3. Sắp xếp thứ tự bằng kéo thả.
4. Nhấn **Run** để chạy toàn bộ suite.

## Execution Profiles

Profiles dùng để lưu các biến môi trường như URL, credentials, timeout.

### Tạo profile

1. Chuột phải `Profiles/` → **New Profile**.
2. Nhập tên profile (ví dụ: `dev`, `staging`, `production`).
3. Thêm các biến dạng key-value:
   - `baseUrl` = `https://dev.example.com`
   - `username` = `testuser`
   - `timeout` = `30`

### Sử dụng biến trong test case

Trong tham số string, dùng cú pháp `${variableName}`, ví dụ:

```
url: ${baseUrl}/login
```

Khi chạy, giá trị sẽ được thay bằng giá trị trong profile đã chọn.

## Xem báo cáo (Reports)

Sau khi chạy test, báo cáo được lưu trong thư mục `Reports/`.

1. Mở `Reports/` trong sidebar.
2. Chọn báo cáo theo ngày/thờii gian chạy.
3. Xem tổng quan: số test pass/fail, thờii gian, log chi tiết từng step.

## Build gói phân phối

Build để tạo gói chạy độc lập không cần IDE.

1. Mở dự án.
2. Nhấn nút **Build** trên toolbar.
3. Chọn profile (nếu cần).
4. Chọn có nén zip hay không.
5. Gói xuất hiện trong thư mục `dist/` của dự án.

Sau khi build, bạn có thể chạy gói này trên máy khác bằng script `run.sh` (Linux/macOS) hoặc `run.bat` (Windows).

## Các tính năng UI chính

- **Project Explorer** (sidebar trái) — duyệt cấu trúc dự án
- **Test Case Designer** (trung tâm) — kéo thả và cấu hình test case
- **Object Repository Editor** — quản lý locators
- **Execution Log** (panel dưới) — xem log chạy test real-time
- **Toolbar** — New, Open, Save, Run, Build
- **Settings** — cấu hình IDE, đường dẫn runner, theme, ngôn ngữ

## Xử lý lỗi thường gặp

### Ứng dụng không mở được

- Kiểm tra máy đã cài Automation Studio chưa.
- Thử mở lại từ shortcut hoặc file thực thi.
- Nếu vẫn không được, liên hệ admin/dev để kiểm tra cài đặt.

### Không chạy được test (runner lỗi)

- Kiểm tra trong Settings xem đường dẫn runner JAR đã đúng chưa.
- Nếu runner chưa được cài, liên hệ admin/dev.

### Element không tìm thấy

- Kiểm tra locator trong Object Repository có đúng không.
- Tăng timeout trong step `waitForElementPresent`.
- Thêm `delay` để chờ dynamic content render.
- Kiểm tra element có nằm trong iframe không.

### Screenshot trắng hoặc không đầy đủ

- Thêm `maximizeWindow` sau `openBrowser`.
- Thêm `delay(3)` trước `takeScreenshot`.
- Đảm bảo `waitForPageLoad` đã hoàn thành.

### Test case fail ở bước mở trình duyệt

- Nếu chạy trên máy không có màn hình, set `headless: true` trong step `openBrowser`.
- Hoặc liên hệ admin để cấu hình môi trường chạy headless.

## Best practices

1. **Đặt tên rõ ràng** — test case, object, profile nên có tên mô tả nội dung.
2. **Tái sử dụng object** — lưu locator vào Object Repository thay vì hard-code trong từng step.
3. **Dùng profiles** — tách biệt URL/credentials theo môi trường dev/staging/production.
4. **Chia nhỏ test case** — mỗi test case nên kiểm tra một luồng nghiệp vụ cụ thể.
5. **Thêm comment** — giải thích mục đích từng step để dễ bảo trì.
6. **Dùng suite** — nhóm các test case liên quan thành suite để chạy batch.
