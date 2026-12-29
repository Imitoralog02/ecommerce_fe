# Checkout: lỗi mạng, đơn trùng, hết phiên và mở lại app

Đã tái hiện và sửa hai lỗi:

- Checkout nhận401 và refresh bị từ chối phải chuyển tới đăng nhập. Lỗi mạng503
  khi refresh giữ phiên để thử lại, không ép đăng nhập. Giỏ server không bị xóa.
- Khi app bị dừng sau commit, giỏ server có thể đã trống. CartScreen hiện có
  nút **Kiểm tra đơn** cho pending checkout của đúng tài khoản, kể cả giỏ trống.
  Nút chỉ tra cứu, không tạo đơn. Lookup404 phải được abandon fence trên server
  trước khi xóa marker, tránh request muộn tạo đơn trùng.

Source: RemoteCheckoutRepository, CheckoutViewModel, CheckoutScreen, CartScreen
và widget mới checkout_recovery_banner.dart. Giữ nguyên đợt dọn mock/UI đang có.

Kiểm chứng:474 unit/widget tests đạt, analyzer sạch,9 native runner guards đạt,
build APK QA thành công.7 test hồi quy mới tại test/checkout_resilience_test.dart
bao gồm401, refresh503, pending theo owner và ba kết quả fence/late commit.

Target integration_test/checkout_resilience_test.dart chạy trên emulator5554,
package .e2e riêng với PostgreSQL5DB/Redis/Kafka và7 backend fixture. Đã kiểm tra
ngắt trước POST, mất phản hồi sau commit, bấm/gửi đôi cùng key, hết phiên thật,
login lại, và force-stop QA sau commit rồi khôi phục đúng đơn từ giỏ trống.
Mỗi lượt đủ5 đơn; tất cả hủy, tồn trả đủ, COD VOID/thu0, không còn hold/outbox.
Không mock kết quả tạo đơn, Auth, tồn kho hoặc Kafka.

Driver pha đầu bị ngắt có chủ đích sau marker RESTART_READY; chỉ chấp nhận khi
pha khôi phục exit0, UID QA giữ nguyên và backend xác nhận không thêm POST orders.
Không chạy target này bằng runner một pha hoặc flutter test integration_test.
Quy trình tái lập, build source copy, chạy/dừng stack và runner hai pha nằm tại
backend scripts/checkout-qa/README.md. Mỗi lượt cần root/stack fixture mới.

App thường không được cài/chạy/clear/uninstall. Đối chiếu toàn khoảng thử giữ
package/UID/version/install,7 file ngoài secure storage, tài khoản và giỏ thật;
1 refresh tự nhiên đổi secure storage, có phiên kế nhiệm hợp lệ, không mất phiên.
68 bảng ngoài refresh_sessions và7 JVM thật giữ nguyên. File có credential,
APK QA, bản sao app/source và tài nguyên fixture được dọn sau nghiệm thu;
chỉ giữ receipt tổng hợp dưới backend .local-runtime/checkout-resilience.

Đây là lỗi truyền tải HTTP/process death có kiểm soát; không thay cho mạng radio,
load test, payment online, iOS hay production. Email/OTP tiếp tục hoãn.
Không commit/push hay cập nhật app thường trong task này.
