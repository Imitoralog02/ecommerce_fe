# Nghiệm thu app ↔ admin trên backend chính

Cập nhật runner: đã có wrapper an toàn `tools/run-android-integration.ps1`,
đã kiểm chứng pass/fail giữ nguyên UID và dữ liệu local app thường. Xem
[tools/native_runner/README.md](tools/native_runner/README.md). Sự cố mất local
data dưới đây là lịch sử đợt checkout trước, không phải kết quả runner mới.


## Nghiệm thu checkout native sau P1 — 25/12/2026

Luồng khách→login QA→thêm/đổi số lượng→chọn riêng dòng mua→báo giá/giao hàng→
COD→chi tiết/nhật ký→hủy trên app **đạt1 phút04 giây**. Tổng399.000+30.000=
429.000 khớp backend; bấm hai lần chỉ một đơn; dòng chưa mua giữ nguyên;
hủy→CANCELLED/COD VOID, tồn20 trở lại. Không thu tiền hoặc giao hàng.

Đã sửa hai lỗi quan sát được: thông báo thất bại giả sau bấm đặt liên tiếp và
thiếu nút hủy CONFIRMED. Bốn ca hồi quy mới, **430 Flutter tests**, analyze và
build APK thường đạt. Hai đơn mới QA đã hủy được giữ làm bằng chứng. API độc
lập xác minh giỏ gốc/địa chỉ/đơn cũ; restore5 DB đối chiếu69 bảng cũ0 mất/đổi;
integrity/ledger/hold/payment đạt. BUSINESS2 đơn/COD0, QA6 đơn/COD130.000 cũ.

**Sự cố runner:** Flutter cài APK .e2e nhưng cleanup gỡ nhầm package thường;
phiên/preferences/lịch sử local app thường đã mất. Đã thông báo, cài lại APK
thường có bản sửa, dọn .e2e và xác nhận Home khách. Backend không mất dữ liệu;
cần đăng nhập lại, không có backup local để phục hồi. Không dùng lại runner
suffix hiện tại trước sửa package resolution và có backup dữ liệu ứng dụng.

Chi tiết: backend docs/post-p1-checkout.md; bằng chứng ignored ở
.local-runtime/post-p1-checkout. Không bao gồm delivery/COD collection/hậu mãi
OWNER, iOS/thiết bị thật hoặc mọi nhánh voucher/Flash Sale trong lượt này.



Cập nhật bổ sung 25/12/2026 UTC. Luồng mua hàng và hậu mãi chính đã chạy thành công trên
backend chính bằng Android API35 và phiên OWNER do người dùng đăng nhập.
Đã hoàn tất bốn nhóm nghiệm thu bổ sung trên main như phần cập nhật bên dưới.

## Kết quả thực tế

| Luồng | Kết quả trên main |
| --- | --- |
| Catalog | OWNER tạo sản phẩm QA, biến thể M/Đen, nhập 10 vào Kho mặc định và công khai; app đọc đúng |
| Giỏ hàng và checkout | App mua riêng dòng đã chọn; dòng chưa chọn vẫn ở giỏ; giá server 100.000 + vận chuyển 30.000 |
| Xử lý đơn và COD | OWNER xử lý đến DELIVERED, tracking QA, ghi nhận COD 130.000; app đọc biên nhận và nhật ký đúng |
| Đánh giá | App gửi đánh giá; OWNER trả lời; app hiển thị phản hồi |
| Đổi trả và hoàn tiền | App tạo yêu cầu; OWNER duyệt, nhận hàng, ghi nhận hoàn 100.000; app cập nhật; số vượt giá hàng bị chặn |
| Hỗ trợ | App tạo ticket, OWNER trả lời; app đọc được |
| Thông báo | OWNER gửi chiến dịch chỉ cho một tài khoản QA; app mở và đánh dấu đã đọc |
| Ảnh riêng tư | Upload JPEG thật, chủ ảnh đọc được; tài khoản khác/ẩn danh bị từ chối; OWNER xem ảnh ticket thành công trên UI |
| Đơn COD do admin tạo | OWNER tạo riêng đơn QA 100.000; khách QA hủy; COD VOID, trả giữ hàng, tồn trở lại 9, giỏ không đổi; giữ sự kiện ADMIN/MANUAL_ORDER |
| Danh mục, voucher, flash sale | Danh mục QA ẩn; đã bật và mua thử voucher/Flash Sale QA, retry/hủy/trả tồn và hạn mức đạt; các mục QA hiện đã tắt/ẩn lại |
| OWNER và audit | Hồ sơ, menu/quyền OWNER và nhật ký bootstrap đọc được; giao diện ngăn tự đổi quyền |

Android native E2E **đạt trong 6 phút 28 giây**. Có **23 kiểm tra API khách hàng/
COD/hoàn tiền/quyền riêng tư đạt**, cộng kiểm tra hủy đơn QA riêng.
Không chuyển tiền, giao hàng thật hoặc gửi chiến dịch đến khách hàng thật.
Hoàn tiền là bản ghi thủ công và không tự nhập lại kho.

## Lỗi đã sửa

- Dữ liệu/lỗi danh sách cũ khi đổi bộ lọc hoặc trang: gắn kết quả với loader/revision.
- Ảnh riêng tư cũ khi đổi ảnh hoặc phiên: remount theo token/path, abort và revoke URL.
- Bổ sung Quên mật khẩu quản trị qua API Auth sẵn có; người dùng đã tự đặt lại
  mật khẩu và đăng nhập. Không đọc hoặc tạo token OWNER thay người dùng.
- Sidebar hiển thị đúng **Quyền OWNER** sau đăng nhập.
- Ngày báo cáo bị serialize thành timestamp lệch múi giờ: Order/Customer trả
  chuỗi ngày UTC từ SQL; UI xác nhận ngày đúng và COD 130.000, hoàn 100.000.

**77 kiểm thử React**, TypeScript/lint/build đạt. **11 kiểm thử PostgreSQL
Order/Customer** liên quan báo cáo đạt. **20 kiểm thử Auth/OWNER/reset** đã đạt ở
lần kiểm tra trước trong đợt này. Bộ 216 backend/417 Flutter là kết quả lịch sử,
chưa chạy lại toàn bộ suite trong lượt tiếp tục này.

Hai JAR Order/Customer đã build, sao lưu và triển khai sau sửa báo cáo. Không
migration mới, không seed/reset. Runtime hiện tại đã được khởi động lại bằng
bootRun từ ngoài phiên kiểm thử; admin hoạt động ở **http://localhost:5173**,
proxy Gateway8080. Manifest PID/JAR cũ ở admin-platform-runtime là bằng chứng
triển khai trước đó, không được dùng để dừng/thay tiến trình hiện tại.

## Dữ liệu và bằng chứng

Backup cả 5 DB trước ghi thử đã restore và đối chiếu đầy đủ:
`.dart_tool/main-owner-acceptance/backup-20261223T193431Z`.
Run QA `d620443f367f`, sản phẩm `QA-d620443f367f`, hai tài khoản CUSTOMER QA.
Giữ bản ghi đơn/COD/hoàn tiền và audit để đối chiếu; dữ liệu tài chính này là QA.

Đã restore lại backup vào 5 DB tham chiếu mới và so sánh hash từng dòng cũ trên
64 bảng: dữ liệu nghiệp vụ có sẵn không mất hoặc đổi. Một dòng challenge khôi
phục mật khẩu tạm thời đã bị dọn; không sửa lại dữ liệu này. Các DB tham chiếu đã
được xóa sau đối chiếu bằng guard tên/OID. Kiểm tra toàn vẹn main, ledger,
reservation, COD và bảo toàn số dư/giữ hàng giữa các kho đều đạt.

Kiểm tra cuối: main7 UP, admin5173 proxy đúng Gateway, còn 33 sản phẩm công khai.
Sản phẩm QA đã ẩn; danh mục/ưu đãi QA không công khai. Đã gỡ đúng package `.e2e`,
giữ app thường và AVD5554. APK thường hiện tại là bản được build lại lúc 18:06,
đã xác minh package `com.ecommerce.app.ecommerce_fe` / NÉORA và giữ nguyên;
không ghi đè bằng backup APK cũ.

Bằng chứng Git ignore trong `.dart_tool/main-owner-acceptance/`:
`baseline.json`, `native-main.log`, `customer-privacy-results.json`,
`manual-cancel-results.json`, `reports-tests.log`, `admin-tests.log`,
`admin-lint.log`, `admin-build.log`, `report-deploy.log`.
Lượt tiếp tục có `preservation-results.json`, `current-integrity.log`,
`current-health.json`, `hidden-fixture-results.json`, `android-cleanup.json`.
Không chia sẻ fixture, token, mật khẩu, APK kiểm thử hoặc backup riêng tư.

## Bổ sung nghiệm thu 25/12/2026 UTC

Đã hoàn tất trên main cả bốn nhóm còn thiếu:

- **Chuyển kho:** chuyển2 QA đơn vị ra/về; mặc định9→7→9, kho QA0→2→0,
  tổng9/held0. Kho QA trống đã tắt, giữ nhật ký.
- **Voucher/Flash Sale:** áp dụng voucher1000 cho tiền hàng100000 (tổng99000),
  và một suất sale90000. Cùng key không tạo trùng; hủy cả hai → COD VOID,
  tồn9, suất sale/usage trả lại, giỏ cũ giữ nguyên. Mã/sale đã tắt, QA product ẩn.
- **Banner/cấu hình:** tạo nháp, bật và đọc banner HOME/position9999 từ API
  ẩn danh, tắt và xác nhận không còn công khai; cấu hình ngưỡng5→6→5,
  thương hiệu/liên hệ giữ nguyên.

34 backend tests (31 PostgreSQL riêng,3 unit) và101 React tests, lint/build đạt.
Không chạy lại Android native trong lượt này; dùng chính API app cho đối chiếu.
Backup mới cả5 DB restore đạt: backend .local-runtime/admin-acceptance/
backup-20261225T175113Z. So sánh sau QA trên66 bảng: không mất dòng cũ;
chỉ updated_at sản phẩm QA đổi, đã chứng minh bằng restore riêng Catalog.
Toàn vẹn DB/ledger/holds/payment đạt. Hai đơn QA CANCELLED và audit được giữ;
không phát sinh thu/chuyển tiền hay giao hàng thật. Bằng chứng bổ sung nằm ở
backend .local-runtime/admin-acceptance, chi tiết backend docs/admin-acceptance.md.

**Quyền nhân viên main đã đạt:** người dùng thao tác OWNER; kiểm chứng bằng
Gateway trên tài khoản QA theo CUSTOMER→SUPPORT→CATALOG→OPERATIONS→CUSTOMER.
Quyền ticket/voucher, kho/banner và báo cáo được tách đúng. Token quản trị cũ
còn hạn bị401 ngay sau đổi/thu hồi; refresh token CATALOG/OPERATIONS cũ bị401.
Sau thu hồi, khách QA đăng nhập/read /me và config công khai được; cả7 route
admin đại diện403. Audit đủ4 bước, tài khoản QA còn nguyên và không còn quyền
quản trị. Restore Auth chứng minh chỉ security_version(+4)/updated_at của QA
đổi; toàn bộ3 tài khoản khác gồm OWNER nguyên vẹn. Có44 request đổi/thu hồi
ghi chi tiết, ngoài ca SUPPORT. Bằng chứng backend .local-runtime/admin-acceptance/
{staff-results.json,staff-watch.log,staff-preservation-results.json}.
Không chạy lại suite34 backend/101 React trong lượt quyền này; không sửa mã
ứng dụng hoặc triển khai lại dịch vụ. Bốn nhóm không còn bước chờ nghiệm thu.

## Cần hoàn tất

- Điện thoại thật/iOS/camera chưa nghiệm thu. FCM/APNs, thanh toán online,
  ngân hàng/vận chuyển và hoàn tiền/nhập kho tự động chưa tích hợp.
