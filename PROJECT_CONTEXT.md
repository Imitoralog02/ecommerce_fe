# Frontend project context

Updated: 2026-12-19
Repository: D:\app\admin\AndroidStudioProject\ecommerce_fe
Backend: D:\app\srcvscode\ecommerce_be (separate project context)

## Current objective and result

Completed alternate galleries for all 8 original products: each now has its
original cover plus 2 distinct reference-matched AI illustrations (3 images per
product). Used imagegen skill/built-in image generation, inspected all originals
and all 16 generated images for consistent product appearance and different
camera angles. Full files are in assets/images/legacy_gallery (16 PNGs); originals
are unchanged. These are AI illustrations for the demo, not new real photographs.
All 33 products now have 3–4 images, 119 distinct file contents across catalog.

Added core/media/data/legacy_product_images.dart and product_gallery_resolver.dart.
Connected old gallery constants in mock_product_repository.dart, spread into the
bundled API gallery mapping, and retained them in tools/catalog/build-catalog.mjs
so regeneration cannot drop them. Resolver enriches missing/empty galleries in
API catalog data, order-line products, and old saved snapshots; preserves explicit
nonempty galleries. Registered the new asset folder in pubspec.yaml. Updated
tools/catalog/README.md for source/provenance and current counts.

Verification: flutter analyze --no-pub clean; all 161 Flutter tests passed. Gallery
tests cover all 119 unique file contents, 8 legacy API/snapshot cases, thumbnail
and swipe selection, and genuine single-image fallback. flutter build apk --debug
--no-pub passed; APK ZIP contains all 16 new PNGs plus the 95 catalog WebPs. No database or
backend source changes in this follow-up. Existing unrelated dirty work remains.
Next: run/install rebuilt app to load the new galleries; no backend reseed needed.

## Previous 25-product expansion

Added 25 products (33 total) with 95 distinct bundled WebP photographs (3–4 per
new product) sourced from DummyJSON. tools/catalog/README.md records provenance,
fixture regeneration and additive PostgreSQL import. New mock data lives in
expanded_product_catalog.dart; product/media paths agree with the live local DB.
ProductEntity.imagePaths/galleryImagePaths, API mapping, copyWith and local codec
preserve/deduplicate the gallery. API imagePaths takes precedence; otherwise the
app resolves bundled alternate views by the API cover path. No backend API/schema
change was needed. ProductDetail now supports synchronized swipe/thumbnail image
selection and actual counts; no four-copy placeholder strip. At that point the
original 8 had one source photograph; their galleries are now completed above.
Added the new T-shirt category to Shop and filter sheet.

Started Docker Desktop (local infrastructure containers resumed), imported the
25 new IDs/90 variants with stock 20 each into ecommerce_catalog. Verified
original 8 product rows and original variant stocks were unchanged. Import is
transactional and additive; a second run inserted 0 and retained 33 products,
90 new variants/1800 total new stock. Do not reset/reseed this populated DB.
Ran existing Catalog service JAR temporarily on loopback :8382; GET products
returned 33 total/25 new; detail cover matched asset path. Stopped only that
temporary process; normal Gateway/services were not started. Docker remains up.

Changed model, mock catalog, API DTO mapping, local codec, product detail, asset
registration, Shop/filter category, and tools/catalog fixtures. Added
test/product_gallery_test.dart (4 tests: distinct asset bytes, API/local gallery
mapping, copy/legacy compatibility, thumbnail/swipe and single-image fallback).
Updated the old Flash Sale test to allow ordinary catalog products outside its
existing 8 offers. Latest checks: flutter analyze --no-pub clean; all 160 Flutter
tests passed. flutter build apk --debug --no-pub passed; inspected the APK ZIP
and confirmed all 95 new gallery assets are packaged. No commit/PR or
physical-device run. Prior unrelated dirty API/auth/checkout work remains.
Next: rebuild/run app to load new asset bundle; launch normal local backend
services for device testing as needed.

## Previous Profile layout correction (keep this layout)

Latest user correction: Profile order shortcuts must show exactly FOUR items in
one row: "Chờ xác nhận", "Chờ lấy hàng", "Đã giao hàng", "Đánh giá".
Updated profile_screen.dart accordingly, removed the shipping/cancelled shortcuts
and their unused count parameters. The four items route to history tabs 1, 2,
4, 4 respectively; both delivered/review counts use delivered orders. Keep the
existing "Xem tất cả" link. Do not reintroduce the rejected grid, progress card,
or six-item row. Other history statuses remain available via "Xem tất cả".

Updated test/profile_order_overview_test.dart for the four labels, one-row
alignment at 360 px, and pickup/review routing. Latest verification: both tests
in that file passed, flutter analyze --no-pub passed, git diff --check passed.
Earlier narrow-screen fixes in order_history_screen.dart and
order_detail_screen.dart remain. Prior full suite had 156 passing tests; it
was not rerun for this small layout correction. No live backend, physical-device
run, commit, or PR. Existing API/auth/checkout edits remain. Next: visually check
the four-item row on a device if requested.

## Previous registration and startup work

Fix successful registration being reported as failure, and startup waiting for
session restoration. Registration now uses ApiClient.registerAccount: POST succeeds
without accepting/persisting the returned tokens; unused refresh token revocation
runs independently with handled errors and cannot clear a subsequent login.
Actual registration errors still propagate. No backend API changes required.

main no longer awaits restoreSession. NeoraApp starts restoration after the first
frame through AuthViewModel; successful restoration updates auth state, refreshes
session-bound providers and loads the profile. Offline startup stays usable as a
guest and retains the saved refresh token; invalid tokens clear the local session.
Secure-storage read failures do not prevent displaying the app. Restoration is
deduplicated. Session versions fence late reads/refresh/login and old protected
responses against newer explicit login/logout/registration. Secure-storage writes
are serialized so a late write cannot reintroduce a token after logout.

Changed main.dart, core/network/api_client.dart, remote_repositories.dart,
features/auth/presentation/viewmodels/auth_viewmodel.dart, this handoff, and new
test/auth_startup_regression_test.dart (16 regression tests). Prior checkout/cart/
wishlist fixes retained. Staged current source: flutter analyze --no-pub passed;
all154 Flutter tests passed. Tests use delayed/simulated HTTP/storage and widgets;
no live account/order/database mutations or physical-device run performed.
Source application is hash-guarded against the current dirty frontend checkout;
no commit/PR requested. Staging/originals are outside this project in the backend's
ignored .local-runtime. Next: restart app and exercise normal login/startup against
the local backend when requested.

## Previous checkout/cart/wishlist fixes

Fix checkout, wishlist and cart against the current PostgreSQL backend API.
Frontend started clean at ee407b94ff265af0490ade6203f97c3154fbb74b.
No backend code/database changes are required by these frontend fixes.

CheckoutQuote retains the server quoteFingerprint; PlaceOrderUseCase passes the
displayed quote into CheckoutRequest. RemoteCheckoutRepository submits this exact
fingerprint and each cart item's revision; it no longer requests and silently
accepts another quote immediately before POST /orders. Existing pending request
lookup/abandon/idempotency behavior remains in place. HTTP 409 refreshes the cart
and quote, displays a confirmation message, and waits for a new explicit submit.
Quote requests have generation checks and a loading flag to reject stale replies
and prevent submission while quoting. Retry is available in the checkout UI.

CartItemEntity carries revision (legacy default 0) and available (legacy default
true). Successful cart refresh clears earlier sync errors when no newer mutation
is pending. Unavailable rows remain removable, are excluded from purchase totals and
cannot change quantity or proceed to checkout. The domain use case and remote
repository also reject unavailable rows. Fresh cart data read during checkout is
shown in CartViewModel. ProductEntity.isAvailable represents wishlist availability;
missing wishlist products retain their backend productId and an unavailable row
instead of being parsed as a null product. The row exposes deletion, no purchase
or detail navigation. A request/network failure preserves cached data rather than
turning it into unavailable products. Added Vietnamese/English availability labels.

## Changed areas and verification

- core/network/api_models.dart and remote_repositories.dart.
- Cart item model, CartViewModel and CartScreen.
- Checkout quote/use case, CheckoutViewModel and CheckoutScreen.
- ProductEntity, WishlistScreen, ARB files and generated localization code.
- test/api_integration_test.dart updated for the new checkout contract;
  test/backend_contract_regression_test.dart adds 11 tests covering DTO mapping,
  exact fingerprint/revision requests, HTTP 409 confirmation, quote races/loading,
  unavailable cart changes and wishlist/cart deletion UI.
- Staged current source: flutter analyze --no-pub passed; all 138 Flutter tests
  passed, including existing lost-response COD recovery and layout checks.
- Tests use simulated API responses and widget tests; no live order/account/data
  mutations were performed. No physical device/backend end-to-end run performed.

## Constraints and next step

Preserve unrelated user work and never print local tokens/secrets. Backend API
contract is docs/flutter-api-contract.md in the backend checkout. Keep contexts
separate. clean-code-context SKILL.md was absent in this repo and Codex home;
followed the user-supplied workflow directly. External frontend writes need the
tool environment's applicable approval.

Prior backend follow-up: run the app against the normal local backend and check
updated-price confirmation and inactive-product removal using disposable test
data if requested. Registration and startup follow-ups are summarized above.
No commit/PR requested.
