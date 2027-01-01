# Thanh toán thật qua SePay

Frontend khớp Payment/Order ở `D:/app/srcvscode/ecommerce_be`. Khi đặt đơn mới,
app chỉ có COD và **Thanh toán ngân hàng · SePay**; không có lựa chọn sandbox.
Ví NÉORA/xu demo tách biệt, không bị trừ hoặc cộng thưởng trong luồng này.

## Liên kết ngân hàng và mở ứng dụng ngân hàng

Người dùng đã chọn triển khai thanh toán qua SePay trước, chưa liên kết tài
khoản người mua. Backend hiện chưa có API xác thực/liên kết tài khoản khách hàng
và dự án chưa có SDK/hợp đồng ngân hàng cho chức năng đó. Màn phương thức thanh
toán nói rõ chưa hỗ trợ lưu liên kết; không có nhập mật khẩu, OTP, số thẻ/CVV
hoặc trạng thái “đã liên kết” giả.

App mở `checkoutUrl` của backend bằng trình duyệt ngoài. Backend đưa số tiền,
mã hóa đơn và mô tả lấy từ đơn vào form SePay. Khách chọn phương thức ngân hàng
được merchant hỗ trợ trên SePay, thực hiện theo hướng dẫn chuyển khoản/QR rồi
xác nhận tại ngân hàng. Không lấy ID đơn tự chế làm nội dung chuyển khoản và
không dựng deeplink từ số tài khoản nhận tiền chưa được server xác nhận.

Khả năng mở app ngân hàng và điền sẵn thông tin phụ thuộc tích hợp SePay/ngân
hàng. Bản này **không triển khai deeplink ngân hàng trực tiếp** và không cam kết
tự điền ở mọi ngân hàng. Để thêm app-call-app và liên kết thật, cần API/SDK được
cấp cho merchant: luồng consent/xác thực, callback kiểm chứng phía server,
trạng thái liên kết theo chủ tài khoản và payload chuyển khoản đúng giao dịch.
Không thay việc xác thực đó bằng lưu lựa chọn ngân hàng trên máy.

## Hợp đồng API

| API | Frontend |
| --- | --- |
| `GET /payments/methods` | Công khai. Production chỉ khả dụng khi `sepay=true`, `sepaySandbox=false`, `sepayEnvironment=production`. Thiếu trường, cấu hình chưa bật, sandbox hoặc mâu thuẫn môi trường không bật thanh toán thật. |
| `POST /orders/quote` | Báo giá server cho đúng cart IDs, giữ fingerprint và revision. |
| `POST /orders` | `paymentType=SEPAY`, địa chỉ, quoteFingerprint, cartItemIds/expectedCartItems và key đặt đơn hiện có. Không gửi giá app tự tính để thu tiền. |
| `GET /orders/{id}` | Đọc total, createdAt, paymentType, inventoryState/status. Chờ PENDING/RESERVED. |
| `POST /payments/orders/{id}/checkout` | JWT + UUID Idempotency-Key, body rỗng; backend lấy tiền từ đơn. Trả attemptId/invoice/checkoutUrl/expiresAt. |
| `GET /payments/orders/{id}` | JWT; kiểm tra đúng orderId, đọc attempts/refunds theo schema snake_case. |
| `PATCH /orders/{id}/cancel` | Giữ cơ chế hủy đơn hiện có; tiền đến trễ/hủy sau thu tiền cần rà soát hoàn tiền. |

Các đường dẫn tương đối dưới `/api/v1`. `SEPAY_SANDBOX` cũ vẫn được nhận diện
là đơn online để xem lịch sử, không bị hiển thị thành COD hay đổi thành giao
dịch thật. App không mở thanh toán mới trên đơn sandbox cũ.

## Trạng thái và dữ liệu

- Đọc lại readiness trước khi đặt đơn và trước mỗi lần mở checkout. Khi chưa
  khả dụng có nút kiểm tra lại; COD tiếp tục hoạt động.
- UUID checkout lưu theo owner/order trước POST, giữ nguyên khi lỗi mạng, lỗi
  mở trình duyệt hoặc khởi động lại. Không lưu merchant key/checkout URL ở store.
- Chặn bấm lặp và phản hồi muộn sau logout/chuyển tài khoản bằng owner,
  sessionVersion và generation fences.
- Chỉ mở URL HTTPS checkout-token64hex đúng đường dẫn backend; không gắn JWT
  vào URL, không tự mở lại khi app resume.
- Deadline15phút từ createdAt. Giữ hàng/đơn hết hạn/hủy/chưa sẵn sàng không mở
  thanh toán. Đơn online chưa trả tiền giữ giỏ; backend dọn sau khi xác nhận.
- Màn thanh toán poll5giây khi foreground và kiểm tra khi quay lại app. Chỉ
  server xác nhận thành công; redirect success/đóng trình duyệt không phải bằng
  chứng đã trả tiền. Giao dịch thành công phải đúng total/VND của đơn.
- REFUNDED khác REVIEW_REQUIRED. Không tự ghi nhận đã hoàn tiền hoặc chuyển tiền.

## Cấu hình và phạm vi nghiệm thu

Backend dùng `SEPAY_ENABLED`, `SEPAY_ENVIRONMENT=production`,
`SEPAY_PRODUCTION_MERCHANT_ID`, `SEPAY_PRODUCTION_SECRET_KEY`,
`SEPAY_PRODUCTION_IPN_SECRET`, `SEPAY_PUBLIC_BASE_URL`. Chỉ server giữ khóa.
Hướng dẫn backend: `docs/inventory-payment.md`; không sửa snapshot runtime cũ
hay restart dịch vụ từ frontend khi chưa xác minh tiến trình/triển khai.

Lần kiểm tra trước khi cấu hình backend: Gateway trả
`{"cod":true,"sepay":false,"sepaySandbox":false,"sepayEnvironment":"production"}`.
Khi đó lựa chọn ngân hàng bị khóa đúng readiness. Sau yêu cầu cấu hình backend,
đã sửa duy nhất khóa IPN Production bị trùng sandbox và nạp lại đúng Payment:
Payment/Gateway local/public đều trả `sepay=true`, `sepaySandbox=false`,
`sepayEnvironment=production`, `cod=true`. Khóa khác/dữ liệu/app/ví xu giữ nguyên.
Vẫn cần lưu cùng `SEPAY_PRODUCTION_IPN_SECRET` mới vào IPN trên SePay LIVE với
Auth Type `SECRET_KEY`. Chưa thực hiện hoặc xác nhận bước portal này, chưa có
giao dịch tiền thật. Probe key đúng + payload rỗng trả400 chỉ chứng minh xác thực
endpoint, không chứng minh đã nhận IPN thanh toán từ SePay.

Kiểm thử HTTP/browser giả lập bao phủ Production payload/readiness, sandbox cũ,
idempotency, deadline, giữ hàng, tiền/VND, hoàn tiền, resume và account fences.
Không dùng kết quả giả lập để tuyên bố merchant đã thu tiền thật hoặc deeplink
đã hoạt động trên app ngân hàng. Nghiệm thu thật cần thiết bị có ngân hàng,
merchant đã bật và khách tự xác nhận giao dịch với số tiền đã đồng ý; đối chiếu
SePay CAPTURED/APPROVED, Payment SUCCEEDED, Order CONFIRMED và log IPN riêng.

Kết quả lượt này:29 kiểm thử mục tiêu, toàn bộ504 unit/widget tests, phân tích
mã và APK devDebug android-x64 đều đạt. Đã cài cập nhật bằng install-r lên
emulator-5554 với cùng chữ ký/UID; dữ liệu nguyên vẹn trước mở app, cùng tài
khoản được khôi phục và cả3 bộ dữ liệu ví/xu giữ nguyên sau mở app. Đây là bản
dev kết nối Gateway local, không phải bản release ký để phát hành lên store.

Nguồn chính thức:

- [Form checkout SePay](https://developer.sepay.vn/vi/cong-thanh-toan/API/don-hang/form-thanh-toan)
- [Luồng thanh toán SePay](https://developer.sepay.vn/vi/cong-thanh-toan/luong-thanh-toan)
- [IPN](https://developer.sepay.vn/vi/cong-thanh-toan/IPN)
- [Bank deeplinks VietQR](https://www.vietqr.io/deeplink) (tham khảo khả năng ngân hàng; chưa tích hợp)
