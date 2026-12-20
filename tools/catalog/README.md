# Catalog bổ sung NÉORA

25 sản phẩm mẫu bổ sung cho 8 mẫu hiện có, tổng cộng 33. Các sản phẩm mới có
3–4 ảnh khác góc, tổng 95 ảnh (~7 MB), được đóng gói cùng Flutter để không phụ
thuộc CDN lúc sử dụng app. Giá VND, kích cỡ và tồn kho là cấu hình demo NÉORA.
Giữ tên nhãn hàng từ nguồn ảnh; không gán nhãn NÉORA cho sản phẩm của hãng khác.

8 mẫu gốc hiện có 3 ảnh/mẫu: ảnh bìa ban đầu và 2 ảnh minh họa góc khác được
tạo bằng ImageGen dựa trên đúng ảnh bìa. 16 ảnh PNG mới nằm trong
`assets/images/legacy_gallery/`, đã được xem lại để đối chiếu màu/phom/chi tiết.
Đây là ảnh minh họa AI cho bản demo, không phải ảnh chụp thực tế bổ sung.
Toàn catalog hiện có 119 file ảnh riêng, không trùng nội dung.

Nguồn ảnh: [DummyJSON Products](https://dummyjson.com/docs/products), CDN
`https://cdn.dummyjson.com/`. `products.json` ghi URL nguồn từng mẫu và từng ảnh.
`source-products.json` là fixture tối thiểu dùng để tái tạo bộ dữ liệu.

## Frontend

- `assets/images/catalog/`: 95 ảnh WebP, mỗi đường dẫn chỉ trỏ một ảnh.
- `expanded_product_catalog.dart`: danh mục bổ sung cho chế độ mock.
- `bundled_product_images.dart`: tra bộ ảnh theo đường dẫn ảnh bìa từ API;
  API hiện chỉ trả ảnh bìa. Nếu API có `imagePaths`, app ưu tiên bộ ảnh API trả.
- `legacy_product_images.dart`: 8 bộ ảnh gốc và ảnh minh họa bổ sung, được giữ
  nguyên khi chạy lại script tạo catalog.
- `product_gallery_resolver.dart`: bổ sung bộ ảnh theo ảnh bìa cho dữ liệu API,
  sản phẩm trong đơn hàng và snapshot cũ bị thiếu hoặc có danh sách ảnh rỗng.
- `ProductEntity.imagePaths`: giữ bộ ảnh khi copy/lưu/khôi phục dữ liệu.
- Trang chi tiết hỗ trợ vuốt ảnh, chọn thumbnail và bộ đếm số ảnh thực tế.
  Mỗi mẫu gốc có 3 ảnh, mỗi mẫu mới có 3–4 ảnh; không nhân bản ảnh.

Sau khi thêm asset cần chạy lại `flutter run` để cập nhật asset bundle trên
thiết bị. Catalog backend cần được nạp riêng bên dưới.

## Nạp vào PostgreSQL local

Từ thư mục gốc frontend, với container PostgreSQL của backend đang chạy:

```powershell
Get-Content -Raw tools/catalog/import-products.sql |
    docker exec -i ecommerce-postgres psql -U ecommerce -d ecommerce_catalog
```

Script chạy trong một giao dịch với `ON_ERROR_STOP`, chỉ thêm mã mới
`prod_catalog_*`, 90 biến thể và 20 sản phẩm tồn kho cho mỗi biến thể mới.
Chạy lại không thay đổi sản phẩm, giá, đơn hoặc tồn kho đã có. Không dùng script
này để phục hồi/xóa dữ liệu. Lịch sử tồn kho được ghi qua trigger hiện có.
Mã số trùng với sản phẩm khác sẽ làm toàn bộ giao dịch thất bại.

Mã biến thể mới phải khớp `InventoryService.variantId`: SHA-256 của chuỗi byte
UTF-8 `productId`, byte NUL, `size`, byte NUL, `colorName`. Script hiện dùng đúng
quy tắc này. Bản nhập ban đầu dùng UUID nên API cũ không tìm thấy tồn kho, dù
database có 20 sản phẩm/biến thể. Catalog đã được sửa để tra cứu theo bộ khóa
duy nhất sản phẩm–size–màu và giữ nguyên ID có sẵn; không đổi/xóa lịch sử kho.
Đã kiểm tra qua Gateway local: 90/90 biến thể mới trả `available=20`.

Đã nạp vào database local trong phiên làm việc này: 25 sản phẩm mới; dữ liệu
và tồn kho của 8 sản phẩm cũ được đối chiếu trước/sau và không thay đổi.

## Tái tạo fixture

```powershell
node tools/catalog/build-catalog.mjs
dart format lib/features/home/data/repositories/expanded_product_catalog.dart lib/core/media/data/bundled_product_images.dart
flutter test --no-pub test/product_gallery_test.dart
```

Script tải ảnh còn thiếu, kiểm tra SHA-256 trên nội dung ảnh để loại bản trùng,
và tạo lại các file Dart/JSON/SQL. Không tự kết nối hoặc thay đổi database.
