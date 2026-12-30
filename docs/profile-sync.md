# Đồng bộ ngày sinh và giới tính

Hồ sơ tài khoản đăng nhập lấy từ backend `GET /api/v1/me`, lưu bằng
`PUT /api/v1/me`. Ngày hiển thị `DD/MM/YYYY`, API dùng `YYYY-MM-DD` không múi giờ.
Giới tính Nữ/Nam/Khác tương ứng `FEMALE`/`MALE`/`OTHER`. Để trống ngày sinh
hoặc chọn "Chưa cung cấp" sẽ gửi null để xóa. Ngày không tồn tại hoặc tương lai
bị từ chối. Lỗi lưu không cập nhật hồ sơ như thể đã thành công.

Auth backend cần migration V10 và hợp đồng birthday/gender mới trước khi
phát hành app. Client cũ không gửi hai trường mới sẽ giữ giá trị server cũ.
Xem tài liệu `docs/profile-sync.md` của repository backend để biết hợp đồng API.

Hồ sơ remote không nhập hoặc ghi lại khóa local cũ không gắn tài khoản.
Đổi tài khoản xóa ngay hồ sơ đang hiển thị; tải/lưu kiểm tra owner, phiên và
revision để phản hồi cũ không ghi đè người dùng mới hoặc lần lưu mới hơn.
Form đang mở cũng gắn với owner/phiên lúc mở. Logout chậm không xóa phiên mới.
Ví/xu, giao dịch và các khóa nâng cấp local giữ nguyên.

## Kiểm thử đã đạt

- 483 unit/widget test; analyzer không lỗi; 9 native runner guard.
- `test/profile_sync_test.dart`: 9 regression về codec, server authoritative,
  null, lỗi lưu, owner/phiên, form cũ, GET/PUT/logout đến muộn.
- `integration_test/profile_sync_test.dart`: emulator `.e2e` độc lập, hai tài
  khoản A/B dùng form thật, xác nhận API và client khác, không nhập hồ sơ local
  cũ. Harness force-stop rồi mở lại cùng APK, khôi phục phiên và hồ sơ A;
  hồ sơ B vẫn đúng. Cả hai lần chạy có kết quả official driver true, 0 failure.
- Hai giai đoạn giữ nguyên 4 fixture ví, xu và lịch sử giao dịch. App thường
  được đối chiếu package/UID/file local và backend dữ liệu/phiên trước/sau.

Native target chỉ chạy với `E2E_PROFILE_SYNC=true`, API QA cổng 20880 và
credential tài khoản QA. Build dùng `ORG_GRADLE_PROJECT_NEORA_E2E=true` để
tạo đúng package `com.ecommerce.app.ecommerce_fe.e2e`; tuyệt đối không dùng
target này trên package thường. Không commit file defines, mật khẩu hoặc APK.

Nghiệm thu đã gỡ package/stack/container và bản build thử nghiệm. Mã nguồn
đã cập nhật, chưa thay APK hoặc triển khai backend thường.
Kết quả trên là nghiệm thu local trước khi xuất bản. GitHub Actions cần kiểm tra
riêng theo đúng SHA commit; push không cập nhật app hoặc backend thường.
