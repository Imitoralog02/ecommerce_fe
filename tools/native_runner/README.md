# Kiểm thử Android giữ nguyên app thường

Chạy trên Windows bằng PowerShell7.2+ (`pwsh`), dùng Android/Flutter SDK trong
`android/local.properties`. App thường debug phải đang cài và emulator hoạt
động. Runner không tự xóa/cài lại app thường hoặc tự khôi phục dữ liệu cũ.

```powershell
pwsh -File tools/run-android-integration.ps1 -Device emulator-5554
```

Mặc định chạy `integration_test/runner_isolation_test.dart`: chỉ ghi/đọc một
marker trong SharedPreferences và FlutterSecureStorage của app QA, không gọi
backend, đăng nhập, đặt đơn hoặc gửi thông báo.

Để chạy bài checkout đã được chuẩn bị và được phép ghi QA:

```powershell
pwsh -File tools/run-android-integration.ps1 `
  -Device emulator-5554 `
  -Target integration_test/post_p1_checkout_test.dart `
  -DefinesFile .dart_tool/your-approved-fixture.private.json
```

Runner chỉ bảo vệ package; không tự cấp quyền ghi nghiệp vụ hoặc chuẩn bị
fixture backend. Các bài acceptance vẫn giữ opt-in/QA riêng. Không dùng tài
khoản OWNER hoặc dữ liệu thật làm fixture. File defines chứa credentials phải
nằm trong nơi Git ignore, không đặt mật khẩu trực tiếp trên command line.

## Vì sao cách cũ mất dữ liệu

Flutter3.44 `flutter test integration_test/...` có thể giữ package từ APK cũ
trước build, trong khi build mới đổi application ID bằng property. Cleanup dùng
ID cũ và gỡ app thường. Chỉ bật suffix `.e2e` hoặc thêm `--no-uninstall` không
giải quyết toàn bộ việc nhận dạng package/stop app. Không chạy Android acceptance
bằng lệnh `flutter test integration_test/...` trực tiếp trên emulator có app
thường. Unit/widget tests bằng `flutter test` vẫn chạy như trước.

Runner mới dùng adapter chính thức `integration_test_driver.dart`, build trước
rồi `flutter drive --use-application-binary=<APK QA đã xác minh>`. Cùng một ID
từ binary được dùng để install/start/stop/uninstall. Không sửa SDK Flutter,
không đổi application ID/flavor hoặc hành vi bản app thường.

## Các bảo vệ và bằng chứng

- Chỉ nhận serial `emulator-N`, kiểm tra Android thực sự là emulator. Từ chối
  chạy nếu package QA đã tồn tại, để không xóa fixture của phiên khác.
- Chỉ nhận APK có ID chính xác `com.ecommerce.app.ecommerce_fe.e2e` và activity
  đúng. `-TestApk <path>` cho phép dùng binary đã build; APK thường/sai ID bị
  chặn trước mọi lệnh ADB. File binary được giữ read-lock trong khi drive chạy.
- Chụp mốc package thường: UID, thời điểm cài/cập nhật, đường dẫn APK và digest
  từng file dữ liệu bền (trừ cache). Backup tar và digest không in giá trị token.
  Từ chối nếu không đọc được dữ liệu hoặc dữ liệu đổi ngay trong lúc sao lưu.
- Khóa một runner/project; giữ và khôi phục đúng APK thường + sidecar trước
  khi chạy driver. Child build mới nhận property QA; môi trường shell cha không
  bị đổi. Kể cả test fail, cleanup chỉ được dừng/gỡ ID QA cố định, rồi đối chiếu
  package và toàn bộ file dữ liệu thường với mốc trước.
- Backup app, APK có defines và log nằm ở `.dart_tool/android-integration/runs/`
  (Git ignore). Có `before.json`, `after.json`, `result.json`, build/drive logs.
  Không upload thư mục này vào CI/artifact public vì có thể chứa credentials.
  Backup không chứa Android Keystore của hệ điều hành; không thể hứa phục hồi
  phiên sau uninstall từ tar. Ngăn uninstall nhầm vẫn là biện pháp chính.

Kiểm tra helper mà không chạm emulator:

```powershell
pwsh -File tools/native_runner/runner_tests.ps1
```

Kiểm tra nhánh fail có chủ đích (lệnh trả khác0 nhưng app thường phải giữ nguyên):

```powershell
pwsh -File tools/run-android-integration.ps1 -ProbeFailure
```

Test fail/runner fail được báo khác0; `ProtectedAppUnchanged`, artifact và cleanup
vẫn có kết quả riêng trong `result.json`. Không coi dữ liệu bị đổi là thành công
và không tự ghi đè app để che sai lệch. Sau force-kill toàn bộ host/mất điện, hãy
đọc run cuối và kiểm tra lại trước khi chạy tiếp; `finally` không bảo đảm thực
thi khi chính tiến trình PowerShell bị hệ điều hành giết.

## Nghiệm thu Auth/catalog sau cập nhật backend dev

Bài test integration_test/dev_backend_auth_smoke_test.dart kiểm tra guest,
login QA, secure refresh restore và đăng ký qua UI/API thật; không đặt đơn.
Dùng cùng runner với -Target và -DefinesFile. Fixture cần E2E_MAIN_ACCEPTANCE,
E2E_RUN_ID bắt đầu dev-rollout-, E2E_BUYER_EMAIL/PASSWORD/ID của QA CUSTOMER đã
phân loại, E2E_REGISTER_EMAIL/PASSWORD mới mỗi lần và config APP_ENV=dev.
Email đăng ký mẫu phải bắt đầu qa.devrollout. và kết thúc @example.test;
API_BASE_URL là http://10.0.2.2:8080/api/v1. Không tái dùng email đã đăng ký.

Runner không tự phân loại backend: sau khi tạo phải thêm explicit QA marker
ở Auth/Order/Customer qua manifest đã xác minh. Xem backend
docs/dev-backend-rollout.md. Không sửa/cài lại app thường để chuẩn bị test.
