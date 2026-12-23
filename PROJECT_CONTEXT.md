# Frontend project context

Updated: 2026-12-23

## Active follow-up: acceptance and missing management

Updated:2026-12-23. User requested app↔admin acceptance and missing admin features;
confirmed emulator first and keep existing inventory in Kho mặc định. Source work
and functional checks are complete; deploying the new main runtime is BLOCKED on
direct user approval, not on implementation. See frontend ACCEPTANCE_REPORT.md and
backend docs/admin-order-warehouse-api.md for the reviewable result.

Implemented: actor-scoped atomic UUID create/replay/recovery (Catalog V10/Order V7),
server-priced manual COD using the existing checkout/promotion/reservation/worker
pipeline, customer cart preservation, ADMIN/MANUAL_ORDER provenance. Catalog V11
backfills existing available/held stock into default without changing aggregates or
old history; warehouse balances/holds/append-only ledger/deferred conservation,
confirmed transfer/adjust and active-warehouse guards. Auth policy covers warehouse
routes and staff access to non-admin-prefixed order events/payment.

React integrates manual COD quote/review/create, warehouse CRUD/stock/holds/ledger,
role-aware menus/actions with session fences, and actor/form-scoped sessionStorage
receipt keys (no body/PII/token). Reopening/reloading recovers committed results;
changed body409, unknown result uses same key and offers lookup. Phone pattern
tested with Chromium's Unicode-sets regex. Vite proxy target is optional/default8080.

Observed checks:216 backend tests (0failed/errors/skips), including concurrency and
V10→V11 data-preserving migration;417 Flutter unit/widget tests;63 React tests,
TypeScript/lint/build pass. Flutter analyze clean.8 real HTTP E2E groups passed on
7 isolated services/5 DBs, including private photos/refund/review/session revocation.
CUA browser created a test COD through quote/confirmation, observed ADMIN event then
inventory confirmation, and checked available/held stock in default/secondary test kho.

Native full functional scenario PASSED in49sec on API35: real login/gallery,
selected-cart checkout, admin delivery/COD, native review/shop reply, native return/
recorded refund, support reply and inbox/read. Final log:
.dart_tool/admin-e2e/android-functional.log.417 unit/widget tests remain green;
latest Flutter analyze clean. Capture-mode repeats had AVD disconnects/termination;
removed the unsupported screenshot/surface hooks from flutter-test functional mode,
and the latest run passed with emulator still connected. No images exported; do
not use the obsolete pull-screenshots.cjs. No physical phone/iOS/native-picker QA.
Real FlyToCart ParentData error fixed with Stack and a regression test. Test code
waits for enabled actions, scrolls lazy lists and creates a fresh campaign per order.

IMPORTANT Windows: Dart uppercases env keys. Use ORG_GRADLE_PROJECT_NEORA_E2E=true
for test .e2e package; old mixed-case property alone produced base-package APK.
Uppercase alias is implemented and verified with aapt. Earlier emulator tests used
base package; do not claim all emulator app data unchanged. Normal lib/main.dart
APK has since been rebuilt, verified as com.ecommerce.app.ecommerce_fe / NÉORA, API
10.0.2.2:8080, installed on the test AVD preserving app storage via -r. E2E package
removed; AVD gracefully stopped. Deliver build/app/outputs/flutter-apk/app-debug.apk,
never the credential-bearing ignored test APK. Matching checksum sidecar restored.

Main DBs have NOT been upgraded: Auth7/Catalog9/Customer8/Order6/Notification5.
New source expects Catalog11/Order7 (38 migrations/64 physical tables total).
Automatic approval review rejected replacing7 main JARs/applying migrations because
direct rollout approval was missing. DO NOT bypass or rerun upgrade-main.ps1 before
explicit approval. All5 main backups were restored and matched every schema/table/
row; located .dart_tool/admin-e2e/pre-upgrade-backup. Main JARs remain unchanged.
Host reboot at14:24 stopped old main services and emulator; main8080–8086/5174 were
not restored by this task. Before approved rollout, refresh backup/state as needed.

E2E services8280–8286, Redis6391 and Vite5274 were restored after reboot, by exact
manifest/OID/container/PID guards. Test DBs/topic/group unique to run. Secrets/fixtures
live only in ignored .dart_tool/admin-e2e/runtime/*.private.json; NEVER print them.
Read runtime/manifest.json for current identities. Test AVD Android_15_Test uses
emulator-5572, software SwiftShader/Vulkan off; check actual process before actions.
Latest emulator.json records Stopped/NormalApkInstalled/TestPackageRemoved. Test
backend/Vite remain available for review until approved main rollout and cleanup.

All external edits used explicit file lists and current-content/hash guards; no tree
copies, agents, resets, seeds, commits or PRs. Preserve unrelated dirty work. Backend
Git reads need escalation in this sandbox; disable optional locks. Admin has no Git.
ERD preview generated from E2E at .dart_tool/admin-e2e/erd-preview; main ERDs unchanged.

Current follow-up changed paths in this project: android/app/build.gradle.kts; lib/core/widgets/fly_to_cart_animation.dart; pubspec.yaml/lock; integration_test/app_admin_acceptance_test.dart; test/fly_to_cart_animation_test.dart; ACCEPTANCE_REPORT.md; README.md; PROJECT_CONTEXT.md.

Next after approval: verify identities/artifact hashes/current DB versions, refresh
verified backup, load7 tested JARs and3 additive migrations, health/integrity/schema
checks, update canonical ERDs/main runtime metadata, then clean up only tracked E2E
resources by identity/OID guards. No money transfer, real customer messaging, external
push, bank/carrier integration or automatic restock was performed.

Repository: D:\app\admin\AndroidStudioProject\ecommerce_fe
Backend: D:\app\srcvscode\ecommerce_be (separate Git repo/handoff)
Admin: D:\app\srcvscode\ecommerce_admin (separate, not a Git repo)

## Current objective and result

User authorized missing backend admin APIs and connecting the existing React UI,
preserving NÉORA and purchasing logic. No Firebase/FCM/APNs; user chose in-app
notifications first. Implemented internal platform scope in backend/admin; see
their handoffs, ecommerce_be/docs/admin-platform-api.md and admin/docs/api-coverage.md.
No automatic payments/carriers/refund/restock, external push or fake analytics.

Admin now supports independent categories/tree/order/visibility; public catalog
upload/consent/gallery/archive; real registered customers/OWNER notes/profile/lock;
staff scopes and session revocation; banners/config; review moderation/shop reply;
private support tickets; draft/confirm/send/cancel in-app campaigns; constrained
promotion/sale edit/archive; order notes; actual COD/refund reports and audits.
Original full products/variants/stock, events/COD and manual returns remain.

This app integrates new public content and owner support:
- PublicProductImage handles assets, HTTP(S), relative catalog paths without
  Bearer; used throughout product-bearing Home/shop/details/cart/order/wishlist
  and related widgets. Main still uses the configured API origin.
- storefront_providers.dart reads anonymous gallery/banners/config. Detail uses
  server gallery order/dedup with legacy fallback and retry; Home shows active
  banners and existing product/category/help/delivered-order navigation. No
  banner click telemetry enabled and no invented CTR/impressions.
- RemoteSupportRepository + supportApiRepositoryProvider are distinct from the
  existing demo Stylist supportRepositoryProvider. New provider derives from
  RemoteProductRepository.api, main's Stylist mock override remains separate.
- Help Center API mode opens list/new/thread/reply ticket screens with optional
  owned order, topic/message, up to5 real ATTACHMENT picker uploads and private
  snapshots. UUID per payload, busy/PopScope, session fences/keyed content,
  pages/refresh/retry; private photos use authenticated bytes. Fixed pagination
  overflow at320px/150% text. Demo mode keeps Stylist.
- Remote reviews map shopReply into existing sellerReply UI. Admin PROMOTION
  inbox entries map to promotion tab without order reference; isAnnouncement
  opens complete scrollable text/read dialog. Other order/demo actions unchanged.

## Verified checks and outputs

App analyze clean; all416 Flutter tests pass (previous408 +8 content/support/
announcement cases). Includes URL/gallery/UUID/Bearer/session fencing, real thread
reply, promotion detail/read and320px/150% form tests, plus full prior regressions.
Backend205 tests0 failures/errors/skips; React admin55tests/typecheck/lint/build
pass. PostgreSQL test DBs disposable; HTTP boundaries loopback/fixtures.
No real business order/price/stock/refund/customer inbox writes for acceptance.

Outputs: build/app/outputs/flutter-apk/app-debug.apk and build/web (JS), web
API_BASE_URL=http://localhost:8080/api/v1; APK default10.0.2.2:8080/api/v1 for
Android emulator. Debug APK only; no install/physical-device/iOS verification this
turn. SDK XML and optional WASM-dry-run dependency warnings do not prevent these
builds. Do not claim WASM support.

Normal7 backend services on8080–8086 reloaded with additive migrations, seed flags
false/inventory0; final Auth post-lock permission check also reloaded. Health UP.
Private new Gateway routes401/403 anonymously; public banners/config/categories
200/no-store. Vite http://localhost:5174; NÉORA title/live nav. Browser checked
new Storefront/sign-in and no warn/error logs. No real ADMIN write acceptance.

Ignored .dart_tool/admin-platform* has staging/backups/logs, runtime pids/artifact
hashes, proxy smoke/test/schema metadata. Actual backend/admin directories are
authoritative; never blindly recopy stale staging. Prior returns/media/admin logs
retained. No agents/commit/PR/external publication. Approval-quota interruption
resolved on user continuation; no current blocker. Required clean-code-context
skill absent at repository/Codex-home paths; supplied workflow followed directly.

## Stable behavior and user preferences

main.dart overrides real Auth/Product/Cart/Address/Wishlist/Checkout/Order/
Notification/Media/ReviewApi/ReturnApi. Local mock wallet/payment/Stylist/history
remain previews; never label as real transactions/staff. Home has labeled sample
fallback; API shop search errors/retries instead of showing sample results.

ApiClient refresh secure storage/restoration is nonblocking/deduplicated with
session-version/late-response/serialized-write fences. Registration does not adopt
returned tokens; unused-session revoke is background. GET supports auth=false
for public storefront/gallery. Keep all owner fences and private byte handling.

Cart products scroll, individual selected lines and fixed totals. Checkout sends
selected cartItemIds, displayed quoteFingerprint and exact item revisions;409
refreshes and asks reconfirmation, no silent commit. Unselected/unavailable rows
stay removable and unpurchased. Pending UUID lookup prevents duplicate COD. Voucher
picker uses actual server quote/eligibility. Compact checkout starts with address;
fixed total/Place Order, upper content scrolls, keyboard/SafeArea/busy guards.

Profile MUST keep exactly4 shortcuts in ONE horizontal row: Chờ xác nhận,
Chờ lấy hàng, Đã giao hàng, Đánh giá; history tabs1,2,4,4. Keep Xem tất cả.
User rejected grid/progress card/six-item alternatives. Preserve Home lower
sections, bottom icon/dock fixes and previous responsive corrections.

Order events/COD cards independently load/retry; delivered never means verified
collected and legacy_unverified stays honest. No fake ETA/tracking/collection.
Private JPEG/PNG uploads<=8MiB/normalized1600px with owner quotas. Android lost
picker recovery is explicit/original-owner; Profile > Ảnh của tôi. Prior API35
native test opened/cancelled Photo Picker, camera/iOS still unverified.

Reviews require owned delivered variant, real rating/pages/helpful/author delete,
explicit consented public photo copies, no demo coin reward. Hidden/pending reviews
and new public-photo reads suppressed. Returns require owned delivered exact
variant/quantity and30days from authoritative event, private evidence/status audit/
submitted cancellation. Bounded prorated-goods refund excludes shipping; manual
external refund/exchange records only, no transfer/pickup/restock/reservation.

Catalog earlier expanded8->33 with25 products/90 stocked variants; original8
also have3–4 distinct bundled views. Source tools/catalog, assets/images and
bundled_product_images.dart fallback. Backend resolves imported UUID variants by
product/size/color; don't reseed/rewrite balances. NÉORA icon/splash sources in
tools/branding/README.md replace Flutter defaults, require rebuild/reinstall.

## Remaining and next step

Dedicated-test-data real-ADMIN/native acceptance of images, banners, ticket and
inbox campaigns. Phone push/scheduling remains deferred by user preference.
Still outside scope: online payments/webhooks, loyalty/coins, manual admin orders
with reservation invariants, multiwarehouse, outfit CMS, traffic/funnel/cost/profit/
bank reconciliation, automatic carrier/refund/restock, real-time chat/AI stylist,
account deletion/2FA, complete English and production deployment/retention policy.
Track FRONTEND_API_STATUS.md/FRONTEND_ROADMAP.md. Preserve unrelated dirty work;
saved context grants no external action.
