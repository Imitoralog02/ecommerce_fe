# Nghiệm thu frontend bằng app QA riêng

Target: `integration_test/frontend_release_acceptance_test.dart`.
Chạy bằng PowerShell 7 qua `tools/run-android-integration.ps1`, không dùng
`flutter test integration_test/...` trực tiếp trên emulator đang giữ app thường.

## Phạm vi

- Guest đọc catalog thật; mua hàng yêu cầu đăng nhập QA.
- Thêm đúng biến thể, đổi số lượng đồng bộ API; chọn riêng dòng mua.
- Quote, phí giao hàng, coupon không hợp lệ, giá và fingerprint khớp backend.
- Bấm đặt hai lần chỉ tạo một đơn COD; hủy trên app, payment VOID, thu tiền 0,
  trả đủ tồn và giữ nguyên dòng giỏ chưa mua. Tái sử dụng bài post-P1 đã có.
- Khởi tạo app QA lần hai khôi phục phiên từ secure storage của chính app QA.
- Sáu tab giữ đúng danh tính; bản nháp chat không mất khi đổi tab.
- Chatbot gọi backend thật: ghi nhận câu trả lời thật hoặc lỗi rõ ràng, không
  dựng câu trả lời mẫu; thử lại không nhân đôi tin nhắn, hội thoại mới xóa nháp.
- Kích hoạt ví demo nhận 100.000đ một lần; điểm danh 100 xu một lần/ngày;
  kiểm tra lưu theo tài khoản trên thiết bị và mở kho voucher API.
- Đăng xuất QA thu hồi đúng phiên QA, xóa nháp/lịch sử chat và đổi dữ liệu ví
  sang guest; thao tác riêng tư lại yêu cầu đăng nhập.

Ví/xu vẫn là demo local, không dùng trả tiền đơn thật. Lỗi/503 của nhà cung cấp
AI không được coi là đã nghiệm thu trả lời Gemini thật. Unit/widget tests dùng
mock không thay cho bước live này.

## Điều kiện trước khi chạy

Bảy service dev và emulator phải sẵn sàng, app thường đang cài/debuggable;
package QA `.e2e` chưa tồn tại. Xác minh tài khoản fixture là CUSTOMER được
đánh dấu QA tại Auth/Order/Customer, không dùng OWNER hoặc tài khoản người dùng.
Bài checkout dùng fixture đã được nghiệm thu `d620443f367f`, hai sản phẩm
`prod_catalog_163`/`prod_catalog_164`; cần tồn khả dụng, địa chỉ QA có sẵn và
không có hai sản phẩm này trong giỏ QA trước chạy. Không tự xóa giỏ cũ để ép test.
Tạo backup đã kiểm chứng, lưu baseline giỏ/đơn/địa chỉ/wishlist/tồn trước test.

File defines riêng, nằm trong thư mục Git ignore, chứa cấu hình dưới đây cùng
`E2E_BUYER_EMAIL`/`E2E_BUYER_PASSWORD` của fixture QA đã xác minh. Không đưa
password vào lệnh, source, log công khai hoặc artifact GitHub:

```json
{
  "APP_ENV": "dev",
  "API_BASE_URL": "http://10.0.2.2:8080/api/v1",
  "E2E_MAIN_ACCEPTANCE": true,
  "E2E_FRONTEND_ACCEPTANCE": true,
  "E2E_RUN_ID": "d620443f367f",
  "E2E_PRODUCT_ID": "prod_catalog_163",
  "E2E_OTHER_PRODUCT_ID": "prod_catalog_164",
  "E2E_CHATBOT_LIVE": false
}
```

Bật `E2E_CHATBOT_LIVE` khi preflight live đã đạt và yêu cầu native phải nhận
được trả lời thật. Khi false, bài test vẫn chấp nhận câu trả lời thật nếu API
phục hồi; nếu lỗi thì xác minh UI lỗi/retry và ghi rõ giới hạn nghiệm thu.

```powershell
pwsh -NoProfile -File tools/run-android-integration.ps1 `
  -Device emulator-5554 `
  -Target integration_test/frontend_release_acceptance_test.dart `
  -DefinesFile .dart_tool/your-approved-fixture.private.json
```

Nên dùng bản sao nguồn khi build để giữ cache/APK của checkout đang làm việc.
Runner kiểm tra binary QA, pin SHA, backup/đối chiếu app thường và chỉ gỡ đúng
package QA. Bằng chứng có credentials/backup app nằm trong `.dart_tool`, không
upload lên CI. Không phục hồi token cũ để che refresh tự nhiên hoặc sai lệch.

Sau chạy, đối chiếu độc lập API: chỉ đơn QA mới ở trạng thái CANCELLED, COD VOID,
thu 0, tồn trả đủ; giỏ cũ giữ ID/quantity/revision; đơn cũ, địa chỉ, wishlist và
đơn kinh doanh không đổi. Giữ đơn QA/audit theo phân loại, dọn app/file thử.
CI GitHub vẫn chạy unit/widget, runner guards và build; không tự chạy bài native
có ghi nghiệp vụ này. Kết quả native và CI phải gắn với đúng commit được nghiệm thu.

## Kết quả nghiệm thu 29/12/2026 UTC

Bản nền `efd1f23` đã chứa UI/cart/ví/chatbot trên nhánh dev. Lượt này bổ sung
bài nghiệm thu và tài liệu; không thay mã ứng dụng hoặc cài lại app thường.

| Kiểm tra | Kết quả |
| --- | --- |
| Dependency theo lockfile, format và analyze | Đạt |
| Unit/widget tests | 464 đạt |
| Native runner guards | 9 đạt |
| APK devDebug | Build thành công trên bản sao nguồn |
| Native emulator API35, package `.e2e` | 2 bài widget native đạt, exit0 |
| Checkout thật | Guest/login, biến thể/số lượng, chọn dòng, quote/phí/coupon, đặt hai lần chỉ một đơn, hủy COD và hoàn tồn đều đạt |
| UI còn lại | Sáu tab, bản nháp chat, hội thoại mới, ví100.000đ demo,100xu/ngày, lưu theo owner, voucher API và logout/gate đạt |
| Gemini | Native nhận câu trả lời thật qua backend; preflight trước đó từng503 rồi phục hồi |
| App thường | Cùng package/UID/version/thời điểm cài;8 file bền, chỉ secure storage tự refresh hợp lệ trong toàn khoảng thử |
| Dữ liệu backend | Tài khoản/phiên cũ,15 giỏ khác và đơn kinh doanh giữ nguyên; giỏ/địa chỉ/wishlist và6 đơn QA cũ giữ nguyên |

Trong các lượt ổn định harness có6 đơn QA mới, mỗi lượt bấm đôi tạo đúng1 đơn.
Tất cả CANCELLED/inventory RELEASED/COD VOID, thu0 và trả đủ tồn; giữ chứng từ/
audit QA, không xóa lịch sử để che kiểm thử. Không dùng tiền ví demo trả đơn.

Các lỗi tìm thấy trong lượt này thuộc harness: bootstrap phải chờ gate bất đồng
bộ trước khi chọn onboarding/Home, cần tạo lại Navigator và không giữ handle
semantics đến cuối test. Giữ đủ assert nghiệp vụ; không bỏ qua lỗi để đạt exit0.
Native lỗi/retry của AI là nhánh có điều kiện; lỗi provider không được biến
thành câu trả lời giả. Unit/widget tests vẫn kiểm tra error/retry có kiểm soát.

Mỗi native run đều xác minh app thường và APK artifact không đổi, chỉ gỡ package
QA. Toàn khoảng thử có1 refresh phiên tự nhiên, có successor hợp lệ và không
thu hồi phiên cũ đang dùng. Không khôi phục đè token. Backup thật được giữ;
source/APK/defines/backup app dùng thử được dọn, chỉ giữ receipt gọn trong backend
ignored `.local-runtime/frontend-acceptance/<UUID>` (pointer `current.txt`).

CI GitHub của commit xuất bản được xác nhận riêng theo SHA; receipt cuối trong
thư mục trên và run của đúng commit trong Actions là bằng chứng hosted. Không
coi native trên emulator là job tự động chạy trong GitHub-hosted runner.
