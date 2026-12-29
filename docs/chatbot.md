# Chatbot NÉORA dùng Google Gemini

Tab **Chatbot** nằm trên thanh menu dưới, giữa Khám phá và Thông báo. Người dùng
có thể hỏi về NÉORA khi chưa đăng nhập. Nút dẫn tới đơn hàng, ví/xu, voucher,
đổi trả hoặc tài khoản vẫn kiểm tra đăng nhập theo luồng hiện có.

## Hoạt động

- Câu hỏi gợi ý về sản phẩm, size, giao hàng, voucher, ví và xu.
- Hội thoại có ngữ cảnh: gửi tối đa 9 lượt gần nhất tới backend, mỗi câu hỏi tối
  đa 1000 ký tự. App giữ tối đa 80 tin trong bộ nhớ, không lưu lịch sử vào ổ đĩa.
- Giữ nội dung khi chuyển tab. “Hội thoại mới” và thay đổi tài khoản xóa nội dung
  hiện tại; phản hồi cũ đến muộn không thể ghi vào hội thoại mới/tài khoản khác.
- Hiển thị trạng thái đang trả lời, lỗi kết nối và thử lại không nhân đôi câu hỏi.
- Phản hồi có thể kèm nút mở một màn hình được cho phép. Chatbot không tự đặt,
  hủy đơn, hoàn tiền, kích hoạt ví hoặc gửi ticket thay người dùng.

## Kết nối backend

Flutter gọi `POST /api/v1/chatbot/messages` qua API Gateway đã cấu hình trong
`APP_ENV` / `API_BASE_URL`; app không chứa khóa Gemini và không gọi Google trực
tiếp. API chatbot là công khai và không gửi access/refresh token cho Gemini.
Backend giới hạn lượt gọi theo địa chỉ đã xác minh và ngân sách yêu cầu mỗi ngày.

```json
{"messages":[{"role":"user","text":"Điểm danh được bao nhiêu xu?"}]}
```

```json
{"answer":"Bạn nhận 100 xu/ngày, tương đương 100đ demo.","actions":["COINS"]}
```

Backend dùng kiến thức NÉORA đã rà soát và một phần catalog công khai có giới
hạn; không tự gửi đơn, địa chỉ, hồ sơ, ảnh riêng tư hay token của người dùng tới
Gemini. Tin nhắn người dùng nhập và các câu trả lời gần nhất được gửi tới Google;
thông báo cạnh ô nhập nhắc người dùng không gửi mật khẩu hoặc OTP. Câu trả lời
AI có thể sai; giá, điều kiện voucher và thông tin trên màn checkout/đơn hàng
vẫn là căn cứ xác nhận.

## Cấu hình Gemini trên server

Trong repo backend `ecommerce_be`, đặt qua môi trường của Customer service:

```dotenv
NEORA_CHATBOT_ENABLED=true
GEMINI_API_KEY=your-private-key
GEMINI_MODEL=gemini-3.1-flash-lite
NEORA_CHATBOT_REQUESTS_PER_MINUTE=12
NEORA_CHATBOT_DAILY_LIMIT=100
```

Tạo khóa tại [Google AI Studio](https://aistudio.google.com/apikey), giữ khóa trên
server. Model có thể đổi sang model được cấp cho project. Xem tài liệu
[Gemini generateContent](https://aistudio.google.com/api-reference/generate-content/generate-content)
và [model trong ví dụ](https://aistudio.google.com/docs/models/gemini-3.1-flash-lite).
Hướng dẫn backend chi tiết nằm tại `docs/neora-chatbot.md` trong repo backend.

Cần chạy cả Gateway và Customer với code mới. Gradle `bootRun` dev có thể đọc
`.env`; JVM `java -jar` cần được cấp biến môi trường qua launcher. Khi đổi `.env`,
khởi động lại Customer để nạp cấu hình mới. Nếu dùng bộ quản lý dev, môi trường
là snapshot cố định: sửa `.env` không tự cập nhật cấu hình
process và không được sửa snapshot thủ công để bỏ qua guard. Cập nhật cấu hình
qua quy trình vận hành đã kiểm tra tương thích phiên/secret trước khi rollout.
Không đổi JWT/internal secret hay reset dữ liệu để bật chatbot.

Khi chưa bật hoặc thiếu khóa, server trả 503 / CHATBOT_NOT_CONFIGURED, app báo
AI chưa sẵn sàng và có nút Trợ giúp. Không thay bằng câu trả lời giả. Khi hết
giới hạn, server trả 429 và Retry-After. Mã lỗi provider được ẩn, không đưa khóa
hay nội dung phản hồi lỗi của Google ra client.

## Kiểm tra

```powershell
flutter test test/neora_chatbot_test.dart
```

Tests dùng HTTP/repository giả lập cho request/response, giới hạn độ dài, thử lại,
phản hồi đến muộn, đổi tài khoản, điều hướng riêng tư, bàn phím và cỡ chữ lớn.
Đặt `--dart-define=EXPORT_PREVIEWS=true` để xuất ảnh
`build/editorial-previews/neora_chatbot.png`.
Các test mô phỏng không chứng minh Gemini thật hoặc backend đang chạy đã được
cập nhật; nghiệm thu live cần khóa và runtime được cấu hình đúng.

Kiểm tra live ngày 29/12/2026 đã đạt qua Gateway: câu hỏi điểm danh, kích hoạt ví
và câu hỏi nối tiếp về rút tiền; đầu vào quá dài trả 400. Runtime hiện chạy bằng
`bootRun`, Customer đã nạp `gemini-3.1-flash-lite`. Model `gemini-helium` trước đó
trả 503 do Google báo quá tải. Khi Google trả 429 hoặc 503, backend báo AI đang
bận cùng `Retry-After: 30`, không tự gửi lại yêu cầu.
