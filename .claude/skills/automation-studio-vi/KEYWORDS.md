# Danh sách Keyword và hướng dẫn sử dụng

> **Quy tắc vàng**: Luôn ưu tiên sử dụng các keyword có sẵn trong Automation Studio. Chỉ sử dụng keyword tùy chỉnh (custom keyword) hoặc script Groovy thô khi yêu cầu nghiệp vụ không thể đáp ứng bởi bất kỳ keyword built-in nào dưới đây.

## Cách đọc bảng keyword

| Cột | Ý nghĩa |
|-----|---------|
| **Keyword** | Tên đầy đủ dùng trong IDE |
| **Object** | Có cần chọn object từ Object Repository không |
| **Parameters** | Các tham số có thể điền |
| **Output** | Có thể lưu kết quả vào biến không |
| **Mô tả** | Keyword làm gì |

---

## 1. Web Keywords

Dùng cho tự động hóa trên trình duyệt web.

### Mở/đóng trình duyệt

| Keyword | Object | Parameters | Output | Mô tả |
|---------|--------|------------|--------|-------|
| `web.openBrowser` | Không | `url` (string, optional), `headless` (boolean, default false) | Không | Mở trình duyệt. Nếu cần chạy ẩn (không có màn hình), set `headless: true`. |
| `web.closeBrowser` | Không | Không | Không | Đóng trình duyệt và dọn tài nguyên. |
| `web.maximizeWindow` | Không | Không | Không | Phóng to cửa sổ trình duyệt. |

### Điều hướng trang

| Keyword | Object | Parameters | Output | Mô tả |
|---------|--------|------------|--------|-------|
| `web.navigateToUrl` | Không | `url` (string, required) | Không | Truy cập đến một URL. |
| `web.back` | Không | Không | Không | Quay lại trang trước trong lịch sử. |
| `web.forward` | Không | Không | Không | Tiến tới trang sau trong lịch sử. |
| `web.refresh` | Không | Không | Không | Tải lại trang hiện tại. |
| `web.waitForPageLoad` | Không | `timeout` (int, default 30) | Không | Chờ trang tải xong (document.readyState == complete). |
| `web.delay` | Không | `seconds` (int, required) | Không | Dừng thực thi một khoảng thờii gian (giây). |

### Chuyển đổi cửa sổ/tab

| Keyword | Object | Parameters | Output | Mô tả |
|---------|--------|------------|--------|-------|
| `web.switchToWindowIndex` | Không | `index` (int, required) | Không | Chuyển sang cửa sổ theo chỉ số (bắt đầu từ 0). |
| `web.switchToWindowTitle` | Không | `title` (string, required) | Không | Chuyển sang cửa sổ có title chứa chuỗi. |
| `web.switchToWindowUrl` | Không | `url` (string, required) | Không | Chuyển sang cửa sổ có URL chứa chuỗi. |

### Tương tác với element

Tất cả các keyword dưới đây đều cần một **Object** từ Object Repository (hoặc điền trực tiếp `locator` + `strategy`).

| Keyword | Object | Parameters | Output | Mô tả |
|---------|--------|------------|--------|-------|
| `web.click` | Có | `locator` (string, optional nếu có object), `strategy` (string, default cssSelector) | Không | Click chuột trái vào element. |
| `web.doubleClick` | Có | `locator`, `strategy` | Không | Double-click vào element. |
| `web.rightClick` | Có | `locator`, `strategy` | Không | Click chuột phải vào element. |
| `web.setText` | Có | `text` (string, required), `clear` (boolean, default true) | Không | Nhập text vào input, có thể xóa trước khi nhập. |
| `web.sendKeys` | Có | `text` (string, required) | Không | Gõ thêm text vào input mà không xóa. |
| `web.clearText` | Có | Không | Không | Xóa nội dung input. |
| `web.check` | Có | Không | Không | Tích chọn checkbox/radio. |
| `web.uncheck` | Có | Không | Không | Bỏ tích checkbox. |
| `web.uploadFile` | Có | `filePath` (string, required) | Không | Set đường dẫn file cho input type=file. |
| `web.selectOptionByValue` | Có | `value` (string), `isRegex` (boolean, default false) | Không | Chọn option trong dropdown theo value. |
| `web.selectOptionByLabel` | Có | `label` (string), `isRegex` (boolean, default false) | Không | Chọn option theo text hiển thị. |
| `web.selectOptionByIndex` | Có | `index` (int) | Không | Chọn option theo chỉ số (bắt đầu từ 0). |

### Kiểm tra và chờ element

| Keyword | Object | Parameters | Output | Mô tả |
|---------|--------|------------|--------|-------|
| `web.verifyElementPresent` | Có | `locator`, `strategy` | Boolean | Kiểm tra element có tồn tại trong DOM. |
| `web.waitForElementPresent` | Có | `locator`, `strategy`, `timeout` (default 10) | Boolean | Chờ element xuất hiện trong DOM. |
| `web.waitForElementVisible` | Có | `locator`, `strategy`, `timeout` (default 10) | Boolean | Chờ element hiển thị trên màn hình. |
| `web.waitForElementClickable` | Có | `locator`, `strategy`, `timeout` (default 10) | Boolean | Chờ element có thể click được. |
| `web.waitForElementNotPresent` | Có | `locator`, `strategy`, `timeout` (default 10) | Boolean | Chờ element biến mất khỏi DOM. |
| `web.waitForElementNotVisible` | Có | `locator`, `strategy`, `timeout` (default 10) | Boolean | Chờ element không còn hiển thị. |

### Chụp màn hình

| Keyword | Object | Parameters | Output | Mô tả |
|---------|--------|------------|--------|-------|
| `web.takeScreenshot` | Không | Không | String (base64) | Chụp ảnh màn hình trang web. Lưu vào biến để nhúng vào report. |

---

## 2. Mobile Keywords

Dùng cho tự động hóa trên thiết bị di động (Android/iOS) thông qua Appium.

### Khởi động/đóng ứng dụng

| Keyword | Object | Parameters | Output | Mô tả |
|---------|--------|------------|--------|-------|
| `mobile.startApplication` | Không | `platform` (android/ios), `appPath` (string), `capabilities` (map) | Không | Khởi động ứng dụng mobile. |
| `mobile.startExistingApplication` | Không | `platform`, `bundleId` (string, required), `capabilities` (map) | Không | Khởi động ứng dụng đã cài đặt sẵn. |
| `mobile.closeApplication` | Không | Không | Không | Đóng ứng dụng và session. |
| `mobile.closeSession` | Không | Không | Không | Alias của `mobile.closeApplication`. |

### Tương tác gesture

Tất cả keyword dưới đây cần một **Object** mobile.

| Keyword | Object | Parameters | Output | Mô tả |
|---------|--------|------------|--------|-------|
| `mobile.tap` | Có | `timeout` (int, default 10) | Không | Tap vào element. |
| `mobile.doubleTap` | Có | `timeout` (int, default 10) | Không | Double-tap vào element. |
| `mobile.longPress` | Có | `duration` (int, default 2000 ms), `timeout` | Không | Nhấn giữ element. |
| `mobile.dragAndDrop` | Có (source) | `destinationObjectId` (string, required), `timeout` | Không | Kéo element đến object đích. |
| `mobile.setText` | Có | `text` (string), `timeout` | Không | Nhập text vào input. |
| `mobile.clearText` | Có | `timeout` | Không | Xóa text trong input. |
| `mobile.sendKeys` | Có | `text` (string), `timeout` | Không | Gõ thêm phím vào element. |
| `mobile.hideKeyboard` | Không | Không | Không | Ẩn bàn phím. |
| `mobile.getText` | Có | `timeout` | String | Lấy text của element. |

### Thông tin thiết bị

| Keyword | Object | Parameters | Output | Mô tả |
|---------|--------|------------|--------|-------|
| `mobile.getDeviceWidth` | Không | Không | Int | Chiều rộng màn hình (pixel). |
| `mobile.getDeviceHeight` | Không | Không | Int | Chiều cao màn hình (pixel). |
| `mobile.getDeviceOrientation` | Không | Không | String | Hướng màn hình hiện tại. |
| `mobile.setDeviceOrientation` | Không | `orientation` (PORTRAIT/LANDSCAPE) | Không | Xoay màn hình. |
| `mobile.getCurrentContext` | Không | Không | String | Lấy context automation hiện tại. |
| `mobile.pressBack` | Không | Không | Không | Nhấn nút back (Android). |
| `mobile.openNotifications` | Không | Không | Không | Mở notification shade (Android). |

### Chuyển đổi context

| Keyword | Object | Parameters | Output | Mô tả |
|---------|--------|------------|--------|-------|
| `mobile.switchToWebView` | Không | `context` (string, optional) | Không | Chuyển sang WebView. |
| `mobile.switchToNativeApp` | Không | Không | Không | Chuyển về native app. |

### Cuộn và swipe

| Keyword | Object | Parameters | Output | Mô tả |
|---------|--------|------------|--------|-------|
| `mobile.scrollToText` | Không | `text` (string) | Không | Cuộn màn hình đến khi thấy text. |
| `mobile.swipe` | Không | `startX`, `startY`, `endX`, `endY` (number) | Không | Thực hiện swipe theo tọa độ. |
| `mobile.swipeWithDuration` | Không | `startX`, `startY`, `endX`, `endY`, `duration` (ms, default 500) | Không | Swipe với thờii gian tùy chỉnh. |

### Kiểm tra element

| Keyword | Object | Parameters | Output | Mô tả |
|---------|--------|------------|--------|-------|
| `mobile.verifyElementExist` | Có | `timeout` (default 10) | Boolean | Kiểm tra element tồn tại. |
| `mobile.verifyElementNotExist` | Có | `timeout` | Boolean | Kiểm tra element không tồn tại. |
| `mobile.verifyElementVisible` | Có | `timeout` | Boolean | Kiểm tra element hiển thị. |
| `mobile.verifyElementNotVisible` | Có | `timeout` | Boolean | Kiểm tra element không hiển thị. |
| `mobile.verifyElementText` | Có | `text` (string), `timeout` | Boolean | Kiểm tra text của element. |
| `mobile.verifyElementChecked` | Có | `timeout` | Boolean | Kiểm tra element được chọn. |
| `mobile.verifyElementNotChecked` | Có | `timeout` | Boolean | Kiểm tra element không được chọn. |
| `mobile.verifyElementHasAttribute` | Có | `attribute` (string), `timeout` | Boolean | Kiểm tra element có attribute. |
| `mobile.verifyElementNotHasAttribute` | Có | `attribute`, `timeout` | Boolean | Kiểm tra element không có attribute. |
| `mobile.verifyElementAttributeValue` | Có | `attribute`, `value`, `timeout` | Boolean | Kiểm tra giá trị attribute. |

### Chờ element

| Keyword | Object | Parameters | Output | Mô tả |
|---------|--------|------------|--------|-------|
| `mobile.waitForElementPresent` | Có | `timeout` (default 10) | Boolean | Chờ element xuất hiện. |
| `mobile.waitForElementNotPresent` | Có | `timeout` | Boolean | Chờ element biến mất. |
| `mobile.waitForElementHasAttribute` | Có | `attribute`, `timeout` | Boolean | Chờ element có attribute. |
| `mobile.waitForElementNotHasAttribute` | Có | `attribute`, `timeout` | Boolean | Chờ element mất attribute. |
| `mobile.waitForElementAttributeValue` | Có | `attribute`, `value`, `timeout` | Boolean | Chờ attribute có giá trị mong muốn. |

### Chụp màn hình và delay

| Keyword | Object | Parameters | Output | Mô tả |
|---------|--------|------------|--------|-------|
| `mobile.takeScreenshot` | Không | Không | String | Chụp ảnh màn hình thiết bị. |
| `mobile.delay` | Không | `seconds` (int) | Không | Dừng thực thi. |
| `mobile.executeMobileCommand` | Không | `command` (string), `arguments` (map) | Map | Chạy lệnh Appium thô (chỉ dùng khi không có keyword phù hợp). |

---

## 3. API Keywords

Dùng để kiểm thử API HTTP.

| Keyword | Object | Parameters | Output | Mô tả |
|---------|--------|------------|--------|-------|
| `api.sendRequest` | Không | `method` (GET/POST/PUT/...), `url`, `headers` (map), `queryParams` (map), `body` (string), `bodyType` (json/xml/form/...), `authType` (none/bearer/basic/apiKey), và các tham số auth tương ứng | Response object | Gửi HTTP request và lưu response. |
| `api.sendSavedRequest` | Không | `requestId` (string) | Response object | Gửi request đã lưu trong API Client. |
| `api.verifyStatusCode` | Không | `expectedStatusCode` (int, default 200) | Boolean | Kiểm tra status code. |
| `api.verifyResponseContains` | Không | `expectedText` (string) | Boolean | Kiểm tra response body chứa chuỗi. |
| `api.verifyJsonPath` | Không | `jsonPath` (string), `expectedValue` (string) | Boolean | Kiểm tra giá trị tại JSONPath. |
| `api.setVariableFromResponse` | Không | `jsonPath` (string), `variableName` (string) | Không | Lấy giá trị từ response và lưu vào biến. |

### Tham số auth cho `api.sendRequest`

| Auth Type | Tham số cần thêm |
|-----------|------------------|
| `none` | Không cần thêm |
| `bearer` | `authToken` |
| `basic` | `username`, `password` |
| `apiKey` | `apiKeyName`, `apiKeyValue`, `apiKeyInHeader` (true/false) |

---

## 4. Control Flow Keywords

Dùng để điều khiển luồng thực thi. Các keyword này có **children steps** (step con) bên trong.

| Keyword | Object | Parameters | Output | Mô tả |
|---------|--------|------------|--------|-------|
| `control.if` | Không | `condition` (string/boolean) | Không | Thực thi children nếu điều kiện đúng. |
| `control.else` | Không | Không | Không | Đặt ngay sau `control.if`, thực thi children nếu điều kiện sai. |
| `control.switch` | Không | `expression` (string) | Không | Rẽ nhánh theo giá trị expression. |
| `control.case` | Không | `value` (string) | Không | Một nhánh trong `switch`. Cần `break` ở cuối. |
| `control.default` | Không | Không | Không | Nhánh mặc định trong `switch`. |
| `control.while` | Không | `condition` (string/boolean) | Không | Lặp children trong khi điều kiện đúng. |
| `control.forEach` | Không | `collection` (list), `variable` (string, default item) | Không | Lặp qua từng phần tử trong collection. |

### Ví dụ `if/else`

```
Step 1: control.if
  condition: ${userRole} == 'admin'
  ├─ Step 1.1: web.click (Admin Panel)
  └─ Step 1.2: web.verifyElementPresent (Admin Dashboard)
Step 2: control.else
  ├─ Step 2.1: web.click (User Menu)
  └─ Step 2.2: web.verifyElementPresent (User Dashboard)
```

---

## 5. Cách chọn Object vs điền Locator trực tiếp

### Cách 1: Dùng Object Repository (khuyến nghị)

1. Tạo object trong `ObjectRepository/` với tên và locator.
2. Trong step, chọn object từ dropdown **Object**.
3. Không cần điền `locator` và `strategy`.

**Ưu điểm**: Dễ bảo trì, tái sử dụng, thay đổi locator một chỗ.

### Cách 2: Điền locator trực tiếp

Trong step, để **Object** trống và điền:
- `locator`: giá trị locator (ví dụ: `input[name="q"]`, `//button[@id="submit"]`)
- `strategy`: `cssSelector`, `xpath`, `id`, `name`, `attribute`

**Chỉ dùng cách này khi test nhanh hoặc locator dùng một lần.**

---

## 6. Ví dụ test case hoàn chỉnh

### Test case: Đăng nhập web

| Step | Keyword | Object | Parameters |
|------|---------|--------|------------|
| 1 | `web.openBrowser` | — | `headless: false` |
| 2 | `web.navigateToUrl` | — | `url: ${baseUrl}/login` |
| 3 | `web.waitForPageLoad` | — | `timeout: 30` |
| 4 | `web.setText` | `Login/username` | `text: ${username}` |
| 5 | `web.setText` | `Login/password` | `text: ${password}` |
| 6 | `web.click` | `Login/submitBtn` | — |
| 7 | `web.waitForElementVisible` | `Dashboard/welcomeMsg` | `timeout: 10` |
| 8 | `web.takeScreenshot` | — | output variable: `screenshot` |
| 9 | `web.closeBrowser` | — | — |

### Test case: Kiểm tra API

| Step | Keyword | Parameters | Output |
|------|---------|------------|--------|
| 1 | `api.sendRequest` | `method: GET`, `url: ${apiBaseUrl}/users/1`, `authType: bearer`, `authToken: ${token}` | `response` |
| 2 | `api.verifyStatusCode` | `expectedStatusCode: 200` | — |
| 3 | `api.verifyJsonPath` | `jsonPath: \$.data.id`, `expectedValue: 1` | — |

---

## 7. Khi nào được phép custom keyword/script

Chỉ sử dụng custom keyword hoặc Groovy script thô khi:

1. Yêu cầu không thể thực hiện bằng bất kỳ keyword built-in nào ở trên.
2. Cần xử lý logic phức tạp (ví dụ: tính toán, parse dữ liệu đặc biệt, gọi thư viện bên ngoài).
3. Cần tích hợp với hệ thống không được hỗ trợ sẵn.

**Trước khi quyết định custom, hãy kiểm tra lại danh sách keyword**: có thể kết hợp vài keyword đơn giản là đủ.

Ví dụ: Thay vì viết custom keyword để "chờ element rồi click", hãy dùng:
1. `web.waitForElementClickable`
2. `web.click`

---

## 8. Mẹo sử dụng keyword hiệu quả

- **Luôn đóng browser/session**: Mỗi test case nên có `web.closeBrowser` hoặc `mobile.closeApplication` ở cuối.
- **Chờ đợi hợp lý**: Dùng `waitForPageLoad`, `waitForElementVisible`, `waitForElementClickable` thay vì `delay` cố định.
- **Dùng `delay` ít thôi**: Chỉ dùng `delay` khi không có cách chờ nào đáng tin cậy hơn.
- **Lưu screenshot**: Thêm `takeScreenshot` trước khi đóng browser để dễ debug.
- **Tách test case nhỏ**: Mỗi test case nên kiểm tra một kịch bản rõ ràng.
- **Dùng profiles**: Đưa URL, credentials vào profile thay vì hard-code trong test case.
