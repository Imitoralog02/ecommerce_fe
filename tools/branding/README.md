# Nhận diện ứng dụng NÉORA

Logo chữ N theo phong cách thời trang tối giản, xanh ô liu `#566349` trên nền kem
`#FAF9F6`. Ảnh gốc được tạo bằng **imagegen built-in**, không dùng CLI/API fallback.

- `assets/branding/neora-mark.png`: bản gốc nền trong suốt, giữ nguyên đầu ra AI.
- `assets/branding/neora-app-icon.png`: icon vuông 1024 px, nền kem, không alpha.
- `assets/branding/neora-launch-lockup.png`: biểu tượng và chữ NÉORA, dùng trong
  phần khởi động Flutter và làm nguồn bố cục splash native.

Các icon cũ đã được thay ở Android, iOS, macOS, Windows và web. Script xuất chỉ
cắt phần đệm trong suốt, đổi kích thước và ghép nền; không sinh lại thiết kế.
Wordmark NÉORA được dàn bằng font NotoSerif có sẵn trong dự án.

## Tạo lại tài nguyên

Cần Python 3 và Pillow (`python -m pip install Pillow` nếu máy chưa có):

```powershell
python tools/branding/generate_assets.py
```

Android có icon legacy ở 5 mức DPI, icon adaptive từ API 26, lớp monochrome từ
API 33, splash bitmap trước Android 12 và theme splash riêng từ API 31, gồm cả
night mode. Vùng artwork adaptive được giữ trong vùng an toàn của
[Android adaptive icons](https://developer.android.com/develop/ui/compose/system/icon_design_adaptive).
Splash API 31 dùng cấu hình
[Android SplashScreen](https://developer.android.com/develop/ui/views/launch/splash-screen).

iOS dùng AppIcon không alpha và LaunchScreen storyboard có nền kem, ảnh 216 pt
ở giữa. Web có favicon, PWA icons/metadata và loader NÉORA tự gỡ khi nhận sự kiện
`flutter-first-frame` (đã đối chiếu mã engine Flutter 3.44.0 đang cài).

Phần chờ đọc tùy chọn local dùng `NeoraLaunchScreen`. Khi đọc xong, app chuyển
ngay sang onboarding cho lần đầu hoặc màn chính cho người đã xem onboarding;
không thêm bộ đếm hay thời gian chờ quảng bá. Các luồng phiên đăng nhập giữ nguyên.

Icon/splash native cần **build và cài lại ứng dụng**; hot reload không thay được
tài nguyên launcher của bản đã cài. `adb install -r` giữ dữ liệu ứng dụng hiện có.

Đã xác minh 329 Flutter tests, phân tích mã, build APK Android và bản web JS.
Đã cài và quan sát splash NÉORA → trang chủ trên máy giả lập Android API 35,
ảnh kiểm tra ở `build/branding-preview/`. iOS/macOS/Windows có tài nguyên tương
ứng nhưng chưa được build native trong phiên làm việc trên Windows này.

## Prompt tạo ảnh cuối cùng

> Create one production-ready app logo symbol for NÉORA, an elegant Vietnamese fashion shopping app. Brand palette: deep olive green #566349 on transparent background. Design a single distinctive uppercase N monogram with refined modern serif geometry, a graceful diagonal stroke suggesting a folded silk ribbon, crisp clean silhouette and medium sturdy strokes that remain clear at 24 px. Timeless editorial fashion identity, understated, calm, premium. The monogram must occupy the central 60% of a square canvas with generous transparent padding for adaptive launcher safe area. Exactly one isolated solid olive monogram on genuinely transparent background. No wordmark or other letters, no tagline, no border, no outer rounded square, no leaf, no hanger, no shopping bag, no extra ornaments. Completely flat 2D, no gradients, no shadows, no metallic rendering, no texture, no mockup. Output a high-resolution square PNG suitable as the actual source artwork for launcher icons and a native splash screen.
