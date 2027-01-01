# Trạng thái frontend và API NÉORA

Cập nhật thanh toán online: đã nối SePay Production, gửi `SEPAY` theo Payment/
Order API; readiness, checkout idempotent, trình duyệt ngoài, trạng thái/resume
và lịch sử đơn online. Không tạo sandbox mới, lịch sử thử nghiệm vẫn giữ.
Runtime local/public: sepay=true/sandbox=false/environment=production sau khi sửa
khóa IPN; còn đồng bộ khóa trên SePay LIVE, chưa nghiệm thu thu tiền thật. Chưa có liên kết tài khoản người mua
hoặc deeplink ngân hàng trực tiếp. Xem [hướng dẫn](docs/online-payment.md).

## Nghiệm thu hiện tại — 29/12/2026 UTC

464 unit/widget tests,9 native-runner guards, format/analyze và APK debug đạt.
Bài native frontend mới đạt trên app QA `.e2e`: checkout/COD/hủy/hoàn tồn,6 tab,
Gemini live, ví/xu demo theo owner, voucher và logout/khôi phục phiên QA.
App thường được giữ nguyên bản cài và dữ liệu; chỉ token tự refresh hợp lệ.
Các lỗi runner/mất dữ liệu được mô tả dưới đây là sự cố lịch sử đã sửa,
không phải tình trạng của lần nghiệm thu này. Xem [báo cáo và cách chạy](docs/frontend-acceptance.md).

Đối chiếu mã frontend và controller/hợp đồng backend ngày 22/12/2026. Đây là
kiểm tra phần đã nối trong mã, không phải đợt kiểm thử lại API production.

Giao diện và luồng mua hàng COD đã có ở mức MVP. Toàn bộ tính năng của một app
thương mại đầy đủ vẫn chưa hoàn thiện; còn những phần mock/local bên dưới.

## Cập nhật checkout native sau P1

Luồng checkout QA và hủy trên Android đã đạt sau hai sửa lỗi: chặn thông báo
thất bại giả khi đặt liên tiếp và hiện hủy CONFIRMED theo trạng thái backend.
430 Flutter tests/analyze/build đạt; tổng429.000, chỉ một đơn, giữ giỏ chưa mua,
COD VOID và trả tồn đã kiểm chứng. Backend records cũ nguyên vẹn. Flutter
runner đã gỡ nhầm app thường khi cleanup; đã cài APK mới, cần đăng nhập lại và
local preferences/history cũ không phục hồi được. Xem MAIN_ACCEPTANCE_REPORT.md
và backend docs/post-p1-checkout.md. Các số test/thiết bị phía dưới là lịch sử.

## Cập nhật P1 ngày 25/12/2026

Năm mục P1 đã sửa và triển khai local: reset thu hồi access/refresh cũ, đăng ký
nguyên tử, Home công khai không chờ phiên và không thay bằng hàng mẫu, lịch sử
lưu snapshot thật trên thiết bị, báo cáo mặc định loại tài khoản QA chuyên biệt.
Flutter426 tests/analyze/debug APK đạt; Admin105 tests/TS/lint/build đạt;
Auth36+Order65+Customer62=163 tests không skip. Đây là số suite đã chạy cho P1,
không phải tổng số mọi module backend. App thường đã cập nhật giữ dữ liệu trên
emulator API35 và Home hiển thị; chưa chạy lại full native checkout sau P1.
Bốn nhóm admin trước đó đã nghiệm thu; xem PROJECT_CONTEXT.md và backend
docs/p1-fixes.md. Các đoạn kiểm chứng cũ bên dưới là lịch sử theo từng đợt.

## Đã nối API trong bản app chạy từ main.dart

| Chức năng | Phạm vi |
| --- | --- |
| Tài khoản | Đăng ký, đăng nhập, refresh/khôi phục phiên, đăng xuất. |
| Quên mật khẩu | Request email và confirm mã/mật khẩu mới; dev dùng Mailpit, triển khai thật cần SMTP phù hợp. |
| Catalog | Danh sách, nổi bật, chi tiết, danh mục và tồn kho. Ảnh catalog công khai và gallery theo thứ tự từ /products/{id}/images; hỗ trợ ảnh asset và HTTP(S). |
| Nội dung cửa hàng | Banner có lịch/đích từ /storefront/banners và thông tin liên hệ từ /storefront/config; giữ thương hiệu NÉORA. |
| Tìm kiếm | /products?keyword=...&category=...; debounce 300 ms, đọc đủ trang, bỏ qua kết quả cũ khi đổi từ khóa. Giá/màu/size/sắp xếp tiếp tục lọc trên tập kết quả server. |
| Flash sale | Chiến dịch, sản phẩm, giá và lượt còn lại từ backend ở chế độ API. |
| Giỏ hàng | Đọc/thêm/sửa/xóa theo tài khoản; mua các dòng được chọn; xóa hết qua DELETE /cart. |
| Địa chỉ/yêu thích | Đọc/ghi theo tài khoản; xóa hết yêu thích qua DELETE /wishlist. |
| Checkout COD | Báo giá server, mã ưu đãi hợp lệ, tạo đơn, tra cứu yêu cầu và hủy đơn. |
| Đơn hàng | Danh sách, chi tiết, tổng tiền, trạng thái, phương thức COD, mã vận đơn/ETA nếu có. |
| Nhật ký trạng thái đơn | GET /orders/{id}/events; từng sự kiện theo sequence, trạng thái trước/sau, thời gian và bên cập nhật trong chi tiết/theo dõi đơn. |
| Biên nhận COD | GET /orders/{id}/payment trong chi tiết đơn: số tiền phải thu/đã thu, trạng thái, tham chiếu, người xác nhận và thời điểm thu. Phân biệt dữ liệu cũ chưa xác minh. |
| Thông báo trong app | Danh sách, đánh dấu đọc và thông báo do quản trị gửi vào inbox. Chạm thông báo quản trị để xem đầy đủ nội dung; chưa phải push điện thoại. |
| Ticket hỗ trợ | Trung tâm trợ giúp mở danh sách/tạo yêu cầu, hội thoại, trả lời và ảnh minh chứng riêng tư; /support/tickets. Có kiểm tra phiên, UUID gửi lại và phân trang. |
| Hồ sơ | Đọc hồ sơ, cập nhật tên/số điện thoại. Ngày sinh/giới tính chưa đồng bộ server. |
| Mã ưu đãi | GET /promotions và kiểm tra/áp dụng qua /orders/quote. Ví chế độ API đọc mã thay cho ví xu demo. |
| Ảnh cá nhân | Camera/thư viện thật; POST/GET /media/images, GET/DELETE /media/images/{id}. Kho “Ảnh của tôi” ở Tài khoản, chỉ chủ tài khoản xem/xóa. JPEG/PNG tối đa 8 MB, chuẩn hóa JPEG và lưu PostgreSQL Customer service. |
| Đánh giá | Đọc công khai, thống kê thật, phân trang/lọc; gửi từ đúng biến thể của đơn đã giao và thuộc tài khoản. Bình chọn hữu ích, xóa đánh giá của mình; thưởng xu chưa tích hợp. |
| Ảnh đánh giá | Cần đồng ý công khai; sao chép tối đa 5 ảnh của chủ bài sang ID công khai mới. Ảnh gốc vẫn riêng tư; xóa đánh giá gỡ ảnh công khai. Số đo chỉ chia sẻ nếu được chọn. |
| Đổi trả | Kiểm tra đơn đã giao/thời hạn 30 ngày từ sự kiện giao; chọn đúng phân loại, số lượng và size đổi từ Catalog. Gửi API có mã chống trùng, lịch sử/phân trang, chi tiết tiến độ và hủy khi chờ duyệt. |
| Minh chứng đổi trả | Tối đa 5 ảnh thật, sao chép riêng tư theo hồ sơ; chỉ chủ yêu cầu và quản trị viên xử lý xem được. Xóa ảnh gốc không xóa minh chứng đã gửi. |

Điểm nối runtime: [main.dart](lib/main.dart) và
[remote_repositories.dart](lib/core/network/remote_repositories.dart).
Provider mặc định/mock phục vụ test và preview vẫn tồn tại; main.dart ghi đè các
repository của luồng COD bằng Remote repositories.

## Còn mock/local hoặc thiếu tích hợp

| Phần | Hiện trạng |
| --- | --- |
| Thực hiện hoàn tiền/đổi hàng | Yêu cầu và tiến độ đã có API; trang ecommerce_admin đã nối xử lý, ảnh minh chứng và ghi nhận vận đơn/giao dịch đã thực hiện. Chưa tự chuyển tiền, thu hồi/gửi hàng hay điều chỉnh tồn kho. |
| Chat/stylist | Tab Chatbot gọi POST /chatbot/messages qua backend Google Gemini và đã nghiệm thu live. Hội thoại trong bộ nhớ, có ngữ cảnh và nút điều hướng; không tự sửa tài khoản/đơn. Stylist mẫu cũ vẫn mô phỏng; ticket nhân viên giữ API riêng. Xem docs/chatbot.md cho cấu hình và giới hạn. |
| Thanh toán điện tử | Đã nối SePay Production theo readiness của Payment service, gửi SEPAY, checkout UUID idempotent và trạng thái attempts/refunds. Backend đã bật Production, còn đồng bộ IPN key trên portal LIVE; COD vẫn dùng được. Chưa nghiệm thu thu tiền thật, liên kết tài khoản người mua, deeplink ngân hàng trực tiếp hoặc Apple Pay/MoMo/ZaloPay. Không có form thẻ/liên kết ví giả. |
| Ví xu/hội viên/điểm danh/quà | Profile → Tiện ích: kích hoạt ví nhận 100.000đ demo một lần, điểm danh 100 xu/ngày (tương đương 100đ demo). Số dư/lịch sử lưu riêng theo tài khoản trên thiết bị; chưa có loyalty/wallet API, thanh toán/rút/chuyển tiền. Kho voucher vẫn đọc mã ưu đãi API. |
| Tìm kiếm ảnh | So khớp asset mẫu; chưa có nhận diện ảnh. |
| Push/cài đặt thông báo | Chưa có token thiết bị/FCM/APNs; công tắc lưu trên máy. |
| Tài khoản nâng cao | Sinh trắc học, 2FA, đổi mật khẩu từ Cài đặt và xóa tài khoản chưa có luồng/API hoạt động thật. Quên mật khẩu qua email đã có API riêng. |
| Giao vận | Đọc trạng thái/mã vận đơn/ETA backend; chưa nối hãng giao hàng, webhook hay vị trí thực tế. |
| Lookbook/nội dung | Banner/editorial cố định; ghép outfit bằng quy tắc local trên catalog. Profile mở “Gợi ý phối đồ”, không còn số outfit đã lưu giả. Chưa có chức năng lưu/quản lý outfit riêng. |
| Gợi ý tìm kiếm | Chưa có API xu hướng; đã bỏ từ khóa xu hướng giả. Lịch sử mới bắt đầu rỗng và chỉ ghi từ người dùng nhập, lưu trên máy; chuyển dữ liệu cũ chỉ dọn cụm mặc định nhận diện được. Tìm chữ/danh mục đã gọi API thật; backend tìm trong tên và thương hiệu. |

Lịch sử tìm kiếm, sản phẩm đã xem, ngôn ngữ và onboarding lưu trên thiết bị.
Đã xóa17 widget cũ không còn tham chiếu, chuyển4 repository demo chỉ dùng trong
test sang `test/support/repositories` và bỏ metadata cache48.5MB giả không có UI
sử dụng. Ví NÉORA/xu và các fixture còn được test sử dụng vẫn giữ. Chi tiết ở
[báo cáo cleanup](docs/mock-data-audit.md).
Sản phẩm đã xem lưu tối đa50 snapshot thật, không seed; khởi động kiểm tra lại
catalog, gỡ hàng ẩn/xóa; mất mạng giữ snapshot có báo lỗi. Clear không bị
response muộn phục hồi; không đồng bộ nhiều thiết bị/tài khoản qua server.
Các mục này có thể giữ local cho MVP; cần API nếu muốn đồng bộ nhiều thiết bị.
Màn offline có mô phỏng, chưa là hệ thống theo dõi kết nối mạng thật.

## API backend không thuộc giao diện khách hàng

Các endpoint của luồng mua hàng, đánh giá, đổi trả và hỗ trợ đã có điểm gọi từ
frontend. Telemetry click banner chưa được bật. Endpoint quản trị sản phẩm, biến thể/tồn kho, lịch sử
kho, flash sale, mã ưu đãi và đơn hàng nằm dưới `/admin/...`; cập nhật fulfillment
cũng yêu cầu quyền ADMIN. Các API `/internal/...` dùng giữa service. Chúng cần
giao diện quản trị riêng, không đưa thao tác quản trị vào app mua hàng.

## Dữ liệu và phạm vi phát hành

- Catalog gốc trên backend vẫn có dữ liệu demo/seed và ảnh assets, gồm ảnh minh
  họa AI. Trang quản trị đã có upload công khai, gallery và thay ảnh thật; không
  tự thay toàn bộ ảnh seed hay sử dụng ảnh riêng tư của người mua làm catalog.
  Trang chủ dùng API công khai không Bearer, không chờ refresh phiên; lỗi
  hiện retry hoặc giữ dữ liệu thật của lần tải thành công trước đó. Cửa hàng ở chế độ API
  hiển thị lỗi/thử lại khi tìm kiếm lỗi, không thay kết quả bằng catalog mẫu.
- Một số tính năng chưa hỗ trợ đã bị ẩn/khóa khi dùng API; vẫn cần chốt phạm vi
  demo/local và nội dung tĩnh trước phát hành.
- Tiếng Anh chưa phủ hết chuỗi hardcode. Cần xác minh thêm trên thiết bị thật,
  bàn phím hệ thống, trình đọc màn hình và cấu hình triển khai/HTTPS/SMTP/khóa ký.
- Tích hợp nhật ký/COD có loading, lỗi và nút tải lại riêng từng phần; không thay
  dữ liệu lỗi bằng sự kiện hay biên nhận mẫu. Làm mới khi dữ liệu đơn/phiên đổi;
  không suy ra đã thu tiền từ trạng thái đã giao hàng.
- Bộ kiểm thử hiện tại được ghi ở PROJECT_CONTEXT.md; toàn bộ app, React admin và
  backend đều có kiểm thử riêng. Các ca backend dùng PostgreSQL database tạm,
  không bỏ qua; có kiểm tra quyền/phiên, ảnh catalog, ticket, kiểm duyệt, gửi
  thông báo đồng thời và báo cáo COD. Đánh giá mới
  được kiểm tra đơn/biến thể, ảnh thuộc chủ bài, rollback xuất bản, gửi trùng,
  bình chọn đồng thời, phân trang/thống kê, đồng ý công khai ảnh và không cộng
  xu demo. Gateway local đã kiểm tra GET công khai 200, ghi chưa đăng nhập 401,
  đơn không thuộc tài khoản 404, rating sai/thiếu đồng ý ảnh 400. Không tạo hay
  chuyển đơn thật sang đã giao; ca gửi thành công dùng Order client giả lập và
  PostgreSQL tạm. Đổi trả có kiểm thử quyền ảnh, rollback, số lượng/gửi trùng đồng thời,
  thời hạn giao hàng, size Catalog, trạng thái, hủy và giới hạn ghi nhận hoàn tiền.
  Gateway local kiểm tra quyền/đầu vào đổi trả với tài khoản test riêng; không đổi
  trạng thái đơn thật hay thực hiện giao dịch hoàn tiền. Giả lập Android hiện không kết nối nên chưa cài APK mới;
  bản upload ảnh trước đó đã kiểm tra mở/hủy thư viện hệ thống trên API 35.
  Phân tích tĩnh
  không có lỗi. Kiểm thử upload–đọc–xóa qua Gateway local đạt: JPEG thật 201,
  tài khoản khác 404, chưa đăng nhập 401, ảnh giả 415, quá 8 MB trả 413. Hai tài
  khoản kiểm thử và ảnh đã được dọn riêng; không xóa dữ liệu người dùng hiện có.
  Android giả lập API 35 đã cài APK, mở kho ảnh và thư viện hệ thống rồi hủy chọn
  thành công, không upload ảnh cá nhân. Chụp ảnh/thiết bị thật/iOS chưa kiểm tra;
  chọn file và lỗi quyền đã kiểm tra qua fake picker. Đã đọc API catalog local: 33 sản phẩm, 8 danh mục,
  8 sản phẩm nổi bật; keyword “áo” trả 3 kết quả, danh mục Giày trả 6 đúng nhóm.
  Các thao tác xóa hết và nhật ký/COD được kiểm tra bằng HTTP giả lập; chưa tạo
  giao dịch, thu COD hoặc xóa dữ liệu tài khoản thật để kiểm thử.
  APK hiện là bản debug để thử nghiệm.

Trang quản trị ecommerce_admin đã nối đổi trả, ảnh riêng tư, COD, ghi chú đơn,
sản phẩm/biến thể/kho, sửa/lưu trữ ưu đãi, danh mục độc lập, upload/gallery ảnh,
khách hàng đăng ký, nhân viên/quyền/thu hồi phiên, banner/cấu hình, kiểm duyệt/trả
lời đánh giá, ticket và gửi thông báo trong app. Có báo cáo server theo biên nhận
COD hợp lệ và khoản hoàn đã ghi nhận. Đợt P1 mới nhất có105 test React/API/workflow, TypeScript,
lint/build đạt; Auth/Order/Customer có163 kiểm thử đạt, không bỏ qua. Chi tiết ở
ecommerce_admin/docs/api-coverage.md và ecommerce_be/docs/admin-platform-api.md.
Không đổi hồ sơ, đơn, tồn kho hoặc gửi thông báo cho khách thật để kiểm thử.

Ưu tiên tiếp: cấu hình release/HTTPS/khóa ký, SMTP thật, vận hành/backup/CI
và kiểm thử thiết bị theo backend docs/prioritized-roadmap.md. Bốn nhóm admin
và tạo COD thủ công có reservation đã có bằng chứng nghiệm thu. Người dùng
chọn COD, giao vận thủ công và inbox; thanh toán online/carrier/push/loyalty
chỉ mở rộng khi chốt thêm phạm vi sản phẩm.
