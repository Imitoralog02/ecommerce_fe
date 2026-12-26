# Dev, staging, production và ký Android release

## Các môi trường

| Flavor | Package Android | API | Ký |
| --- | --- | --- | --- |
| dev (mặc định) | com.ecommerce.app.ecommerce_fe | HTTP emulator mặc định hoặc URL dev rõ ràng | debug; không cho devRelease |
| staging | com.ecommerce.app.ecommerce_fe.staging | HTTPS /api/v1, cần cấu hình | debug để QA; release dùng khóa upload riêng |
| production | com.ecommerce.app.ecommerce_fe | HTTPS /api/v1, cần cấu hình | release dùng khóa upload riêng |

Dev giữ package cũ để không làm mất dữ liệu trên emulator. Staging cài cạnh dev.
Production giữ ID dự kiến phát hành, nhưng chữ ký release khác debug: **không
cài release lên app debug đang có để thử và không gỡ app để vượt lỗi chữ ký**.
Chọn emulator/thiết bị riêng nếu muốn thử cài bản release. Runner native QA vẫn
chỉ dùng devDebug.e2e và binary đã pin; xem tools/native_runner/README.md.

API và ảnh catalog đọc chung `AppConfiguration`; refresh token giữ key dev cũ,
staging/production có key theo môi trường. Dữ liệu local không được hứa chuyển
từ dev sang production. Android cleartext chỉ bật ở dev, tắt cả staging debug
và production. Không có bypass TLS hoặc tin chứng chỉ tự ký toàn cục.

## Chạy dev

Tại thư mục ecommerce_fe:

```powershell
flutter run --flavor dev --dart-define-from-file=config/dev.json
flutter build apk --debug --flavor dev --dart-define-from-file=config/dev.json
```

`pubspec.yaml` đặt default-flavor dev nên build/run Android không chỉ flavor vẫn
chọn dev. APK ở `build/app/outputs/flutter-apk/app-dev-debug.apk`. Điện thoại thật
không dùng10.0.2.2: tạo JSON dev riêng hoặc truyền API_BASE_URL dev có thể truy
cập được. JSON/--dart-define chỉ chứa cấu hình public; không đặt secret backend,
mật khẩu, refresh token hoặc khóa ký vào đó. Thay defines cần build/run lại.

## Chuẩn bị API staging/production

Chưa có URL HTTPS thật nên template để trống có chủ đích; không build ra app
tự trỏ localhost hoặc một host tưởng là thật. Tạo file riêng sau khi có Gateway
được triển khai và TLS hợp lệ:

```powershell
if (-not (Test-Path config/staging.json)) { Copy-Item config/staging.example.json config/staging.json }
if (-not (Test-Path config/production.json)) { Copy-Item config/production.example.json config/production.json }
```

Sửa API_BASE_URL thành URL HTTPS thật, kết thúc `/api/v1`. APP_ENV phải khớp
flavor. Hai file thực tế được Git ignore. Ví dụ cấu trúc (thay bằng domain thật):

```json
{"APP_ENV":"staging","API_BASE_URL":"https://staging-api.your-domain.tld/api/v1"}
```

```powershell
flutter run --flavor staging --dart-define-from-file=config/staging.json
flutter build apk --debug --flavor staging --dart-define-from-file=config/staging.json
```

Staging/production thiếu URL, dùng HTTP/localhost/emulator, chứa user:password,
query/fragment hoặc sai APP_ENV đều bị Gradle chặn trước Flutter compile/package/sign
và Dart kiểm tra lại. Kiểm tra này không chứng minh DNS/TLS/API server đã hoạt
động; cần smoke endpoint thật sau khi triển khai. DevRelease bị chặn để tránh
phát hành cấu hình emulator. Build release phải chọn staging hoặc production.

## Tạo upload keystore của bạn

Chỉ làm khi chuẩn bị phát hành; không dùng khóa kiểm chứng tạm hoặc debug key.
Nếu app đã được phát hành, dùng đúng upload key/quy trình Play App Signing đang
có thay vì tạo key mới tùy ý. Không gửi mật khẩu/key qua chat hoặc commit Git.

Nếu chưa từng phát hành, dùng keytool trong JDK (`keytool` phải ở PATH; nếu chưa
có, dùng đường dẫn `<JDK>/bin/keytool.exe`, xem JDK từ `flutter doctor -v`):

```powershell
New-Item -ItemType Directory -Force private-keys
keytool -genkeypair -v -keystore private-keys/neora-upload-keystore.jks -storetype JKS -keyalg RSA -keysize 2048 -validity 10000 -alias neora-upload
if (-not (Test-Path android/key.properties)) { Copy-Item android/key.properties.example android/key.properties }
```

Keytool hỏi mật khẩu tương tác; không thêm password vào lệnh hoặc shell history.
Trong android/key.properties riêng, điền storePassword/keyPassword đúng. Đường
dẫn storeFile tính từ thư mục file properties, ví dụ `../private-keys/...`;
Windows nên dùng forward slash. Key file/properties/private-keys đã Git ignore.
Sao lưu key và thông tin mở khóa ở nơi an toàn ngoài máy; không chỉ dựa vào Git
hoặc bản backup source. Đây là upload key khi dùng Play App Signing, không tự
thiết lập Play Console hay xuất bản ứng dụng.

Gradle cũng nhận cấu hình CI từ các biến:

| Biến | Nội dung |
| --- | --- |
| ANDROID_KEYSTORE_PATH | đường dẫn file keystore, ưu tiên tuyệt đối |
| ANDROID_KEYSTORE_PASSWORD | mật khẩu keystore |
| ANDROID_KEY_ALIAS | alias upload key |
| ANDROID_KEY_PASSWORD | mật khẩu private key |
| NEORA_SIGNING_PROPERTIES | tùy chọn đường dẫn file properties riêng thay android/key.properties |

Biến môi trường ưu tiên hơn properties. Inject password qua secret store CI,
không đặt trong workflow/source/JSON defines, không upload key/properties/logs
nhạy cảm vào artifact public. Chưa tạo/ghi khóa production trong đợt cấu hình.

## Build release

```powershell
flutter build appbundle --release --flavor production --dart-define-from-file=config/production.json --build-number=1
flutter build apk --release --flavor staging --dart-define-from-file=config/staging.json
```

Thay build-number phù hợp với bản đã phát hành; Android cần tăng versionCode
cho bản cập nhật. AAB production nằm ở `build/app/outputs/bundle/productionRelease/`,
APK ở `build/app/outputs/flutter-apk/app-<flavor>-release.apk`.
Khi đổi debug ↔ release, dùng Flutter CLI chuẩn và để tooling tái sinh plugin
registry; không thêm `--no-pub` vào lệnh release để tái dùng registry debug cũ.
Không sửa pubspec/cấu hình song song trong lúc build. Không sửa tay file
GeneratedPluginRegistrant.java hoặc đưa integration_test vào dependencies
production để né lỗi. Runner QA đã cập nhật để tái sinh debug registry sau release.
Release signing không có fallback debug. Thiếu file/alias/password, password
sai, alias androiddebugkey hoặc chứng chỉ Android Debug đều bị chặn. Kiểm tra
APK bằng Android SDK `apksigner verify --verbose --print-certs <apk>`; AAB dùng
Play Console/internal track khi đã cấu hình tài khoản. Không coi build thành
công là đã kiểm tra thanh toán/SMTP/backend production hay đã xuất bản.

## Giới hạn đợt này

- URL HTTPS thật và upload keystore production chưa có, nên chưa có APK/AAB
  phát hành thật. Artifact ký bằng khóa tạm chỉ là bằng chứng kiểm chứng, không
  được cài/phân phối. Không phục hồi dữ liệu đã mất từ sự cố runner trước.
- Dev/staging/production server, database, DNS/certificate, SMTP, CORS/rate limit
  và deploy pipeline cần chuẩn bị riêng. Không dùng DB chính làm staging.
- iOS chưa có Xcode schemes/signing cho các flavor; cấu hình Android này không
  chứng minh iOS đã build. Nếu làm iOS cần tạo schemes tương ứng trên macOS.

Theo hướng dẫn chính thức [Flutter Android signing](https://docs.flutter.dev/deployment/android)
và [Android flavors](https://docs.flutter.dev/deployment/flavors).
