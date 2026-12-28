# Flutter CI

Workflow `.github/workflows/flutter-ci.yml` chạy khi push, pull request hoặc
chạy thủ công trong Actions. Dùng Ubuntu 24.04, Flutter 3.44.0/Dart 3.12.0 và
Temurin 17; dependency phải khớp `pubspec.lock`. Lượt mới trên cùng branch hủy
lượt cũ, job tối đa 30 phút, token chỉ đọc và checkout không lưu credential.

Các bước kiểm tra:

```powershell
flutter pub get --enforce-lockfile
dart format --output=none --set-exit-if-changed lib test
flutter analyze --no-pub
flutter test --no-pub --reporter expanded
pwsh -NoProfile -File tools/native_runner/runner_tests.ps1
flutter build apk --debug --flavor dev --dart-define-from-file=config/dev.json --no-pub
```

Nếu bước format báo lỗi, chạy `dart format` trên đúng các file được liệt kê,
rồi kiểm tra lại. Không bỏ bước format hoặc nới điều kiện chỉ để CI xanh.
Giữ nguyên `pubspec.lock`; không dùng pub upgrade để sửa lỗi định dạng.

`flutter test` ở đây chạy unit/widget tests trong `test/`. Guard tests tạo
fixture file trong thư mục tạm, không chạy ADB và không cài/gỡ app. Build chỉ
sinh APK debug, không cài lên emulator, không ký/phát hành production và không
gọi backend thật. CI không chạy native acceptance trong `integration_test/`.
Muốn kiểm thử thiết bị phải dùng quy trình riêng ở tools/native_runner/README.md.

Khi checkout có thay đổi chưa commit, nên chạy các lệnh trên một bản sao mã
nguồn gồm cả các file mới. Loại `.git`, dotenv, khóa ký, `.dart_tool`, build và
cấu hình máy khỏi bản sao; Flutter tự sinh lại cache. Không chạy flutter clean,
run, drive hoặc test integration trực tiếp để sửa CI trên app đang giữ phiên.
Trên Windows không có quyền tạo symlink, có thể tắt Windows/Linux desktop bằng
`FLUTTER_WINDOWS=false` và `FLUTTER_LINUX=false` chỉ trong tiến trình kiểm tra
Android; không cần thay Developer Mode hoặc cấu hình Flutter toàn máy.

GitHub chỉ kiểm tra nội dung đã commit/push. Kết quả local trên working tree có
thay đổi UI chưa commit không đồng nghĩa workflow đã kiểm tra các thay đổi UI
đó. Xác nhận run gắn đúng commit, đủ mọi bước test/guard/build thành công.
