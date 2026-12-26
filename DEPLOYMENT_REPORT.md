# Triển khai backend chính NÉORA

Ngày kiểm tra: 23/12/2026. Người dùng đã phê duyệt triển khai backend chính và
ba migration Catalog/Order. Đã hoàn tất trên máy hiện tại, qua Gateway8080;
đây chưa phải triển khai máy chủ production công khai.

## Kết quả

| Hạng mục | Kết quả quan sát |
| --- | --- |
| Dịch vụ | Cả7 dịch vụ UP; PID, cổng và hash JAR đúng bản đã kiểm thử. |
| Migration | Catalog V10/V11 và Order V7 áp dụng thành công. |
| Schema hiện tại | Auth7, Catalog11, Customer8, Order7, Notification5;38 migration/64 bảng vật lý. |
| Sao lưu | Năm DB được backup mới, restore kiểm chứng khớp toàn bộ schema/bảng/dòng trước rollout. |
| Bảo toàn dữ liệu | Dữ liệu trên các cột cũ của52 bảng khớp hoàn toàn trước/sau. |
| Kho | Chỉ Kho mặc định;140 biến thể/140 số dư; sai lệch khả dụng/hold và số âm đều0. |
| Toàn vẹn | Các kiểm tra liên kết, reservation, ledger, payment và quota đều không phát hiện sai lệch. |
| HTTP sau triển khai |24 kiểm tra đạt: catalog/nội dung công khai và chặn request quản trị thiếu/sai phiên. |
| Admin | [localhost:5174](http://localhost:5174) kết nối đúng Gateway8080, catalog trả33 sản phẩm. |
| ERD | Sinh từ schema chính sau migration, đồng bộ vào backend `docs/erd`. |

Giữ nguyên NÉORA và luồng mua hàng. Không seed/reset, tạo đơn thử, hoàn tiền,
gửi thông báo thử trong DB chính. Sau rollout, đã cấp OWNER cho tài khoản
đăng ký được người dùng chỉ định trực tiếp.

## OWNER đã thiết lập

Theo chỉ định trực tiếp của người dùng, đã khởi tạo OWNER cho tài khoản đăng ký
được chọn. DB chính hiện có **1 ADMIN/OWNER đang hoạt động** trong tổng2 tài khoản.
Transaction có khóa và kiểm tra đúng tài khoản; tăng phiên bảo mật, thu hồi các
refresh session cũ, ghi audit và xác minh lại sau commit. Không đổi mật khẩu.
Người dùng cho biết không có mật khẩu. Admin đã bổ sung **Quên mật khẩu**:
tự gửi mã cho tài khoản được chọn, đọc email trong Mailpit cục bộ tại
http://localhost:8025, nhập mã và tự chọn mật khẩu mới, rồi đăng nhập admin5174.
Chưa gửi mã hoặc thay mật khẩu thật trong đợt này. Tiến độ kiểm thử tiếp theo
ở [MAIN_ACCEPTANCE_REPORT.md](MAIN_ACCEPTANCE_REPORT.md).
Chưa thử các thao tác ghi nghiệp vụ bằng phiên ADMIN trên DB chính;
các luồng ghi đã được nghiệm thu trên môi trường riêng trong
[báo cáo nghiệm thu](ACCEPTANCE_REPORT.md).

Các tiến trình hiện chạy cục bộ; chưa cấu hình tự khởi động cùng Windows,
hosting/TLS/domain, giám sát hoặc chính sách backup/retention production.

## Bằng chứng cục bộ

Các tệp dưới đây nằm trong `.dart_tool` đã được Git ignore; backup và fixture
có dữ liệu riêng tư, không chia sẻ công khai:

- `.dart_tool/admin-e2e/pre-upgrade-backup-20261223T085246Z`: backup5 DB đã restore đối chiếu.
- `.dart_tool/admin-e2e/backup-20261223T085246Z.log`: kết quả kiểm chứng backup.
- `.dart_tool/admin-e2e/pre-upgrade-jars`: JAR/manifest bản trước nâng cấp.
- `.dart_tool/admin-e2e/main-upgrade.log`: khởi chạy tuần tự, Gateway cuối cùng.
- `.dart_tool/admin-e2e/post-deploy-data-checks.json`: schema,52 bảng bảo toàn, kho và tài khoản.
- `.dart_tool/admin-e2e/post-deploy-http.json`:24 kiểm tra HTTP.
- `.dart_tool/admin-platform-runtime/`: PID/hash, health, schema, Vite và kiểm tra proxy hiện tại.

Đã dừng đúng7 dịch vụ E2E8280–8286, Vite5274 và Redis6391 theo định danh.
Năm DB E2E, Kafka topic/group và log riêng được giữ làm bằng chứng; không chép
fixture vào DB chính. Giả lập đã đóng sau khi cài APK thường và gỡ package E2E.
Chưa nghiệm thu điện thoại thật/iOS/camera/trình chọn ảnh hệ thống ở đợt này.

Không chạy lại script rollout cũ: guard hash của script mô tả bản trước nâng
cấp. Khi triển khai lần sau cần xác minh lại hiện trạng và tạo backup mới.
