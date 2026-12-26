# Nghiệm thu app ↔ admin NÉORA

Cập nhật: 23/12/2026. Giữ thương hiệu NÉORA và luồng mua hàng hiện có.
Mọi thao tác tạo đơn, ảnh, COD, hoàn tiền và thông báo trong đợt nghiệm thu đều
dùng tài khoản/dữ liệu kiểm thử riêng, không dùng khách hàng kinh doanh thật.

## Chức năng đã hoàn thiện trong mã nguồn

- Tạo đơn COD từ admin: chọn khách đã đăng ký, sản phẩm/size/màu/số lượng;
  xem và xác nhận báo giá server. Dùng chung promotion, reservation và worker
  với checkout. Giữ nguyên giỏ hàng khách; nhật ký ghi đúng người quản trị tạo.
- Nhiều kho: Kho mặc định nhận tồn và hàng giữ sẵn có; thêm/sửa/ngừng hoạt động
  kho, nhập/giảm/chuyển hàng có xác nhận, số khả dụng/đang giữ và nhật ký từng kho.
  Hủy đơn trả hàng về đúng kho; giao xong chốt hàng giữ. Không tự restock khi hoàn tiền.
- Phân quyền: menu và nút theo OWNER/OPERATIONS/CATALOG/SUPPORT; backend kiểm tra
  phiên/quyền hiện hành, gồm nhật ký và COD. Thu hồi phiên có hiệu lực ở request tiếp.
- Chống tạo trùng: UUID lưu theo tài khoản/form trước gửi; server commit receipt
  và nghiệp vụ cùng transaction. Mất phản hồi/tải lại trang có thể khôi phục kết
  quả hoặc gửi lại đúng mã/body. Đổi body cùng mã trả409. Receipt không lưu PII/token.
- Sửa lỗi hoạt ảnh thêm vào giỏ gây `Incorrect use of ParentDataWidget`; có
  kiểm thử hồi quy. Cấu hình APK kiểm thử riêng `.e2e` dùng property chữ hoa
  `NEORA_E2E` để hoạt động đúng qua Flutter/Dart trên Windows.

## Kiểm tra đã đạt

| Kiểm tra | Kết quả |
| --- | --- |
| Flutter unit/widget |417 đạt, có hồi quy hoạt ảnh; analyze sạch. |
| Backend |216 đạt,0 lỗi/failure/skipped. PostgreSQL dùng DB disposable. |
| React admin |63 đạt; TypeScript/lint/build đạt. |
| Nâng cấp kho | Kiểm thử V10→V11 giữ nguyên tồn tổng, hold và lịch sử sẵn có. |
| HTTP xuyên dịch vụ |8 nhóm đạt trên7 dịch vụ E2E/5 DB riêng. |
| Trình duyệt admin | Tạo đơn COD qua form/báo giá/xác nhận; thấy ADMIN/MANUAL_ORDER rồi reservation xác nhận; đọc số liệu kho mặc định và kho phụ thử nghiệm. |
| Android | Kịch bản tích hợp đạt trên giả lập API35: đăng nhập, gallery upload, mua đúng hàng được chọn, giao hàng/COD, review/shop trả lời, tạo đổi trả/ghi nhận hoàn tiền, hỗ trợ hai chiều và inbox/đánh dấu đọc. |
| Backup trước nâng cấp | Cả5 DB chính đã backup và restore kiểm chứng khớp mọi schema/table/row. |

Tám nhóm HTTP: quyền nhân viên; khôi phục tạo theo actor/body; chuyển kho bảo
toàn tồn; tạo đơn quản trị đồng thời không đổi cart; giao hàng/COD/chốt hold;
ảnh riêng tư/review/moderation/đổi trả/ghi nhận hoàn tiền; hủy đơn trả reservation;
khóa/mở tài khoản và thu hồi phiên. Khoản hoàn chỉ là bản ghi nghiệp vụ thử nghiệm,
không gọi ngân hàng hoặc thực hiện chuyển tiền.

## Môi trường và giới hạn

Môi trường đã dùng để kiểm thử: admin `http://127.0.0.1:5274`, Gateway8280 và
service8281–8286; Redis6391,
Kafka topic/group riêng và5 DB có tiền tố `ecommerce_e2e_<run>_`. Metadata/OID/PID,
fixture và log nằm trong `.dart_tool/admin-e2e` được Git ignore. Không chia sẻ
`*.private.json`, token hay APK kiểm thử chứa thông tin fixture.

Giả lập Android API35 được dùng theo lựa chọn của người dùng. Chưa nghiệm thu
điện thoại thật, iOS, camera hay trình chọn ảnh hệ thống. Upload ảnh thật, gallery
công khai và ảnh minh chứng riêng tư đã kiểm tra qua API; điều đó không thay cho
kiểm thử thao tác camera/gallery trên thiết bị.

Máy khởi động lại giữa hai phiên làm việc, làm dừng các dịch vụ và giả lập cũ.
Môi trường E2E đã được khôi phục theo manifest/OID. Có sự cố giả lập tự thoát;
lượt chạy đạt dùng SwiftShader và tắt Vulkan, không wipe dữ liệu AVD.
Lượt đầy đủ đã đạt trong49 giây; các lượt chạy lặp vẫn có hiện tượng AVD mất
kết nối/thoát, gồm lượt thu ảnh. Chưa xác định được nguyên nhân ở môi trường
giả lập; không coi đây là kiểm chứng độ ổn định trên điện thoại thật. Log lượt
đạt được giữ riêng ở `.dart_tool/admin-e2e/android-acceptance-pass.log`.
Sau khi tách các hook chụp ảnh cần driver khỏi kịch bản `flutter test`, lượt
chức năng cuối đã đạt và giả lập vẫn kết nối: `.dart_tool/admin-e2e/android-functional.log`.
Không có ảnh nghiệm thu được xuất; bằng chứng là log và các assertion API/UI.

APK debug bàn giao tại `build/app/outputs/flutter-apk/app-debug.apk`, target
`lib/main.dart`, package `com.ecommerce.app.ecommerce_fe`, nhãn **NÉORA**, API
`http://10.0.2.2:8080/api/v1`. APK thường đã được cài lại trên AVD; package `.e2e`
được gỡ riêng và giả lập được đóng sau nghiệm thu. Backend chính đã nâng cấp
và hoạt động trên8080–8086, admin5174 kết nối đúng Gateway8080.

## Bản chính đã triển khai và kiểm tra

Ngày23/12/2026, sau phê duyệt trực tiếp của người dùng, đã nạp7 JAR và áp dụng
Catalog V10/V11, Order V7. Auth7/Catalog11/Customer8/Order7/Notification5:
38 migration,64 bảng. Tất cả7 dịch vụ UP, canonical ERD đã đồng bộ.

Năm DB chính được sao lưu mới và restore đối chiếu trước triển khai. Sau nâng
cấp, toàn bộ dữ liệu trên các cột cũ của52 bảng không thay đổi. Kho mặc định
có140 số dư cho140 biến thể; available/hold khớp, không có số âm.24 kiểm tra
HTTP đạt; admin http://localhost:5174 đọc đúng catalog qua Gateway8080.
Không seed/reset hay tạo đơn/hoàn tiền/thông báo thử trên DB chính.

Đã cấp OWNER cho tài khoản đăng ký do người dùng chỉ định trực tiếp. Auth chính
có1 ADMIN/OWNER hoạt động; phiên cũ đã thu hồi và nhật ký cấp quyền được xác minh.
Người dùng cần đăng nhập lại bằng mật khẩu hiện có. Chưa thử ghi nghiệp vụ chính
bằng phiên ADMIN.
Các luồng ghi đầy đủ đã được kiểm thử bằng fixture ở môi trường riêng.

Đã dừng7 service E2E, Vite5274, Redis6391 theo định danh; giữ5 DB/topic/group
và log kiểm thử làm bằng chứng. Môi trường chính tiếp tục chạy. Chi tiết và
đường dẫn bằng chứng: [DEPLOYMENT_REPORT.md](DEPLOYMENT_REPORT.md).

## Chạy lại kiểm thử Android

Tệp `integration_test/app_admin_acceptance_test.dart` dùng app, repository và API
thật; không thay checkout bằng mock. Cần chuẩn bị fixture trên môi trường riêng,
địa chỉ khách và2 sản phẩm đang bán có size M/L, màu Đen, gallery3 ảnh khác nhau.
File define riêng chứa API_BASE_URL, E2E_RUN_ID (12 ký tự hex), tài khoản buyer/
owner và ID2 sản phẩm. Email buyer phải chứa run ID. Test từ chối port khác8280.

```powershell
$env:ORG_GRADLE_PROJECT_NEORA_E2E='true'
flutter test integration_test/app_admin_acceptance_test.dart -d emulator-5572 --dart-define-from-file=.dart_tool/admin-e2e/runtime/flutter-defines.private.json
```

Phải kiểm tra package thật trong APK là `com.ecommerce.app.ecommerce_fe.e2e`
trước khi cài. Khi build app bình thường, bỏ property E2E, dùng target `lib/main.dart`
và API của môi trường cần chạy. Không phân phối APK có entrypoint/credential kiểm thử.
