# Frontend project context

Repository: D:\app\admin\AndroidStudioProject\ecommerce_fe

## Latest task: seven dev services updated and native Auth/catalog accepted

User requested updating seven dev services and native login/register/catalog
while preserving normal app/local data/current sessions. Backend now runs new
immutable JARs from backend .local-runtime/dev-rollout/jars-new, all7healthUP.
No Flutter runtime or Android package/flavor/signing change. Added only native
integration_test/dev_backend_auth_smoke_test.dart and test/auth_terms_interaction_test.dart.
Native main.dart/real APIs on emulator5554 using tracked pinned .e2e wrapper:
8 checkpoints pass: guest real Home/detail, purchase login gate, existing QA
CUSTOMER login/profile, secure refresh restore with new ApiClient, registration
success+login form, new QA login/profile, product consistency after login.
Normal UID10213/install metadata/all8 persistent-file digests unchanged globally
and across3 native runs; dev APK restored, only QA removed. Never plain flutter
test integration_test, no normal reinstall/force-stop/data restore/token extraction.

Two first runs failed due test transition timing and toggling preselected consent
off, not app/backend defects. Fixed test and1 widget checkbox/label test passes;
targeted analyzer clean.435 prior app tests are historical, not rerun this task.
Final native evidence .dart_tool/android-integration/runs/20261226T001205Z-ffdf4b4b,
all flags true/TestExitCode0 and8 checks. Private artifacts contain QA credentials,
never publish. Backend ignored .local-runtime/dev-rollout has global preservation,
fresh verified5-DB backup, immutable jars, old access+refresh canary proof and
actual CORS/body/isolated-IP rate smoke. Existing users/carts/business data intact.
An existing OWNER session naturally rotated via admin; normalized old-row hash
and active successor verified, no OWNER token read or revoke. Only new test
sessions revoked. One registered QA customer classified in3 reporting DBs;
BUSINESS customer/order counts unchanged, no orders/payments/cart writes.

Fixture E2E_REGISTER_EMAIL is single-use; create a fresh QA address before next
registration run, classify explicitly after creation. Do not reuse old fixture
blindly or extract normal app tokens. No app source fix/deploy or production
deployment. Backend docs/dev-backend-rollout.md is canonical. No agents/commit/PR;
clean-code-context absent, direct continuity followed, unrelated dirty work kept.
Remaining production infrastructure/secrets/SMTP/ops/CI, as backend roadmap.

## Previous task: environment configuration and release signing templates completed

User has no HTTPS staging/production endpoints or upload keystore; requested
templates and setup instructions. Completed client/build configuration only;
no deployment, production key generation, database changes or app install.
Flutter uses APP_ENV/API_BASE_URL defines and dev/staging/production flavors.
Dev preserves base package and refresh storage key; staging uses .staging.
API/images share origin; nondev HTTPS/nonlocal and matching env required.
Cleartext dev only, devRelease blocked, release has no debug signing fallback.
Ignored key.properties/ANDROID_* secrets provide separate upload signing.
Admin Vite modes validate API/page HTTPS, same-origin /api/v1 deployment default,
server-only API_PROXY_TARGET, separate nondev session storage keys.

Observed checks:435 Flutter tests/analyze,9 runner guard tests,138 admin tests,
lint/TS/staging+production builds pass;13 Gradle env/URL/signing matrix checks.
Real devDebug/stagingDebug and productionRelease builds pass. Temporary release
certificate verified via apksigner, cleartext/package metadata checked; temporary
key removed, artifact not installed or for distribution. QA debug build after
release restores integration_test registry and normal dev APK hash. Standard
Flutter CLI regenerates plugin registry; no SDK/generated source workaround.
Normal emulator UID10213/all8 file digests unchanged; legacy APK untouched.
No normal-app stop/uninstall/reinstall. Native business checkout not rerun.

Canonical docs/environments.md, backend docs/environments-and-android-signing.md.
Evidence backend ignored .local-runtime/environments, exact-file hash guards;
unrelated dirty work preserved. No agents/commit/PR. clean-code-context absent,
direct continuity rules followed. Remaining: actual HTTPS endpoints/upload key,
staging device smoke, deployment/backend hardening/SMTP/ops/CI; iOS schemes and
signing require macOS and are not covered by this Android verification.

## Previous task: safe Android native runner fixed and verified

User authorized preventing Flutter tests from removing normal app/session/data.
Root cause verified in Flutter3.44 SDK source: integration test caches normal
ApplicationPackage before QA rebuild, then cleanup uses stale normal ID. SDK,
Gradle/flavors/application ID and main app source remain unchanged this task.

Added tools/run-android-integration.ps1, tools/native_runner/{NativeRunner.psm1,
runner_tests.ps1,README.md}, test_driver/android_integration.dart and
integration_test/runner_isolation_test.dart. Runner prebuilds .e2e, verifies exact
package/activity via aapt, pins private APK read-lock and invokes official
flutter drive --use-application-binary so launch/stop/uninstall use same QA ID.
Restores normal APK/sidecar before drive, child-only QA build property, project
lock, emulator-only/fresh QA checks and QA-literal cleanup in finally. Before
run: capture normal UID/install/path and persistent-file SHA256 manifest, save
private tar. After pass/fail: compare same identity+all persistent files.
Wrong supplied normal APK is rejected before any ADB call. No normal app
stop/uninstall/reinstall/data restore or backup-token extraction in this task.

Verified on emulator5554:9 PowerShell guard tests pass; genuine normal APK
rejection preserves data; native local prefs+FlutterSecureStorage probe passes
(exit0) and intentional native failure returns exit1. Both clean only QA and
normal app UID10213/install metadata/all8 persistent-file hashes remain exactly
same as global baseline before both runs. Normal APK SHA256 unchanged:
42B509F40E85CC0F6E726EEEB4840BDEA4F65C0CA944B570A1D86162B1630216.
Only normal package remains installed. No backend calls, login, orders or DB
writes; no new checkout acceptance in this task. Flutter analyze passes; prior
430 app tests are historical, not rerun because app runtime source unchanged.
Native probes test package isolation/local and secure storage; normal app is
currently guest, so this is not a new authenticated refresh-token round trip.

Use pwsh tools/run-android-integration.ps1; default local isolation probe.
For business tests supply explicit Target and approved DefinesFile/fixtures.
Never plain flutter test integration_test on a user AVD; ordinary flutter test
unit/widget workflow unchanged. Old known wrappers disabled; use new tracked
wrapper. Runner guard suite added to existing CI. Before/after/result/logs/APK
and private app backup under ignored .dart_tool/android-integration/runs; NEVER
publish those artifacts. Tar lacks OS Keystore, so prevention is primary and
backup does not promise recovery after uninstall. Host force-kill/power loss
may leave QA installed; inspect last evidence before a new run, no auto wipe.

Canonical guide tools/native_runner/README.md, backend docs/native-runner-isolation.md.
Backend .local-runtime/native-runner has sanitized final verification and logs.
Preserved unrelated dirty changes; exact-file SHA256 staging. No agents/commit/
PR or SDK edits. clean-code-context absent; supplied continuity rules followed.
Next: remaining P2 release/operations; future native tests use tracked wrapper.

## Previous task: native checkout after P1 accepted; two defects fixed

User requested real Android QA checkout and frontend/backend synchronization.
Fresh5-DB backup restore/verify in backend .local-runtime/post-p1-checkout.
Current main.dart/repositories tested on emulator5554, actual Gateway8080,
dedicated classified CUSTOMER QA buyer run d620443f367f. Two public products
outside original cart: prod_catalog_163 S/Họa tiết399000 and164 S/Xám429000.
Guest Home+login gate, UI additions/quantity/selected-only cart, standard0/
express30000, rejected invalid coupon, exact server quote/fingerprint, rapid
double tap, single429000 COD confirmation, cart cleanup/stock20→19, order
detail/events and native cancellation/COD VOID/stock19→20 all passed1m04s.

First native run exposed success plus false failure Snackbar on rapid second
tap, and no cancel button for CONFIRMED (backend allows PENDING/CONFIRMED plus
PENDING/RESERVED stock). Fixed CheckoutScreen entry guard and API-derived
OrderEntity.cancellationAllowed/canCancel, used by OrderDetailScreen. Backend
remains authoritative and unchanged. Four regression tests added,35 lifecycle/
inventory combinations; all430 Flutter tests, analyze and normal APK build pass.
Paths: lib/features/checkout/presentation/views/checkout_screen.dart,
lib/core/network/api_models.dart, lib/features/orders/domain/entities/order_entity.dart,
lib/features/orders/presentation/views/order_detail_screen.dart,
test/checkout_submission_regression_test.dart and integration_test/post_p1_checkout_test.dart.

Independent API checks confirm original cart IDs/quantity/revision, address and
all previous QA orders unchanged. Two new cancelled/VOID orders retained (first
cleanup via QA API, second UI), no collection/shipping. Restored5 reference DBs
compare69 old tables:0 missing/changed rows; integrity/ledger/holds/payment pass.
BUSINESS remains2 orders/COD0 and same order digest; QA4→6 orders/COD130000.
No OWNER tokens/password/permission changes, backend deployment/migration or seed.

IMPORTANT actual runner incident: despite .e2e APK, Flutter cleanup removed the
normal package using base application ID. Local normal-app session/preferences/
history were lost; user informed. No local backup available, do NOT claim
storage preserved or restore from old APK. Backend data preserved independently.
Normal APK rebuilt/reinstalled, .e2e removed, fresh onboarding skipped and Home
observed as guest. Login is required again. Normal SHA256
42B509F40E85CC0F6E726EEEB4840BDEA4F65C0CA944B570A1D86162B1630216.
Do not reuse suffix-only runner on an AVD with user app until correct Flutter
lifecycle package resolution/flavor isolation and app-data backup are in place.
Native test's guarded main-write opt-in is not a package cleanup safeguard.

Canonical result: backend docs/post-p1-checkout.md. Evidence ignored under
backend .local-runtime/post-p1-checkout. No agents/commit/PR. clean-code-context
skill absent; user-supplied continuity workflow followed. Next priority: runner
isolation before future native tests, then remaining release/operations P2.

## Previous task: five P1 fixes completed

User authorized all five P1 fixes, Auth first. Backend Auth now commits account
and session atomically; password reset increments security_version and revokes
refresh, with user-row locking before login/refresh to prevent reset races.
Home uses real public catalog without waiting for session restoration or sending
Bearer; failed reload retains only previously successful data. History stores
up to50 real snapshots on device, revalidates catalog, tolerates offline data,
removes hidden products, migrates old IDs and fences late responses after clear.

Reports/order search/CRM use BUSINESS/QA/ALL, default BUSINESS. Additive AuthV9,
OrderV8, CustomerV9 reporting.test_accounts classifies exactly two dedicated QA
CUSTOMER accounts across3 DBs, not name patterns. BUSINESS2 orders/COD0 and
QA4 orders/1 delivered/COD130000/refund100000 are current all-time totals;
period filters still apply. All old evidence/financial/audit rows retained.

Checks: Auth36+Order65+Customer62=163 backend tests/no skips, Flutter426 tests
and analyze/debug APK pass, Admin105 tests and TS/lint/build pass. Fresh5-DB
backup restored/verified, old66-table rows compared: no missing rows, all old
account/business/money/stock/audit data unchanged. Only normal session changes.
Auth8081/Order8084/Customer8086 deployed new JARs with guarded PID/start/hash;
other4 processes retained. All7 UP, admin5173 proxy matches Gateway. CUSTOMER
report403 and anonymous401 verified,33 public products, QA fixtures hidden.
Normal APK install-r on emulator5554 preserves storage/session; native Home
visible. No full native checkout rerun after P1, no physical/iOS test; no OWNER
session extraction/reset. Main report totals verified SQL, controller/React
contracts tested in isolation, not new live OWNER report visual acceptance.

Canonical evidence: backend docs/p1-fixes.md and ignored .local-runtime/p1-fixes.
No agents/commit/PR. No old runtime manifest reuse. clean-code-context skill
absent at supplied paths; directly supplied continuity workflow followed.
Next scope: remaining P2 release/operations work in backend prioritized-roadmap.

Changed lib/main.dart, core/network/remote_repositories.dart, Home viewmodel/
screen, history repository contract/viewmodel/screen and new shared_preferences
history repository. Tests: guest_browsing, home_catalog_regression and
recently_viewed_persistence. Device-local history is public product data; final
checkout still uses backend quote/stock. Demo preview providers retained.
APK SHA256 ED0AB3894AB3FCFEAEADC3595B8915798E5D5E64A3F8F097FD3464942C4EC0B4;
normal debug app, no QA fixture defines. Preserve unrelated dirty changes;
exact-file SHA256 staging in backend .local-runtime/p1-fixes/frontend-manifest.
No server multi-device history sync in this scope.

## Previous task: four admin acceptance groups completed

All4 requested groups now accepted on main. User performed staff writes in
OWNER UI; automated checks used only existing QA other account credentials via
Gateway8080, never OWNER tokens or database permission writes. Main sequence:
CUSTOMER→SUPPORT→CATALOG→OPERATIONS→CUSTOMER. SUPPORT ticket/voucher allowed,
staff/stock/banner/report/order-create denied; CATALOG stock/banner allowed,
support/voucher/report/staff denied; OPERATIONS report allowed, stock write and
support/catalog/staff denied. Prior ADMIN access tokens were still unexpired
and immediately returned401 after each change/revoke, including remote service
policies. Old CATALOG/OPERATIONS refresh tokens also returned401. Fresh CUSTOMER
can read /me and public config; all7 representative admin routes return403.

Post-revoke Auth backup restore comparison passed: same QA account enabled as
CUSTOMER; only security_version(+4)/updated_at changed. All3 other accounts,
including OWNER, exactly unchanged. Audit has exactly grant SUPPORT, change
CATALOG, change OPERATIONS, revoke, all performed by active OWNER. Temporary
reference DB removed by exact name/OID guard. No persistent QA admin access.

Other3 groups verified earlier in this task remain complete: QA stock transfer2
out/back (default9→7→9, QA0→2→0, held0); voucher100000→99000 and one sale90000,
same-key retry/cancellation/paymentVOID/restored quota+stock/cart; QA banner
draft→public HOME/9999→hidden; public config5→6→5 and original contacts restored.
QA warehouse empty/inactive, voucher/sale off, product hidden,33 public products.
Retain QA CANCELLED orders and immutable audit; no real payment/shipping/messages.

Earlier checks in this same task:34 backend tests/no skips (31 PostgreSQL,3
unit),101 React +TS/lint/build pass. This continuation adds actual main staff
HTTP checks (44 detailed requests for change/revoke, plus SUPPORT), audit and
restore verification; did not rerun those unchanged suites. No production
source/API/migration/deployment change. Vite5173 had been restarted; backend7
retained. Preserve normal Android app/AVD; no native rerun in this continuation.

Fresh5-DB backup and66-table post-QA preservation/integrity checks are recorded
in backend .local-runtime/admin-acceptance. New evidence: staff-results.json,
staff-watch.log,staff-preservation-results.json. Private tokens/QA fixtures/dumps
must never be printed/shared. Details: backend docs/admin-acceptance.md and
frontend MAIN_ACCEPTANCE_REPORT.md. No agents/commit/PR/reset/seed. Required
clean-code-context skill absent; supplied continuity workflow followed.

No blocker for these4 groups. Further scope: physical phone/iOS/camera and
separately agreed integrations; do not imply all business/domain features exist.

## Previous task: dedicated NÉORA admin login

User requested a designed login page for the admin. Implemented a full-page
NÉORA entry with violet/navy brand panel, CSS illustration, clear email/password
form, show/hide password, Caps Lock hint, busy/error/success states, light/dark
theme and single-column small-screen layout. Existing public Auth login and
password-reset request/confirm APIs and sessionStorage access-token handling
remain unchanged. No remember-password storage or new backend endpoint.

App AdminEntry gates the entire workspace before sign-in, including persisted
demo mode. Login switches to live overview; scope provider still chooses the
permitted page. Logout/401 returns to the dedicated login and unmounts private
workspace content. Demo remains available in the topbar after authentication.
Existing OWNER session retained; browser review used a separate new Chrome tab
at http://localhost:5173, no real login/reset request submitted. Checked desktop
light/dark, recovery request form, 400% zoom single-column layout. Restored zoom
100% and original dark theme; login preview tab remains open, original OWNER tab
untouched. Fixed missing text space when the mobile headline hides its linebreak.

83 React tests pass (6 new login gate/session/credential-request cases, updated
existing returns navigation test); TypeScript/lint/production build pass.
Evidence: frontend .dart_tool/admin-login/{tests.log,lint.log,build.log}.
Changed admin: src/App.tsx; components/admin/AdminPage.tsx, AdminSignIn.tsx,
AdminLoginPage.tsx, AdminLoginPage.css; tests/AdminLogin.test.tsx and
LiveReturnsPage.test.tsx; README.md; docs/api-coverage.md; PROJECT_CONTEXT.md.
No Flutter/backend source/API/business-data changes, service restart, agents,
commit or PR. External writes use exact-path SHA256 edit.cjs guards. Required
clean-code-context skill remains absent; supplied continuity workflow followed.
No task blocker. Main acceptance remaining coverage below is unchanged.

## Previous task: emulator startup display recovery

User reported app launch showing only the emulator wallpaper. Reproduced on
Pixel_6_API_35 emulator-5554: normal package process/MainActivity foreground,
Dart root library main.dart runnable, VM stack idle with no startup exception;
Flutter debug widget tree contained fully built OnboardingScreen. Native window
and SurfaceView existed, but visible emulator remained wallpaper. Normal app
cold start reproduced it. Diagnostic launch with Impeller disabled and software
rendering also reproduced it, so no renderer opt-out was committed.

Rebooted the existing emulator via adb reboot (no wipe/uninstall/reinstall), waited
for Android boot, then launched the installed normal package with default flags.
Observed onboarding after reboot; another normal cold start succeeded (6895ms
Activity launch). Used Bỏ qua to verify Home renders and navigation is responsive.
No Dart/FATAL errors found in the final app process log. Cause is consistent with
a stale emulator compositor/surface state, not network/session restoration; exact
GPU driver root cause was not established. App source/Android config/APK unchanged.
Documented targeted recovery in README.md. Existing account/app storage retained;
only onboarding-seen flag was set by the normal Bỏ qua action. Backend/admin and
business data untouched; no service restart, database mutation, seed or test orders.
Temporary VM port forward disappeared with reboot. No Flutter suite rerun because
this recovery changed no app source. Earlier test counts below are historical.
No pending blocker; keep default renderer and existing AVD. If it recurs after
reboot, capture new process logs rather than automatically disabling rendering.
clean-code-context skill still absent; supplied continuity workflow used directly.
Computer Use skill used only to inspect emulator and skip onboarding.

## Previous objective: main OWNER acceptance

Updated 2026-12-24. User reset their own password and logged in OWNER. Main
Android API35 app/admin flow PASSED (6m28s): selected-cart checkout, fulfillment,
COD130000/events, review/admin reply, return/manual refund100000, support reply,
single-QA-customer announcement/read. Real OWNER actions through browser UI;
only generated QA CUSTOMER credentials used in scripts/native test. Never mint
OWNER tokens or reset their password. No actual payment/carrier/push.

QA run d620443f367f, product QA-d620443f367f (ID
d3445d9a-a887-48b2-a37c-cc60af9a1ec7), default-warehouse10 then9 after delivery.
23 customer/privacy API checks passed: actual JPEG upload/snapshot, ownership
and anonymous denials, COD/refund/cart/inbox. OWNER viewed private ticket photo
on24Dec continuation. Manual QA COD order created in OWNER UI, cancelled by QA
buyer API: CANCELLED/payment VOID, available9, cart preserved, ADMIN/MANUAL_ORDER.
Keep tagged business/audit records. QA product hidden, category hidden, voucher
and flash sale draft/off; customer listings exclude all QA items.

Fixed resource-loader stale rows/errors, private-photo lifecycle, admin recovery
UI (user completed it), Sidebar OWNER label and UTC report date serialization.
77 React +TS/lint/build pass;11 PostgreSQL Order/Customer report tests pass;
20 targeted Auth/OWNER/reset passed earlier. Historical216backend/417Flutter and
isolated E2E are earlier evidence, not rerun full suites now. Reports verified
in actual UI: UTC date text, COD130000/refund100000. Only Order/Customer JARs
replaced after guarded backup; no new migration/seed/reset.

Current runtime differs from old manifest: current processes use bootRun
on8080-8086; admin5173, real API mode and OWNER session confirmed in Chrome.
Do not stop/restart these or rerun old upgrade/deployment scripts using stale
PID metadata. Catalog V11/Order V7 already deployed (38 migrations/64 tables).
Fresh5-DB backup before QA was restore-verified:
frontend .dart_tool/main-owner-acceptance/backup-20261223T193431Z.
Pre-QA row hashes compared across64 tables after fresh restore into5 guarded
reference DBs: business rows unchanged;1 transient password-reset challenge
cleaned up, no reversal. Reference DBs removed by exact name/OID guards. Main7
UP,5173 proxy matched,33 public products, warehouse totals/holds match, ledger/
payment/integrity checks pass. OWNER settings/audit/self-role guard observed.
Remaining main coverage: staff permission writes, secondary-warehouse transfer,
activating/redeeming QA promotions, banner/config writes. Do not claim100%.
See frontend MAIN_ACCEPTANCE_REPORT.md for exact coverage.

Native test integration_test/main_owner_acceptance_test.dart requires explicit
E2E_MAIN_ACCEPTANCE=true and QA guards. User-owned Pixel_6_API_35:5554 stays running.
Task-created .e2e package removed; normal installed app/AVD5554 preserved.
Current normal APK rebuilt outside this continuation at18:06 and differs from
old backup; aapt confirms com.ecommerce.app.ecommerce_fe / NÉORA. Kept newer
artifact, no overwrite. Never distribute ignored test APK/private fixtures.
Evidence: frontend .dart_tool/main-owner-acceptance/{native-main.log,
customer-privacy-results.json,manual-cancel-results.json,reports-tests.log,
admin-tests.log,report-deploy.log,preservation-results.json,current-integrity.log,
current-health.json,hidden-fixture-results.json,android-cleanup.json}; private
files must never be printed/shared.

No agents/commits/PRs. Preserve unrelated dirty work. clean-code-context skill
absent at repo/Codex-home paths; follow supplied continuity rules directly.
Backend/admin external edits use exact-path SHA256 guards (edit.cjs), no tree copy.
Saved context is not permission for new external actions.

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

Main rollout, manual orders, warehouses and main purchase/postpurchase API35
acceptance are complete; remaining main management checks listed above. Phone
push/scheduling stays deferred. Still outside scope: online payments/webhooks,
loyalty/coins, outfit CMS, traffic/funnel/cost/profit/
bank reconciliation, automatic carrier/refund/restock, real-time chat/AI stylist,
account deletion/2FA, complete English and production deployment/retention policy.
Track FRONTEND_API_STATUS.md/FRONTEND_ROADMAP.md. Preserve unrelated dirty work;
saved context grants no external action.
