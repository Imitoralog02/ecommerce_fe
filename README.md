# NÉORA — ứng dụng mua sắm thời trang

NÉORA là ứng dụng thương mại thời trang được xây dựng bằng Flutter. Đăng nhập, catalog, giỏ hàng, địa chỉ, wishlist, đặt COD, lịch sử đơn, thông báo, ảnh, đánh giá, đổi trả và ticket hỗ trợ đã gọi backend qua API Gateway. Admin có thể quản lý banner, ảnh catalog, quyền nhân viên và gửi thông báo trong app. Một số tính năng vẫn là demo; chưa có thu tiền online production hay chuyển tiền hoàn tự động.

Thanh toán online đã có adapter **SePay Production** theo Payment service: tạo
đơn `SEPAY`, mở cổng thanh toán và xác minh trạng thái backend. Đặt đơn mới không
có lựa chọn sandbox; lịch sử thử nghiệm cũ giữ nguyên. Backend đã bật Production;
còn cần đồng bộ khóa IPN mới trên SePay LIVE và nghiệm thu giao dịch thật.
Chưa có liên kết tài khoản người mua hoặc deeplink ngân hàng trực tiếp. Xem
[hướng dẫn online payment](docs/online-payment.md).

Icon và màn khởi động dùng logo chữ N của NÉORA, tông xanh ô liu/kem. Logo nguồn,
prompt tạo ảnh và cách xuất lại icon/splash nằm trong [hướng dẫn branding](tools/branding/README.md).
Thay đổi icon/splash cần build và cài lại app, không cập nhật qua hot reload.

Tiến độ và các việc cần làm được theo dõi trong [FRONTEND_ROADMAP.md](FRONTEND_ROADMAP.md).
Phạm vi API và dữ liệu còn mô phỏng được đối chiếu trong [FRONTEND_API_STATUS.md](FRONTEND_API_STATUS.md).
Các phần mock đã dọn và cách chuyển dữ liệu cũ nằm trong [báo cáo cleanup](docs/mock-data-audit.md).
Kết quả kiểm thử app ↔ admin và các chức năng quản trị mới nằm trong
[báo cáo nghiệm thu](ACCEPTANCE_REPORT.md). Backend chính đã nâng cấp; kết quả
kiểm tra và thiết lập OWNER đã hoàn tất ở [báo cáo triển khai](DEPLOYMENT_REPORT.md).

## Dev, staging, production

API/ảnh dùng chung cấu hình môi trường; Android có flavor và khóa release riêng.
Chạy dev: `flutter run --flavor dev --dart-define-from-file=config/dev.json`.
URL HTTPS staging/production và upload keystore cần cung cấp khi triển khai.
Xem [template, hướng dẫn ký và build](docs/environments.md).

## Kiểm thử native Android an toàn

Luồng nghiệm thu UI/cart/ví/chatbot và checkout trên app QA riêng: [hướng dẫn và kết quả](docs/frontend-acceptance.md).

Chạy qua runner có kiểm tra package và bảo toàn dữ liệu app thường:

```powershell
pwsh -File tools/run-android-integration.ps1 -Device emulator-5554
```

Mặc định chỉ kiểm thử prefs/secure storage của app QA, không gọi backend.
Không chạy trực tiếp `flutter test integration_test/...` trên emulator có
app thường: Flutter3.44 có thể giữ ID từ APK cũ khi cleanup. Unit/widget tests
`flutter test` vẫn dùng như trước. [Hướng dẫn runner và fixture](tools/native_runner/README.md).

## Emulator mở app nhưng chỉ hiện hình nền Android

Đã gặp trên Pixel_6_API_35: Activity và Dart vẫn chạy, cây widget đã có onboarding
nhưng emulator không hiển thị surface của app. Reboot thiết bị ảo đã khôi phục
giao diện, dùng lại renderer mặc định. Trường hợp này không cần xóa dữ liệu app,
cài lại APK hoặc sửa cấu hình API.

Kiểm tra thiết bị bằng `adb devices`, rồi thay serial trong ví dụ nếu khác:

```powershell
adb -s emulator-5554 reboot
adb -s emulator-5554 wait-for-device
adb -s emulator-5554 shell getprop sys.boot_completed
```

Chờ lệnh cuối trả `1` và Android hoàn tất khởi động, sau đó mở NÉORA hoặc chạy:

```powershell
adb -s emulator-5554 shell am start -W -n com.ecommerce.app.ecommerce_fe/.MainActivity
```

Nếu không có `adb` trong PATH, dùng `platform-tools\adb.exe` trong Android SDK
được khai báo ở `android/local.properties`. Nếu vẫn lỗi sau reboot, dùng **Cold
Boot Now** trong Device Manager và kiểm tra log mới; không dùng **Wipe Data** để
thử vì thao tác đó xóa dữ liệu thiết bị. Với lỗi crash/Dart exception, cần sửa
theo stack trace thay vì mặc định xem mọi màn trắng là lỗi emulator.

## Chức năng

| Khu vực | Nội dung |
| --- | --- |
| Bắt đầu | Onboarding và màn hình đăng nhập, đăng ký, đặt lại mật khẩu. |
| Khám phá | Trang chủ, danh mục, lookbook, flash sale, voucher và danh sách sản phẩm. |
| Mua sắm | Tìm kiếm, bộ lọc, tìm bằng ảnh mô phỏng, chi tiết sản phẩm, hướng dẫn chọn cỡ, đánh giá và yêu thích. |
| Đặt hàng | Giỏ hàng, mã giảm giá, địa chỉ, chọn giao hàng và thanh toán, xác nhận đơn. |
| Sau mua | Lịch sử và chi tiết đơn, theo dõi giao hàng, yêu cầu đổi trả, thông báo. |
| Tài khoản | Hồ sơ, phương thức thanh toán, ví voucher, sản phẩm đã xem, cài đặt, trung tâm trợ giúp/ticket thật; Stylist tự động vẫn mô phỏng. |

Thanh điều hướng chính gồm **Trang chủ**, **Cửa hàng**, **Chatbot**, **Thông báo**, **Giỏ hàng** và **Cá nhân**. Ứng dụng hỗ trợ tiếng Việt và tiếng Anh.

**Chatbot** tư vấn về NÉORA bằng Google Gemini qua backend, có câu hỏi gợi ý,
hội thoại theo ngữ cảnh và nút mở màn liên quan. Khách có thể hỏi; xem nội dung
riêng tư vẫn cần đăng nhập. Khóa Gemini chỉ đặt trên server; khi thiếu cấu hình,
app báo AI chưa sẵn sàng. Xem [hướng dẫn Chatbot và cấu hình](docs/chatbot.md).

**Cá nhân → Tiện ích** có Ví NÉORA, NÉORA Xu và Kho voucher. Kích hoạt ví
nhận **100.000đ số dư thưởng demo một lần**; điểm danh nhận **100 xu mỗi ngày
địa phương**, hiển thị tương đương **100đ**. Ví và xu lưu riêng theo tài khoản
trên thiết bị, giữ qua lần mở app tiếp theo; xóa dữ liệu app sẽ mất dữ liệu demo.
Số dư này chưa dùng để rút/chuyển tiền hoặc thanh toán đơn thật. Kho voucher
vẫn đọc mã ưu đãi API và kiểm tra điều kiện lại tại checkout.

Giỏ hàng có ô chọn từng sản phẩm và “Chọn tất cả”. Danh sách sản phẩm cuộn riêng;
khung tạm tính và nút thanh toán cố định phía dưới, chỉ tính các món đã chọn.
Checkout gửi lựa chọn này vào cả API báo giá và tạo đơn; những món chưa mua vẫn
được giữ trong giỏ. Phí giao hàng và mã ưu đãi được xác nhận ở bước thanh toán.

Bấm **Mã ưu đãi** tại thanh toán để mở danh sách mã dùng được cho những sản phẩm
đã chọn và cách giao hàng hiện tại. Mỗi mã hiển thị mức giảm thực tế; bấm **Áp dụng**
để cập nhật tổng tiền, hoặc **Bỏ mã** để gỡ. Chế độ API kiểm tra từng mã qua báo giá
backend; chế độ demo dùng điều kiện của voucher đã lưu trong ví. Danh sách có
trạng thái tải, không có mã phù hợp và thử lại khi lỗi kết nối.

Trong chế độ API, **Chi tiết đơn hàng** đọc biên nhận qua `/orders/{id}/payment`
và nhật ký qua `/orders/{id}/events`; **Theo dõi đơn hàng** cũng hiển thị nhật ký.
Nhật ký dùng thứ tự sự kiện, thời gian và trạng thái trước/sau từ backend.
Thông tin COD gồm số tiền phải thu/đã thu, mã biên nhận, người xác nhận và thời
điểm thu. Chỉ hiện “Đã thu COD” khi server trả đủ chứng từ; dữ liệu cũ thiếu
xác minh được ghi rõ. Mỗi phần có trạng thái tải/lỗi và nút tải lại riêng.

**Cửa hàng** tìm sản phẩm qua API `keyword`/`category` sau 300 ms ngừng gõ hoặc
ngay khi gửi từ khóa. Danh mục lấy từ `/categories`, dùng chung với bộ lọc; kết
quả đọc đủ trang trước khi lọc giá/màu/size và sắp xếp tại máy. Lỗi tìm kiếm hiển
thị nút thử lại, không thay bằng kết quả mẫu. Trang chủ dùng `/products/featured`
cho mục sản phẩm nổi bật. Xóa hết giỏ/yêu thích dùng `DELETE /cart` và
`DELETE /wishlist`, xếp hàng cùng các thay đổi khác để giữ đúng thứ tự thao tác.

Đăng nhập rồi mở **Tài khoản → Ảnh của tôi → Thêm ảnh** để chọn từ thư viện hoặc
chụp ảnh. Ảnh được tải thật lên Customer service, có thể xem lại/phóng lớn và xóa.
Kho mặc định tối đa 50 ảnh/50 MB; mỗi ảnh JPEG/PNG đầu vào tối đa 8 MB. Backend
kiểm tra nội dung ảnh, giới hạn số pixel, thu nhỏ cạnh dài tối đa 1.600 px, bỏ
metadata và lưu JPEG trong PostgreSQL. Đọc/xóa yêu cầu phiên đăng nhập của chủ
ảnh; app không lưu token trong đường dẫn ảnh. Khi upload lỗi có thể chọn tiếp
tục tải ảnh đã chọn; Android hỗ trợ khôi phục lựa chọn sau khi activity bị đóng.

Từ **đơn đã giao → Đánh giá**, chọn sản phẩm/phân loại nếu đơn có nhiều món.
Backend kiểm tra chủ đơn và phân loại đã mua trước khi lưu. Đọc đánh giá ở chi
tiết sản phẩm, lọc/phân trang, bình chọn hữu ích và xóa bài của mình. Thống kê
lấy từ API đánh giá thật, không cộng số mẫu catalog. Khi API chưa tải được,
app không hiển thị điểm 0 như kết quả.

Ảnh chỉ được công khai nếu chọn **Tôi đồng ý công khai những ảnh này cùng đánh
giá**; số đo có lựa chọn chia sẻ riêng. Server tạo bản sao công khai và giữ ảnh
gốc riêng tư. Xóa ảnh gốc không gỡ bản công khai; xóa đánh giá sẽ gỡ các ảnh
công khai cùng bài. Đánh giá thật chưa có thưởng xu.

## Công nghệ và cấu trúc

- Flutter/Dart; yêu cầu Dart SDK `^3.12.0` theo [`pubspec.yaml`](pubspec.yaml).
- `flutter_riverpod` quản lý state và dependency injection; `shared_preferences` lưu trạng thái onboarding và cài đặt cá nhân; `intl` hỗ trợ định dạng.
- Mã nguồn trong `lib/features/` chia theo chức năng. Phần lớn feature tách thành `data/repositories`, `domain` (entity và interface), `di` (provider), `presentation` (viewmodel, view, widget).
- `lib/core/` chứa điều hướng, theme, widget dùng chung, kết nối và chọn ảnh mô phỏng. `assets/` chứa ảnh và font; `lib/l10n/` chứa bản dịch ARB.
- `test/` chứa các bài kiểm tra widget, điều hướng, state/repository, cài đặt, bố cục và khả năng truy cập.

Điểm vào ứng dụng là `lib/main.dart`. Khi khởi động, app kiểm tra cờ onboarding đã lưu để mở onboarding hoặc màn hình chính. `AppRouter` ở `lib/core/navigation/app_router.dart` quản lý các route được đặt tên.

## Chạy dự án

1. Cài Flutter SDK có Dart phù hợp với `pubspec.yaml`, cùng bộ công cụ của nền tảng muốn chạy. Dùng `flutter doctor` để kiểm tra môi trường.
2. Tại thư mục gốc dự án, cài dependencies và chạy app:

   ```bash
   flutter pub get
   flutter run
   ```

3. Nếu có nhiều thiết bị, dùng `flutter devices` rồi `flutter run -d <device-id>`. Dự án có thư mục cấu hình Android, iOS, web, Windows, macOS và Linux; cần công cụ build tương ứng cho từng nền tảng (ví dụ Xcode cho iOS/macOS).

Khởi động backend và hạ tầng theo README của `ecommerce_be` trước khi dùng các luồng API. URL mặc định `http://10.0.2.2:8080/api/v1` dành cho Android emulator. Đổi URL bằng `--dart-define=API_BASE_URL=https://<gateway>/api/v1` khi chạy trên thiết bị hoặc môi trường khác. Android debug cho phép HTTP local; bản phát hành nên dùng HTTPS. Đăng nhập để tải giỏ, địa chỉ, wishlist, đơn và thông báo. Refresh token được lưu bằng `flutter_secure_storage`.

Các lệnh kiểm tra:

```bash
flutter analyze
flutter test
```

Kiểm tra bố cục toàn app bằng `flutter test --no-pub test/ui_layout_audit_test.dart`.
Bộ kiểm tra dựng các màn hình và cửa sổ chính ở 320×640, 360×640 với chữ 150%,
390×844 và các biểu mẫu có vùng bàn phím 280 px; cuộn qua giữa/cuối nội dung,
kiểm tra thanh thao tác cố định và phát hiện tràn. Để xuất ảnh ở đầu/cuối mỗi
trạng thái vào `build/ui-audit/`, thêm `--dart-define=EXPORT_AUDIT=true`.

Kiểm tra riêng nhật ký và biên nhận bằng `flutter test --no-pub test/order_activity_test.dart`.
Bộ kiểm tra dùng HTTP giả lập để xác minh endpoint, thứ tự sự kiện, phiên thay
đổi, lỗi quyền truy cập, trạng thái COD và bố cục 320 px/chữ 150%. Có thể xuất
ảnh vào `build/order-activity/` với `--dart-define=EXPORT_ORDER_ACTIVITY=true`.

Kiểm tra tích hợp catalog và xóa danh sách bằng
`flutter test --no-pub test/remaining_customer_api_test.dart`. Bộ kiểm tra xác minh
phân trang, kết quả tìm kiếm đến muộn, tải lại từng phần, bộ lọc hiện có, màn
320 px/chữ 150% và xử lý lỗi/đổi tài khoản trong khi xóa danh sách.

Kiểm tra media bằng `flutter test --no-pub test/media_upload_test.dart`: multipart
và refresh phiên, camera/thư viện, hủy/lỗi quyền, upload lại, đổi tài khoản, ảnh
đính kèm và kho ảnh ở 320 px/chữ 150%. Bộ chọn thiết bị dùng
[image_picker](https://pub.dev/packages/image_picker); iOS có mô tả quyền ảnh/camera,
Android dùng bộ chọn hệ thống, macOS có quyền đọc file người dùng chọn.

Kiểm tra đánh giá bằng `flutter test --no-pub test/reviews_api_test.dart`:
hợp đồng API, phân trang/lọc/kết quả đến muộn, đồng ý công khai ảnh, ảnh công
khai cho khách chưa đăng nhập và UI 320 px/chữ 150%. Backend có kiểm thử đơn đã
giao, quyền ảnh, rollback xuất bản, gửi trùng và bình chọn đồng thời trên DB tạm.

Workflow [Flutter CI](.github/workflows/flutter-ci.yml) kiểm tra format, analyze, test và build APK debug cho mỗi lần push hoặc mở pull request. Workflow dùng Flutter 3.44.0; APK debug chỉ để kiểm tra khả năng build, không phải bản phát hành đã ký.

Đổi trả thật: mở **Đơn đã giao → Đổi / Trả** để xem lịch sử hoặc tạo yêu cầu.
Chọn phân loại/số lượng, size muốn đổi hoặc trả hàng, lý do và tối đa 5 ảnh thật.
Backend kiểm tra chủ đơn, nhật ký giao trong 30 ngày và số lượng còn được đổi trả.
Ảnh minh chứng chỉ chủ yêu cầu và nhân viên xử lý được xem; bản riêng lưu cùng
hồ sơ vẫn còn nếu xóa ảnh gốc. Có thể hủy khi đang chờ duyệt. Trạng thái từ API
ADMIN phản ánh các bước xử lý thủ công; chưa tự chuyển tiền/gửi hàng/điều chỉnh
tồn kho. Chạy `flutter test --no-pub test/returns_api_test.dart` để kiểm tra API,
phiên tài khoản, gửi lại/chặn bấm lặp, camera/thư viện và bố cục 320px/chữ 150%.

Khi sửa nội dung trong `lib/l10n/app_vi.arb` hoặc `lib/l10n/app_en.arb`, chạy `flutter gen-l10n` để cập nhật mã trong `lib/core/l10n/generated/`.

## Dữ liệu và giới hạn hiện tại

Các repository `Remote...Repository` được dùng cho luồng mua sắm COD chính, quên mật khẩu qua email, flash sale, mã ưu đãi cơ bản, media, đánh giá và yêu cầu đổi trả. Onboarding, một số cài đặt, ví xu/hội viên demo, lịch sử xem/tìm kiếm, chat và phương thức thanh toán mẫu vẫn dùng mock hoặc `shared_preferences`. Tìm kiếm bằng ảnh, chat hỗ trợ và kiểm tra kết nối vẫn là demo. Màn ví ở chế độ API đọc danh sách mã backend; ví xu local và các phương thức thanh toán điện tử chưa được tích hợp vào luồng COD thật. Dữ liệu local còn lại chưa phải kho lưu trữ an toàn cho thông tin cá nhân hoặc thanh toán thật.

Bộ chọn ảnh trong bản app chính đã dùng thư viện/camera và upload thật; các bản
preview/test mặc định vẫn có picker asset mẫu. Ảnh đánh giá/đổi trả mới dùng mã
ảnh riêng tư `media:<id>` và xem qua phiên đăng nhập. API đánh giá xuất bản bản
sao `review-image:<reviewId>/<imageId>` khi có đồng ý; ảnh gốc vẫn riêng tư.
Minh chứng đổi trả dùng bản sao riêng tư `return-image:<requestId>/<imageId>`.
Tìm kiếm ảnh chỉ so khớp asset mẫu, chưa có dịch vụ nhận diện ảnh thật và
vẫn bị ẩn ở chế độ API. Ảnh riêng tư không tự trở thành ảnh sản phẩm trên catalog.

Để thử màn mất kết nối, mở **Cá nhân → Cài đặt → Trạng thái demo** và bật **Mô phỏng mất kết nối**. Nút **Thử lại** giữ nguyên màn khi chế độ mẫu còn bật; **Tiếp tục dùng app** sẽ thoát. Trạng thái này chỉ tồn tại trong phiên chạy, không kiểm tra mạng thật và không xóa dữ liệu mẫu.

Ví điện tử và thẻ vẫn hiển thị dữ liệu mẫu trong màn quản lý nhưng không dùng được khi đặt đơn COD thật. Ứng dụng chỉ dùng 4 số cuối cho thẻ thêm vào; không nhận số thẻ đầy đủ hoặc CVV. Giỏ và đơn COD dùng giá do backend trả. `POST /orders` ban đầu có thể trả trạng thái chờ giữ hàng; ứng dụng đọc lại trạng thái và không coi `PENDING` là đã xác nhận.

Voucher trong ví demo cần được lưu trước khi dùng. Các mã chỉ áp dụng khi đạt đơn tối thiểu, còn hạn và đáp ứng điều kiện hội viên, nhóm sản phẩm hoặc cách giao hàng ghi trên voucher. Một đơn dùng một mã; hoàn xu được cộng sau khi tạo đơn mock, quà tặng được ghi vào chi tiết đơn. Ngày hết hạn mẫu được tạo ở lần mở đầu và lưu cục bộ; sau ngày đó voucher không thể dùng.

Điểm danh thưởng 50 xu một lần theo ngày địa phương của thiết bị. Màn ví tự cập nhật khi qua nửa đêm hoặc khi ứng dụng trở lại, và ngày điểm danh gần nhất được lưu cùng dữ liệu ví.

Flash sale ở chế độ mock chạy theo các khung giờ địa phương 09:00–12:00, 12:00–18:00, 18:00–21:00 và 21:00–00:00; đồng hồ/số suất mẫu tính theo thời gian. Ở chế độ API, màn flash sale đọc `/flash-sales/active`; giá, tồn kho và lượt sale được backend xử lý. Chưa tích hợp thông báo push nhắc giờ.

Các tính năng demo còn lại có thể được nối backend bằng repository tương ứng trong `lib/features/<feature>/domain/repositories/`. Không đưa API key, khóa ký ứng dụng hoặc thông tin môi trường cá nhân vào Git.

## Lưu ý về Git

`.gitignore` loại file build/cache, cấu hình IDE và máy cục bộ, cũng như khóa ký ứng dụng. `pubspec.lock`, mã localization sinh ra trong `lib/core/l10n/generated/`, cấu hình nền tảng và assets vẫn được theo dõi để các máy có cùng dependencies và tài nguyên.
