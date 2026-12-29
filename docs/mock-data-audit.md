# Dọn mock/demo không còn sử dụng

Ngày 29/12/2026, tiếp nối rà soát mã tại HEAD `753c09b`. Người dùng yêu cầu dọn
mock thừa, lịch sử tìm kiếm giả, thẻ mẫu và số “4 bản phối”; giữ nguyên Ví NÉORA
và xu. Không đổi backend, phiên đăng nhập hoặc dữ liệu trên thiết bị trong đợt
sửa mã này. Các bước chuyển dữ liệu bên dưới sẽ chạy khi app dùng mã mới.

## Đã xử lý

| Phần | Hành vi hiện tại |
| --- | --- |
| Lịch sử tìm kiếm | Khởi tạo rỗng; chỉ lưu từ người dùng tìm. Không còn tự đưa4 từ khóa mẫu vào lịch sử. |
| Xu hướng tìm kiếm | Bỏ6 từ khóa xu hướng cố định. Không hiển thị tiêu đề xu hướng khi chưa có dữ liệu; ô tìm kiếm rỗng có hướng dẫn ngắn. Tìm chữ/danh mục vẫn qua API. |
| Thẻ và ví điện tử | Repository khởi tạo không có thẻ, tất cả trạng thái liên kết làfalse. Màn Phương thức thanh toán chỉ giới thiệu COD đang hỗ trợ và ghi rõ thanh toán trực tuyến chưa khả dụng; đã bỏ form thẻ và nút liên kết giả. |
| Profile | “Outfit đã lưu / 4 bản phối” đổi thành “Gợi ý phối đồ / Khám phá theo dịp”, vẫn mở Lookbook hiện có. Không tạo thêm kho outfit giả. |
| Cache | Bỏ field48.5MB, persistence và phương thức clearCache chỉ đổi số nhưng không xóa cache thật; không có UI sử dụng chúng. |
| Mã UI cũ | Xóa17 widget không có import/export/part từ lib/test/integration_test sau khi kiểm tra lại. |
| Repository chỉ dùng trong test | Chuyển4 repository SharedPreferences của địa chỉ, giỏ hàng, đơn hàng, yêu thích sang test/support/repositories; giữ các test persistence và logic hiện có. |

## Chuyển dữ liệu cũ

- Lịch sử giữ khóa cũ. Chỉ ở lần nâng phiên bản dữ liệu, loại cụm4 từ khóa mặc
  định nếu chúng còn nguyên thứ tự ở cuối danh sách. Phần người dùng đã tìm ở
  trước cụm đó được giữ. Những từ đơn lẻ trùng tên mẫu hoặc danh sách không rõ
  nguồn gốc không bị xóa hàng loạt. Lịch sử được người dùng chủ động lưu sau
  nâng phiên bản không bị áp dụng quy tắc nhận diện mẫu lần nữa.
- Thẻ cũ chỉ bị loại khi khớp cả ID sample-card-4242, tên NÉORA Mock Bank, chủ
  thẻ NEORA TEST và đuôi4242. Giữ metadata các bản ghi người dùng đã nhập khác,
  kể cả trùng4 số cuối. Bỏ các cờ liên kết điện tử mặc định ở snapshot cũ vì
  chúng chưa đại diện cho kết nối ngân hàng thật. Snapshot demo mới có version2.
- Không xóa toàn bộ SharedPreferences, không đổi khóa hoặc schema Ví NÉORA/xu.
  Các dữ liệu cũ không phân loại chắc chắn được ưu tiên bảo toàn.

## Danh sách widget đã xóa

Trong lib/core/widgets:

- animated_price_counter.dart
- capsule_button.dart
- editorial_heading.dart
- neora_logo_widget.dart
- quantity_stepper.dart
- zero_gravity_hero_showcase.dart

Trong lib/features/home/presentation/widgets:

- app_exclusive_banner.dart
- auto_slide_lookbook_carousel.dart
- category_pill_list.dart
- curated_categories_grid.dart
- hero_3d_lookbook_showcase.dart
- luxury_story_reels.dart
- neora_3d_banner_stack.dart
- neora_banner_carousel.dart
- neora_category_hub.dart
- neora_flash_sale_section.dart
- neora_voucher_strip.dart

## Giữ nguyên có chủ đích

- Ví NÉORA tặng100000đ demo khi kích hoạt một lần; điểm danh100xu/ngày; lưu theo
  tài khoản trên thiết bị. Toàn bộ mã lib/features/wallet, widget Tiện ích và
  cấu hình wallet trong main.dart không đổi.
- Catalog, giỏ hàng, COD, đơn hàng, đánh giá, đổi trả, ticket, voucher và Chatbot
  Gemini đã nối API. Không thay chúng bằng dữ liệu mẫu và không gọi API ghi
  để kiểm thử cleanup.
- DemoEntityCodec vẫn phục vụ snapshot sản phẩm thật trong lịch sử; không xóa.
  MockTrackingRepository vẫn là bộ ánh xạ trạng thái đơn sang bước/nhãn hiển thị.
- Các mock mặc định có test sử dụng và nhánh demo được giữ. Tìm bằng ảnh vẫn là
  so khớp ảnh mẫu, chưa được nâng cấp thành AI nhận diện trong phạm vi này.
- Ảnh/editorial Home và template Lookbook vẫn là nội dung tĩnh. Giá và sản phẩm
  mua lấy từ catalog. Không xóa assets theo tên vì chúng có đường dẫn động.
- Hai màn Flash Sale (gồm màn API) và campaign cũ vẫn có test; không xóa luồng
  API này cùng các widget Home không còn được tham chiếu.

Kiểm tra regression bao gồm lịch sử mới/rỗng, nhận diện dữ liệu mẫu cũ, giữ
truy vấn thật, giữ metadata thẻ tự nhập, màn COD ở320px/chữ200%, persistence và
các test ví/xu hiện có. Toàn bộ467 unit/widget tests đạt, analyzer sạch và
format/diff check đạt. Chưa chạy lại native E2E hoặc cài app trong đợt cleanup.
Sau khi dọn, lib còn215 file Dart; chỉ3 file Flash Sale có test nêu trên nằm
ngoài đường import của main.dart. Kết quả chi tiết ở PROJECT_CONTEXT.md.
