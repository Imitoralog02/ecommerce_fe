# Lộ trình hoàn thiện frontend NÉORA

Cập nhật online payment: frontend đã nối SePay Production theo backend9service,
tạo đơn SEPAY, checkout idempotent, mở trình duyệt và xác minh trạng thái server.
Đã bỏ lựa chọn sandbox mới, giữ lịch sử cũ và xử lý hoàn tiền cần rà soát.
Backend Production đã bật, còn đồng bộ IPN key trên SePay LIVE và nghiệm thu
thu tiền thật. Liên kết tài
khoản người mua và deeplink ngân hàng trực tiếp cần API/SDK riêng, chưa tích hợp.
Xem [hướng dẫn](docs/online-payment.md). Ví NÉORA/xu giữ nguyên.

Cập nhật dọn mock29/12/2026: đã bỏ lịch sử/xu hướng tìm kiếm được điền sẵn,
thẻ/liên kết ví điện tử mẫu và con số “4 bản phối”; Profile chuyển thành lối mở
“Gợi ý phối đồ”, thanh toán hiện đúng phạm vi COD. Xóa17 widget không tham chiếu,
chuyển4 repository demo sang hỗ trợ test và bỏ metadata cache giả không dùng.
Ví NÉORA100000đ demo và điểm danh100xu/ngày giữ nguyên. Xem
[phạm vi và chuyển dữ liệu](docs/mock-data-audit.md).

Cập nhật nghiệm thu29/12/2026: frontend hiện có đã qua464 tests,9 runner guards,
format/analyze/build và2 bài native trên app QA riêng, gồm checkout và Gemini live.
App/phiên thường được bảo toàn. Chi tiết ở [nghiệm thu frontend](docs/frontend-acceptance.md).
Các checklist/số kiểm tra cũ bên dưới giữ phạm vi lịch sử của từng giai đoạn.


Rà soát bố cục, nhận diện và tích hợp API: 22/12/2026. Đợt quản trị mới bổ sung banner, ảnh catalog/gallery, ticket có ảnh và thông báo trong app; kiểm thử và bản build cuối ghi ở PROJECT_CONTEXT.md. Backend có 205 kiểm thử đạt và React admin có 55 kiểm thử đạt. Các ca ghi dùng fixture/PostgreSQL tạm; không thay đổi đơn thật hay thực hiện hoàn tiền để kiểm thử. Chưa kiểm tra bản tích hợp mới trên thiết bị Android/iOS thật.

Đã nối GET /orders/{id}/events vào chi tiết/theo dõi đơn và GET /orders/{id}/payment vào chi tiết đơn. Có tải/lỗi/thử lại độc lập; phân biệt trạng thái xác nhận/chuẩn bị và dữ liệu COD cũ chưa xác minh. Tìm kiếm keyword/category phía server, danh mục động, sản phẩm nổi bật trang chủ và xóa toàn bộ giỏ/yêu thích cũng đã nối API. Những tính năng còn thiếu được phân biệt với API quản trị/internal trong FRONTEND_API_STATUS.md.

Cập nhật tích hợp: 22/12/2026. Frontend đã nối API Gateway cho đăng nhập, catalog, giỏ, địa chỉ, wishlist, COD, lịch sử đơn, hồ sơ cơ bản, thông báo, mã ưu đãi, media, đánh giá và yêu cầu đổi trả. COD lưu mã yêu cầu để tra cứu sau mất mạng; đơn chưa hoàn tất được làm mới định kỳ. Các mục hoàn thành bên dưới mô tả cả đợt demo trước đó; thanh toán điện tử, xu/hội viên và hỗ trợ vẫn chờ API. Hoàn tiền/đổi hàng hiện có ghi nhận xử lý thủ công, chưa tự chuyển tiền/giao hàng/tồn kho. Kiến trúc dùng `domain` / `data` / `presentation`, ViewModel với Riverpod và repository qua provider.

## Đã hoàn thành trong đợt này

- [x] Tính lại giá giỏ hàng và checkout từ cùng quy tắc: mã hợp lệ, điều kiện đơn tối thiểu, giảm giá hàng, giảm phí giao hàng.
- [x] Phân biệt biến thể sản phẩm theo mã, kích cỡ và màu; xoá đúng biến thể đã chọn.
- [x] Không tạo đơn khi giỏ trống hoặc thiếu địa chỉ; chỉ xoá giỏ sau khi repository trả đơn thành công.
- [x] Tạo đơn demo từ thông tin giỏ, địa chỉ và lựa chọn giao hàng thay vì tạo đơn trong widget.
- [x] Sửa các đường dẫn ảnh không tồn tại trong mã nguồn `lib`.
- [x] Gắn nhãn demo cho checkout và xác thực; không báo đã thu tiền, gửi email, tạo hoặc xoá tài khoản thật.
- [x] Không thu thập số thẻ đầy đủ/CVV; đã bỏ form thẻ/liên kết ví điện tử giả khỏi app. Checkout hiện chỉ hỗ trợ COD; test demo cấp dữ liệu thanh toán rõ ràng qua fixture.
- [x] Lưu và khôi phục giỏ hàng, địa chỉ, yêu thích và đơn hàng mẫu qua `shared_preferences`; kiểm tra bằng cách tạo lại ProviderContainer.
- [x] Dùng catalog chung cho sản phẩm được nạp sẵn vào giỏ mẫu; lưu snapshot sản phẩm trong giỏ và đơn đã tạo.
- [x] Chốt chính sách giá mock: biến thể trong giỏ giữ giá từ lần thêm đầu tiên; đơn hàng giữ snapshot khi đặt; catalog đổi giá chỉ áp dụng cho dòng hàng mới.
- [x] Bỏ banner demo và các nút chỉ để trình diễn trên luồng chính: tải giỏ mẫu, dọn cache giả và lối mở màn offline để xem thử.
- [x] Toàn bộ 12 voucher trong ví có quy tắc áp dụng mock: hạn dùng cố định, trạng thái lưu/đã dùng, đơn tối thiểu, quyền hội viên, sản phẩm đủ điều kiện, giới hạn giảm, giao hoả tốc/đơn đầu tiên, hoàn xu và quà tặng. Checkout chặn mã mất điều kiện; đơn ghi lại mã, xu và quà.
- [x] Lưu số dư xu, trạng thái voucher và giao dịch ví vào `shared_preferences`; kiểm tra hoàn xu và khôi phục sau khởi động lại.
- [x] Xu thưởng cập nhật tiến trình hội viên; khi đạt ngưỡng mẫu, hạng Kim Cương và voucher tương ứng có thể sử dụng.
- [x] Điểm danh nhận 100 xu một lần mỗi ngày địa phương (hiển thị tương đương 100đ demo); tự mở lại khi qua nửa đêm hoặc quay lại ứng dụng, giữ trạng thái qua khởi động lại và chuyển dữ liệu cờ cũ sang ngày điểm danh.
- [x] Profile có mục Tiện ích: Ví NÉORA tặng 100.000đ demo khi kích hoạt một lần, NÉORA Xu có điểm danh/lịch sử riêng, Kho voucher mở luồng API hiện có. Ví/xu lưu riêng từng tài khoản trên thiết bị; chưa có thanh toán/rút/chuyển tiền thật.
- [x] Thêm tab Chatbot, giao diện hội thoại có ngữ cảnh/thử lại và adapter API Gemini phía backend; server có kiến thức NÉORA, catalog công khai, giới hạn yêu cầu, khóa chỉ ở server. Nghiệm thu Gemini live cần khóa và runtime mới; không coi mock tests là AI thật.
- [x] Flash sale dùng bốn khung giờ mỗi ngày và suất mẫu theo sản phẩm; đồng hồ tính từ mốc giờ thật, không khởi động lại khi mở màn. Trang chủ và trang flash sale chia sẻ giá, mức giảm và trạng thái suất. Bỏ mã FLASH50, nút nhắc nhở và chia sẻ chưa có hành vi thật.
- [x] Đồng bộ phương thức giao hàng, trạng thái hủy, voucher/xu giữa checkout, đơn hàng và theo dõi; không hiển thị mã vận đơn giả cho đơn chưa có mã.
- [x] Dữ liệu đánh giá mẫu theo đúng sản phẩm; số đánh giá mới, ảnh minh họa và tìm kiếm ảnh mẫu phản ánh sản phẩm được chọn.
- [x] Lưu đánh giá, yêu cầu đổi trả, thông báo đã đọc, lịch sử xem/tìm kiếm, chat và phương thức thanh toán mẫu qua `shared_preferences`.
- [x] Thống nhất chính sách đổi trả 30 ngày và nội dung giao hàng trên các màn chính; kết quả đổi trả và chat nêu rõ giới hạn demo.
- [x] Bỏ số hotline và thao tác gọi giả; sửa các lời hứa về giao nhận, đồng kiểm, bảo mật thẻ và phản hồi nhân viên trên màn trợ giúp, hồ sơ, checkout, thông báo, đánh giá và đổi trả.
- [x] Đối chiếu các khung đầu của Figma: thay ảnh hero Home bằng ảnh cặp đôi và ảnh phối đồ Stylist bằng ảnh nguyên set công sở có sẵn. Giữ nguyên thương hiệu NÉORA.
- [x] Hoàn thiện phần cuối Home bằng thẻ cảm hứng đi chơi, lối vào ví ưu đãi mẫu và nút trở về đầu trang; các lối mở đúng màn hiện có và phần dưới được kiểm tra ở màn 360/390 px cùng cỡ chữ 150%.
- [x] Thêm chế độ mô phỏng mất kết nối trong Cài đặt, chỉ tồn tại trong phiên chạy; có đường thoát rõ ràng, nút thử lại phản ánh đúng trạng thái demo và bố cục cuộn được ở màn 360 px/cỡ chữ 150%. Chặn cập nhật Home sau khi provider đã bị hủy.
- [x] Kiểm tra `flutter analyze --no-pub` và bộ Flutter test hiện tại.

## Việc tiếp theo, theo thứ tự ưu tiên

### 1. Dữ liệu cục bộ và tính nhất quán của demo

- [ ] Rà tiếp toàn bộ nội dung tĩnh và dữ liệu mẫu, kể cả các màn chưa đối chiếu trực quan, để chúng không bị hiểu là giao dịch, nhân viên hay vận chuyển thật.
- [x] Làm rõ chế độ giả lập offline: bật/tắt trong Cài đặt để thử màn mất kết nối; repository trả theo trạng thái mô phỏng. Chưa kiểm tra mạng thật.
- [x] Thư viện/camera thật, kho ảnh riêng tư theo tài khoản và API upload/đọc/xóa; giới hạn ảnh, xử lý lỗi/quyền/khôi phục Android. Đánh giá và yêu cầu đổi trả đã có API gửi riêng.
- [ ] Quyết định phạm vi dữ liệu cá nhân được lưu cục bộ và cách bảo vệ/xoá dữ liệu demo trước khi dùng thông tin thật. Các repository cục bộ hiện chỉ phục vụ bản demo.
- [ ] Thiết kế giao dịch nguyên tử cho luồng đặt đơn–ví–giỏ khi chuyển sang backend; `shared_preferences` hiện lưu từng phần riêng.

### 2. Chất lượng UI và kiến trúc

- [ ] Đưa chuỗi hiển thị còn hardcode vào ARB và hoàn thiện tiếng Việt/Anh trên 28 màn hình. Hiện 9 màn hình gọi `AppLocalizations` trực tiếp.
- [ ] Đối chiếu trực quan từng màn với Figma trên thiết bị thật, đặc biệt màn nhỏ, bàn phím và cỡ chữ lớn. Các khung đầu đã được đối chiếu trên trình duyệt; ảnh sản phẩm, giá và thứ tự catalog vẫn khác bản thiết kế, cần bộ asset/dữ liệu thiết kế trước khi chốt pixel-level.
- [ ] Chuẩn hoá trạng thái loading, rỗng, lỗi và retry cho từng feature; bổ sung trạng thái offline dựa trên kết nối thật khi có tích hợp mạng.
- [ ] Giảm nghiệp vụ còn nằm trong widget, đưa validation và chuyển trạng thái vào use case/ViewModel; giữ `domain` độc lập với Flutter.
- [ ] Rà lại route, tham số điều hướng và hành vi back/deep link cho các luồng mua hàng và tài khoản.
- [x] Rà soát bố cục các màn và cửa sổ chính bằng ma trận 152 trường hợp: 320/360/390 px, chữ 150%, vùng bàn phím mô phỏng; cuộn giữa/cuối trang và kiểm tra thanh thao tác cố định. Đã sửa lỗi tràn, khoảng đệm dư, thẻ ưu đãi, hướng dẫn size và thanh nút dưới. Ảnh kiểm tra có thể xuất qua `test/ui_layout_audit_test.dart`.
- [ ] Kiểm tra bổ sung trên thiết bị Android/iOS thật với bàn phím hệ thống, trình đọc màn hình và mức phóng chữ theo cài đặt của thiết bị.

### 3. Kiểm thử và phát hành

- [ ] Thêm widget/integration test cho hành trình từ sản phẩm → giỏ → địa chỉ → đặt đơn mẫu → lịch sử đơn, cùng các nhánh thất bại. Đã có test repository/ViewModel cho việc khôi phục sau khởi động lại.
- [ ] Kiểm thử trường hợp dữ liệu cục bộ hỏng/phiên bản cũ, voucher hết điều kiện, bấm đặt hàng nhiều lần, điều hướng back và xoay màn hình.
- [x] Thiết lập CI chạy format, analyze, test và build APK debug bằng Flutter 3.44.0; đã kiểm tra các lệnh tương ứng trên máy phát triển. Cần xác nhận workflow trên GitHub sau khi đẩy mã.
- [ ] Kiểm tra Android/iOS release: khoá ký riêng cho bản phát hành (Android hiện dùng debug signing), tên/icon/splash, quyền truy cập cần thiết, version và smoke test trên thiết bị thật.
- [ ] Bổ sung hướng dẫn chạy demo, dữ liệu mẫu, giới hạn tính năng và quy trình build/release trong README.

## Chờ hợp đồng backend

- [x] Dùng API cho tài khoản, catalog, giỏ, địa chỉ, wishlist, COD, lịch sử đơn và thông báo.
- [x] Đọc nhật ký sự kiện và chứng từ COD từ hai API backend đã có; không suy ra đã thu tiền từ trạng thái giao hàng.
- [x] Dùng keyword/category, /categories, /products/featured và DELETE /cart, /wishlist trong các luồng khách hàng hiện có.
- [x] API media riêng tư trên Customer service và route Gateway; metadata/byte ảnh lưu PostgreSQL, owner-only, quota và chuẩn hóa JPEG.
- [x] API đánh giá đơn đã giao, ảnh công khai có đồng ý, thống kê/phân trang/lọc, bình chọn hữu ích và xóa bài/ảnh công khai của mình. Giữ ảnh gốc riêng tư; không cộng xu demo trong luồng thật.
- [x] API yêu cầu đổi trả theo chủ đơn/phân loại/số lượng, thời hạn 30 ngày, ảnh minh chứng riêng tư, lịch sử trạng thái, hủy chờ duyệt và ADMIN xử lý có nhật ký.
- [x] Nối giao diện ecommerce_admin với danh sách/chi tiết/ảnh riêng tư/lịch sử và các bước xử lý đổi trả, ghi nhận vận đơn hoặc khoản đã hoàn bên ngoài hệ thống. 24 test React/API/workflow, lint và build đạt.
- [ ] Tự động thu hồi hàng, gửi hàng đổi, đối soát/chuyển tiền qua cổng thanh toán/hãng vận chuyển/tồn kho; hiện admin ghi nhận nghiệp vụ thủ công.
- [x] Ticket hỗ trợ thật: gửi/xem/nhắn thêm, ảnh minh chứng riêng tư và nhân viên xử lý trong admin.
- [x] Admin xuất bản ảnh catalog, gallery có thứ tự; app hiển thị ảnh công khai, banner/cấu hình cửa hàng.
- [x] Kiểm duyệt và trả lời đánh giá, danh bạ khách hàng, nhân viên/phạm vi quyền, báo cáo COD/hoàn tiền và thông báo trong app.
- [ ] Bổ sung API xu/hội viên, thanh toán điện tử, báo cáo vi phạm đánh giá và chat thời gian thực theo phạm vi phát hành. Mã ưu đãi COD và ticket đã có API.
- [ ] Xác định OpenAPI/base URL, xác thực, cấu trúc lỗi, phân trang, retry, đồng bộ dữ liệu và môi trường dev/staging/prod.
- [ ] Chỉ bật thanh toán điện tử, xác thực sinh trắc học/2FA, xoá tài khoản và thông báo đẩy khi có dịch vụ tương ứng và kiểm thử đầu cuối.

Không coi dữ liệu ở các màn demo là giao dịch/dữ liệu thật. Các mục chờ backend sẽ được triển khai sau khi có hợp đồng API tương ứng.
