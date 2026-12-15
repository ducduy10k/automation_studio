# Bộ skill cho người dùng Automation Studio

Bộ này giúp AI tạo **project kiểm thử mở được bằng IDE Automation Studio**, không dùng để phát triển mã nguồn IDE hay tạo ứng dụng cần kiểm thử.

## Gói sử dụng

Thư mục `automation-studio-project/` là một skill hoàn chỉnh, có thể chia sẻ nguyên thư mục hoặc ZIP. Bên trong gồm:

- `SKILL.md`: quy trình AI tạo, chỉnh sửa, kiểm tra và chạy project.
- `references/`: định dạng project, mobile Android/iOS, cách chạy, giới hạn runtime và danh mục keyword chuẩn.
- `scripts/project_tool.py`: tạo project smoke, kiểm tra cấu trúc/tham chiếu và tra keyword; chỉ cần Python 3.
- `agents/openai.yaml`: metadata cho công cụ AI có hỗ trợ định dạng này.

Cài/import cả thư mục theo cơ chế skill của công cụ AI bạn dùng. Nếu công cụ không hỗ trợ skill, cung cấp thư mục này làm context và yêu cầu AI đọc `SKILL.md`, sau đó đọc reference phù hợp. Các liên kết trong skill là đường dẫn tương đối để giữ tính di động. Bộ skill không cần tài khoản, plugin hoặc đường dẫn riêng của tác giả.

## Prompt mẫu cho người dùng

```text
Dùng skill automation-studio-project để tạo project kiểm thử trong [thư mục tôi chọn].
Ứng dụng: [URL web, package Android/bundle ID iOS hoặc file app].
Loại: [web/mobile/API].
Kịch bản cần kiểm thử: [các bước và kết quả mong đợi].
Dữ liệu/locator: [thông tin tôi cung cấp hoặc nguồn được phép kiểm tra].
Hãy tạo project, kiểm tra tính hợp lệ, rồi báo riêng phần đã chạy và chưa chạy.
```

Khi công cụ hỗ trợ gọi skill bằng tên, dùng `$automation-studio-project`.

Không cần điền UDID, deviceName hay platform vào profile mobile. Người dùng chọn thiết bị trong IDE hoặc qua `--device` của CLI tương thích. Việc nhận iPhone khác với tạo phiên Appium: chạy iOS thật còn cần môi trường WebDriverAgent hoạt động.

## Dùng công cụ tạo/kiểm tra

Thay `/path/to/skill` và đích bằng đường dẫn thực tế; `init` không ghi đè project có sẵn.

```bash
python3 /path/to/skill/scripts/project_tool.py init ./MyMobileTests --platform mobile --app-id com.example.myapp
python3 /path/to/skill/scripts/project_tool.py init ./MyWebTests --platform web --url https://your-authorized-site.example
python3 /path/to/skill/scripts/project_tool.py init ./MyApiTests --platform api --url https://your-authorized-api.example/health --expected-status 200
python3 /path/to/skill/scripts/project_tool.py validate ./MyMobileTests
python3 /path/to/skill/scripts/project_tool.py keywords mobile.start
```

Công cụ chỉ tạo/kiểm tra file, không gọi các URL hay mở app. Project sinh ban đầu là **smoke kiểm tra khởi động/transport**, chưa thay thế bộ test nghiệp vụ. Kết quả validate hợp lệ không có nghĩa test đã PASS.

## Dành cho người bảo trì IDE

Khi đổi model, keyword hoặc Java runtime, cập nhật references và xuất lại keyword canonical từ registry trong môi trường Flutter:

```bash
flutter test --no-pub skills/automation-studio-project/scripts/refresh_keywords.dart
python3 -m unittest discover -s test/skills -p 'test_*.py'
flutter test --no-pub test/skills/project_skill_compatibility_test.dart
```

Kiểm tra lại skill khi phát hành IDE; không dùng tài liệu README cũ thay cho schema/runtime thực tế. ZIP phân phối nên chỉ chứa thư mục skill, loại bỏ `__pycache__` và file test/log tạm.
