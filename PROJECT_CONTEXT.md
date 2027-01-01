# Frontend project context

Repository: D:\app\admin\AndroidStudioProject\ecommerce_fe

## Active task: Backend SePay Production enabled; portal IPN sync pending

User explicitly asked to diagnose sepay=false and configure real payment while
preserving existing data/wallet/coins. New authorization includes backend.env
configuration and Payment reload, superseding earlier frontend-only constraints.
Backend actual root D:\app\srcvscode\ecommerce_be, separate handoff updated there.
No agents/commit/push; clean-code-context absent, supplied continuity followed.

Cause confirmed: LIVE IPN secret equaled historic sandbox IPN secret and was URL
shaped. Backend configured(PRODUCTION) rejects realm-key collision; enabled,
environment and merchant were already correct. Fresh live provider GET for random
nonexistent invoice: invalidBasic401/configuredBasic404, publicGateway200.
Changed ONLY SEPAY_PRODUCTION_IPN_SECRET to random32bytes/64hex in ignored.env;
other settings/keys preserved, no secrets displayed. Backed up original private
dotenv and runtime evidence. Ran existing guarded preflight/restart helper against
same immutable tested Payment JAR. Payment38028 replaced28564; other8 identities
unchanged, including Order12888. Do not use stale old manager to manage them.

Verified: ALL9UP; Payment/localGateway/publicGateway codtrue/sepaytrue/
sepaySandboxfalse/environmentProduction. Public wrong IPN key401; newLIVE and
historicSandbox key + EMPTYbody400 (auth/forwarding only, no real paid callback).
Financial counts unchanged:14COD,3oldSandbox attempts,0Production attempts.
No real order/payment/fake paid IPN, migration, seed, reset, app restart or install.

Evidence .dart_tool/sepay-live-enable/current.json -> owned run
7732a404-e3ac-4c0b-94f3-964bc17edffc. Fresh7DB+Redis backup
b20270101174903934-dada5500, restore-verified in owned temporary resources; root
has no notifications/schedule/old backups to prune. Compared87tables/1697rows and
17carts: all original rows except2Payment attempt scheduler next_check_at values
unchanged; all17carts exact. Restored Payment backup into own no-network PG,
all6business tables/37rows unchanged excluding ONLY next_check_at; environment
and every financial column included. Owned audit container removed by exact
identity/labels. All normal Android app persistent bytes and install identity
exact; ALL3wallet/coin/history blobs exact. Normal app untouched throughout.
Reports: configuration-result, connection-before, activation-verification,
financial-preservation, app-preservation-result; private originals/snapshots.

REMAINING: User must synchronize NEW server IPN secret to SePay LIVE portal:
Cổng thanh toán > Cấu hình > IPN; auth SECRET_KEY, same local.env variable
SEPAY_PRODUCTION_IPN_SECRET, callback public origin + /api/v1/payments/sepay/ipn.
Portal update not performed/verified yet. Backend readiness true does not prove
real merchant paid delivery. Need dedicated IAB login/config manual takeover;
never request passwords/keys in chat. Prior native Chrome rejection must not be
retried/bypassed via unrelated browser tabs/cookies/protocol. No real-money
transaction until user agrees actual amount and personally confirms at bank.
Backend canonical portal-ipn-pending.json records this pending synchronization.
No source feature changes this turn; prior504tests/analyze/APK remain evidence
for installed frontend, not rerun in config-only task. Saved context is not new
authorization for bank authentication or a real-money charge.

## Historical task: SePay Production frontend and bank-payment flow

User is migrating backend to real payments and removing sandbox checkout.
Initially requested true buyer-bank linking/authentication, opening banking app
with amount/memo. Clarified they have ONLY SePay Payment Gateway, no bank-link
API/SDK. User explicitly chose: allow real payment through SePay first, without
buyer account linking. Do not build fake saved-bank/link states or promise all
banks support autofill. All merchant-supported banks remain selected on SePay.

Read current backend source/docs and its handoff (separate concurrent Production
work): methods now expose cod/sepay/sepaySandbox/sepayEnvironment; orders accept
SEPAY, existing sandbox history retained. No buyer-bank linking endpoint or
direct bank deeplink payload in API. Official SePay checkout supports one-time
hosted payment. Official VietQR docs have bank/platform-specific deeplink and
autofill support, but this app has no server-verified recipient/memo or integration
for that route. No direct bank deeplink implemented or buyer credentials stored.

Frontend edits: PaymentType.sepay replaces selectable sandbox; RemoteCheckout
sends SEPAY, server quotes/selected revisions/idempotency unchanged. Available
methods parser supports new schema and enables Production ONLY if sepaytrue,
sandboxfalse/environmentProduction; missing/legacy/conflicting readiness stays
disabled. Rechecks before order and before browser launch. Order mapping treats
SEPAY as online and displays proper method; historical SEPAY_SANDBOX still online,
readable, never becomes COD/Production and cannot start new sandbox payment.
Online option/screen/settings use real-payment text, hosted bank-transfer guide,
clear linking unavailable status, no fake account forms or autofill guarantee.
Existing session fences, UUID persistence, expiry/refund/poll/resume and cart/
wallet separation retained. No wallet/xu persistence or migration changed.

Paths: lib/core/network/{api_models,remote_repositories}.dart;
lib/features/checkout/{domain/entities/checkout_selection.dart,
domain/usecases/place_order_use_case.dart,data/repositories/mock_checkout_repository.dart,
presentation/viewmodels/checkout_viewmodel.dart,presentation/views/checkout_screen.dart};
orders entity/detail; payment_methods online entity/repository/option/screen/settings;
test/online_payment_test.dart; docs/online-payment.md, README/API_STATUS/ROADMAP.
Preserved prior uncommitted online-payment implementation and unrelated changes.
clean-code-context skill absent at expected repository/home paths; followed user
continuity workflow directly. No agents, commits/push or backend writes/restarts.

Completed checks:29 targeted payment/mock/wallet UI tests PASS, including4new
Production regressions (legacy/sandbox/conflicting readiness, malformed schema,
historical sandbox read-only and readiness change before browser). Flutter analyze
clean/60.6s; ALL504 unit/widget tests PASS/46s, format225files unchanged and
diff check clean. Built devDebug android-x64 APK/36.6s, SHA256
A48EF11F91A5DB4541C3DA5315F01947E44E5F67EF1F95C5DDB63D8EFF61D93F,
build/app/outputs/flutter-apk/app-dev-debug.apk. This is a local dev app using
the backend-selected payment environment, not a signed store Production release.
Logs build/sepay-production-{targeted,analyze,tests,apk}.log.
Read-only live Gateway: codtrue/sepayfalse/sepaySandboxfalse/environmentProduction.
Backend Production IPN configuration remains a separate pending task, do not
restart or edit its snapshots/env from frontend. No merchant order/charge created.

Normal emulator app UPDATED successfully using prior explicit payment-task app
install authorization. Fresh guarded install-r on emulator-5554, same package
com.ecommerce.app.ecommerce_fe/certificate/version-compatible/UID10213 and first
install time. Original APK + persistent app tar backed up BEFORE update; every
persistent byte exact immediately after install before launch. Launched new app;
authenticated with SAME fresh pre-update owner, no login entered. ALL3 wallet/
coin/history preference blobs remain byte-exact after launch. No clear/uninstall,
normal logout, token restoration or data migration. No native bank-app launch.
Private evidence: .dart_tool/sepay-production-ui/current.json points to owned run
with release.json, install-result.json, acceptance-result.json and private data
snapshots/backup. Never print/share preferences, session IDs or private backups.
VM WebSocket measurement failed before install (no device update performed on
failed tries); HTTP VM protocol metadata read succeeded, fresh baseline captured
before actual guarded install and matched after launch. No full token read/stored.

Work completed for agreed hosted-checkout scope. Remaining: user's separate
backend config must make sepaytrue/production before real checkout can be used.
Bank-account linking and direct app-call-app/autofill require official API/SDK
integration and on-device acceptance; user agreed to defer buyer linking.
No real payment or native bank-app autofill acceptance claimed. Saved context
does not authorize bank authentication/OTP or a real-money charge.

## Historical task: SePay sandbox verification and normal app update

User authorized connection/IPN verification, normal app update and sandbox
checkout, preserving existing data, wallet/coins and normal login. No production
money, normal uninstall/clear/logout, commits/push or agents. clean-code-context
skill still absent at repository/Codex-home paths; supplied continuity workflow
applied directly. Backend is separate at D:\app\srcvscode\ecommerce_be.

Normal app update COMPLETED on emulator-5554, 2027-01-01. Installed the previously
tested online-payment devDebug APK using install-r, SHA256
E1E76D9F29CE6E49503D7A8D64097A2BA2C88084158ED9174FB61954C8BA2722.
Package com.ecommerce.app.ecommerce_fe, UID10213, signing key and first-install
time preserved. Exact persistent-data digest matched immediately after install,
before launch. Original APK and app tar backed up privately. App then launched;
VM metadata confirmed authenticated with same account as prior verified rollout,
without reading token value. All3 wallet preference blobs remained byte-exact
after launch, including balances/coins/history. No normal logout or data restore.
No source implementation changes or suite rerun in this continuation; prior
500 tests/analyzer/build are historical evidence for the installed artifact.

Evidence (ignored/private): .dart_tool/sepay-app-live/current.json points to
baabd5a5-79d2-4f03-ae03-1391f0d5111e with install-result.json,
app-session-result.json, wallet-preservation-result.json, baseline tar/APK and
private snapshots. Do not print/share preferences, tokens or private receipts.
Install helper originally rejected adb pull progress stderr before installation;
fixed exit-code handling, then successful guarded install. No repeat needed.

Backend preflight: all9 services UP, merchant test-key format enabled. Actual
.env still had URL-shaped SEPAY_IPN_SECRET; .env.example credentials empty.
Only merchant secret key differed from prior Payment runtime environment.
FOLLOWUP2027-01-01T13:50Z: user reported done and requested another test. Re-read
actual on-disk D:\app\srcvscode\ecommerce_be\.env: modification time still
13:17:52.059Z, IPN secret still URL-shaped and equal to prior runtime snapshot.
No corrected IPN value observed. Asked async whether file was saved at exact
path or edited elsewhere; answer pending. Never ask for secret in chat.

Read-only connection checks on current env: all9UP, local methods COD/SePaytrue,
public methods200, wrong IPN key401, configured key + empty body400, merchant
provider GET for nonexistent invoice404 (not401/403). Empty-body IPN probe is
only authentication forwarding evidence, not a successful payment callback.
No restart or new transaction in followup. Did not reload mismatched/pending
configuration. Re-read normal app preferences afterward: all3 original wallet/
coin blobs still EXACT. Connection evidence in same ignored run directory:
connection.json and connection-followup-result.json. probe.mjs now performs all
read-only checks even if URL-shaped secret, records that flag and providerHTTP.
Await clarification of saved file before dependent reload/new sandbox test.

Earlier separate backend sandbox acceptance captured249000VND and confirmed
Order via provider QUERY reconciliation, then cancelled its own QA order and
released stock; refund REVIEW_REQUIRED. This is historical backend evidence,
NOT the requested new native checkout or successful HTTP IPN delivery.
Actual IPN delivery remains unproved. Payment is live bootRun/unmanaged,
not an old manager JAR; identify exact PID/creation/arguments before restarting
only Payment after corrected env. Other8 services and shared secrets unchanged.
Existing Cloudflare tunnel present; no duplicate tunnel. Do not run stale manager
or helpers that read old frozen payment-environment.private.json.

Next after user reports done: validate current env without exposing values;
reload only verified Payment process if required; check local/public readiness,
wrong IPN key401 and configured key400 on empty body (auth check only). Create
fresh guarded backend preservation baseline and use isolated .e2e QA app/account
for actual native online checkout and provider sandbox capture. Distinguish HTTP
IPN from query fallback, verify Payment/Order, clean only own QA cart/order/stock,
retain audit/refund-review records, remove only .e2e. Never use plain flutter test
integration_test against normal package; use guarded native runner. Keep exact
installed normal APK/artifact and wallet/session integrity through QA.
Dedicated IAB browser only if merchant UI is needed. Earlier backend workflow
native Chrome action was auto-review rejected due unrelated YouTube tab; do not
retry through another native/browser-protocol path. Portal login requires user
manual auth/takeover. Saved context grants no new external authorization.

## Historical task: SePay configuration guidance, read-only checks

User asked for setup/test instructions. Re-read actual backend guide/controller/
SePay readiness and manager behavior, plus official SePay sandbox/IPN and
Cloudflare Quick Tunnel docs. No config edit, tunnel launch, runtime restart,
merchant/account action or transaction. Current live Gateway methods now returns
codtrue,sepaySandboxtrue, superseding the earlier false observation below.
Payment listener39204 is bootRun/unmanaged, not the JAR described by older active
manager pointer. cloudflared installed and one process already runs; don't start
another tunnel/service blindly. .env enabled/test-key-format/merchant-presence
checks pass without printing credentials. IPN secret is URL-shaped: tell user
to replace with private random secret and configure identical SECRET_KEY value
on merchant IPN; callback URL belongs in IPN URL, not secret. Readiness alone
does not establish valid merchant credentials, IPN delivery or captured payment.
No live provider acceptance was run. Keep keys out of chat/Git/.env.example.
Restart only the user's Payment bootRun after private config; if reverting to
manager, frozen snapshot still needs guarded rollout rather than manual edits.
App needs new native APK for url_launcher. Guide docs/online-payment.md remains
canonical. No agents/commit/push/app changes in this instructions-only turn.

## Latest task: online checkout matched to existing Payment backend

User asked to add online payment and read backend for compatibility. Actual
backend now9services/7DB, Payment service8088 supports SePay sandbox only.
Read actual PaymentController/Service/SePaySandbox, OrderResponse/Pricing/
OnlinePaymentCoordinator and docs/inventory-payment.md; older flutter API
contract's COD-only wording is stale. No backend source/runtime/secret change.
Read-only live GET Gateway/payments/methods returned codtrue,sepaySandboxfalse.
Merchant live acceptance is blocked until server sandbox configuration is ready;
did not enable provider or inspect merchant secret values. No real transaction.

Added online_payment entity/repository/providers/attempt store/ViewModel/screen/
option under features/payment_methods. Checkout reads readiness and only allows
SEPAY_SANDBOX when available; rechecks before create. Sends matching paymentType,
selected cart IDs/revisions and server quote; existing pending-order recovery
still applies. Online PENDING keeps cart via read-only refresh, no demo wallet
deduction/reward or local removal. OrderEntity/API mapping preserves method and
inventoryState; detail uses online entry instead of COD receipt. Can resume from
order detail; deadline15min from order creation matches backend. Poll5s only while
screen foreground, resume checks server; browser redirect/open is never proof
of success. Refund review distinct from refunded, success validates VND/amount.

Native url_launcher6.3.3 opens HTTPS backend checkout-token bridge in external
browser only on click; no bearer/key in URL and no direct form signing in app.
UUID4.6.0 moved dev→runtime; SharedPreferences owner/order key persists before
checkout POST, retries/restarts reuse it. Main adds only attempt-store override;
existing wallet override/features unchanged. Owner/sessionVersion and generation
fences stop late response/browser launch after logout/account change. Added
checkout owner fences around async readiness/persist steps. Failure/disabled,
expired, unreserved, paid/refund and invalid URL cases do not launch a new charge.

17 new HTTP/browser/unit/widget regression cases in test/online_payment_test.dart;
updated payment cleanup widget to ProviderScope. Initial targeted53tests passed;
full suite initially499tests passed; added actual lifecycle/resume regression,
corrected its invalid paused→resumed fixture sequence to the full Flutter state
sequence. Final500tests pass,17payment tests pass, analyzer clean/11.1s and
devDebug APK built/28.9s. Initial curly-brace lints corrected. Final format283
files/diff check clean. Logs build/online-payment-{analyze-final,tests-final,
contract-final,apk-final}.log. APK build/app/outputs/flutter-apk/app-dev-debug.apk
SHA256 E1E76D9F29CE6E49503D7A8D64097A2BA2C88084158ED9174FB61954C8BA2722.
On verified paid+confirmed transition, read-only cart reconciliation also waits
for backend's async cart-consume worker; cancelled/unpaid only refresh.
No Android install/run/clear/logout/native E2E,
no API/business write, financial transaction, DB/migration or backend restart.
Plugin native change needs a newly installed build before device use; current
user app unchanged. Generated Linux/macOS/Windows registrants updated normally.
No unrelated dependency upgrade. README/API_STATUS/ROADMAP and
docs/online-payment.md describe exact contract, sandbox-only status and safe
server configuration names. docs/mock-data-audit remains historical cleanup.

Started with pre-existing dirty PROJECT_CONTEXT only, preserved it. No agents,
commit/push/PR; clean-code-context absent at expected paths, direct continuity
workflow followed. Source implementation and checks complete; user can configure
private merchant/public HTTPS/IPN on backend for real sandbox acceptance.
Do not use production money/keys, fake success, old retired7service manager or
manually modify frozen runtime snapshots. NÉORA wallet/coins remain local demo.

## Rollout completed: normal profile-sync app installed after backend

User authorized backend-first then normal app install-r, profile verification and
data/wallets/coins/session preservation. Supersedes older no-install/deploy notes.
No agents; clean-code-context absent, supplied continuity workflow followed.
Normal devDebug x64 app now runs b41e00295ffbad7293b85862d455f0a7ab2216fc,
APK SHA256 17B10823B12520637103239C696579DFDB6E4070A9943255728ADCBF3AF26004.
Built privately from git archive; package com.ecommerce.app.ecommerce_fe,
certificate/versionCode checked against installed original. install-r retained
UID10213,first-install time,Keystore and all persistent bytes before launch.
No normal clear/uninstall/logout or credential/key/signing/config replacement.

After launch and a second actual force-stop/reopen, same account restored,
live /me200 includes details and app UserSettings profile matches birthday/
gender/email. Verification reads VM heap only: expression evaluation on direct
APK lacks compilation service, not an app defect. Notifier→element→AsyncData→
Record→UserSettings traversal fixes measurement. Never print/store access token.
Expected extracted kernel/cache and Android install markers changed with APK;
verified kernel against APK ZIP and markers against package version/update time.
Do not mistake these generated code/metadata files for lost user preferences.
Remote DOB/gender remain server-owned; original ownerless legacy keys retained
unchanged, no auto-upload into real account. QA form saves tested on separate
.e2e/new7JAR/empty DBs, official native driver true twice; QA package removed.

Backend6b2c5b5/V10 active on8080-8086 via explicit task managed state/wrapper
(see backend context); old default manager remains stopped. Main app points to
original dev API10.0.2.2:8080. No canonical build/signing/global Flutter changes.
Evidence pointer backend .local-runtime/profile-rollout/current.txt owner
f6e287d48d5a49c08638e193b34fa390. final.json, backend-verification.json,
normal-result.json, normal-cold-restart.json, native-result.json and cleanup.json.
Original sessions retained with valid active refresh successor; natural original
consumptions=1,new rows=3. Never restore
tokens from old data tar.3wallet JSON blobs/cash/coins/transaction histories and
all original preferences/viewed identity/order unchanged.68business tables'
original data preserved (Auth user projection excludes only new null columns;
9old Flyway rows exact, V10 added once). No main profile writes during QA.
Owned QA Node/7JVMs/3containers/ports,private Gradle daemon/source/build/JAR
copies/QA APK/credentials cleaned. Main managed release/env/logs, before5DB+
Redis verified backup, original APK/app tar and rollback classpath357files kept
private. No secrets/logs/backups committed or pushed. README/roadmap/crash log
and canonical Flutter build artifacts preserved. No new source commit/push.

Next: no app-rollout blocker. No production/release deployment or email/OTP,
notification preference sync or wallet backend changes in this task.

## Publication completed: account profile synchronization

User authorized scoped profile source/tests/guide commit/push and exact-SHA
GitHub CI fixes, preserving current app/data/wallets/coins/login. No deployment,
app installation,service restart or agents. clean-code-context absent;
supplied continuity rules followed.11paths published as feature commit
8d8dd8cbfb15e3b444f0c51d7d2c9c008319a87b. Initial CI52785079643 failed one
AuthViewModel condition line wrap. Formatting-only fix committed/pushed as
b41e00295ffbad7293b85862d455f0a7ab2216fc; Dart3.12 full275-file check passes.
Final Flutter CI52786740253 success on that exact remote main SHA: format,
analyze,483tests,9native runner guards and dev debug APK build. No workflow
config/signing/dependency change. Backend prerequisite6b2c5b5 also published,
CI52785068984 successful with332tests/Checkstyle/7JAR; no main V10 deployment.

Reviewed hashes match except the verified formatting fix. PROJECT_CONTEXT kept
local as continuity rather than mixing past history into the feature commits.
Private receipt pointer in backend .local-runtime/profile-publication/current.txt,
owner0a135c1d2f48412c980310d7d7103452: hashes,commits/runs/jobs/logs,initial
failure/fix and final preservation. No credentials,APKs/private fixtures published.
Normal package/UID/install/local files/wallets/coins/login and build APKs remain
unchanged.68business tables/cart/all original sessions,7main services/.env also
preserved; exact natural refresh counts in preservation.json. Native A/B/restart
results below remain previous QA-only evidence, not a new hosted emulator run.
No new local build or app QA resources were needed for source publication.

Next: coordinated Auth V10-before-Flutter rollout only when requested. Normal
installed APK/backend/database remain pre-feature. No publication blocker.
Notification preferences,SMTP/OTP and wallet backend remain separate work.

## Current task completed: account-owned birthday/gender profile synchronization

User requested profile sync plus isolated QA account switching/reopen while
preserving normal app/data/wallets/coins/login. No normal deployment, commit/push
or agents. clean-code-context absent; supplied continuity workflow followed.

Applied10 source/test paths after initial HEAD/hash guards, exactly matching
tested private source. RemoteAuthRepository sends nullable birthday/gender;
ProfileDetails validates DD/MM/YYYY/ISO calendar and enum without timezone
conversion. Remote profile is server-owned, never imports/writes ownerless
legacy personal keys. Settings/Auth guard owner,session,form and revision;
late GET/PUT/logout cannot overwrite switched identity or a newer saved profile.
Form prevents double save and supports null clearing; Wrap fixes narrow layout.
Nine regression cases added plus API/startup fixture updates. Guide is
docs/profile-sync.md, native target integration_test/profile_sync_test.dart.

483unit/widget tests pass, analyzer clean,9native-runner guards pass. QA native
official driver passes both stages: actual A/B form saves, switching, separate
client read, force-stop/reopen SAME APK/UID with secure A session/profile
restore; B distinct and4wallet/transaction fixtures unchanged. Backend332tests/
75suites plus Checkstyle/7JAR passed on disposable databases (see backend context).

QA app/7service stack/containers,owned idle launcher and temporary source/build/
credential files cleaned. Evidence is backend ignored pointer
.local-runtime/profile-sync/current.txt owner ff049d7019934e4a9a3fd8cd750bbb72.
Normal package/UID/install/local files/wallets/coins/login and canonical build
APKs unchanged;68business tables/cart/sessions,7main services/.env unchanged.
Canonical Android signing/config/global Flutter settings not edited.

Backend source V10 and Flutter source are ready; normal Auth runtime/database
and installed normal APK still pre-task. Next: scoped review/publication and
Auth-before-Flutter rollout when requested. No new GitHub Actions run claimed.
No notification preference sync, SMTP/OTP or wallet backend work in this task.

## Publication: local-data upgrade acceptance assets

User now explicitly authorizes committing/pushing the native upgrade tests and
acceptance documents to both repos and checking/fixing exact GitHub CI. This
supersedes the previous task's no-push note below; no new app install/restart or
backend rollout. Preserve main data, wallets/coins and existing login. No agents.
Skill absent at repository/home paths; direct continuity workflow followed.

Frontend scope: this handoff, docs/local-data-upgrade.md and integration_test/
local_upgrade_seed_test.dart plus local_upgrade_acceptance_test.dart. No runtime
Dart/Android signing/config change. Both new fixtures pass format and analyzer
--fatal-infos. Guide explicitly uses ORG_GRADLE_PROJECT_NEORA_E2E rather than a
plain environment variable, checks literal .e2e APK identity and distinguishes
hosted unit/analyze/build CI from the separately accepted native upgrade.
Review starts on main/origin/main0665916, backend a639112. Commit only reviewed
paths; exclude all defines/passwords/tokens/APKs/backups/keys. Do not rerun
native tests or touch installed normal app just to publish these source assets.

Current publication receipts, exact-SHA Actions jobs and final preservation
outcome live under the backend ignored pointer
.local-runtime/local-upgrade-publication/current.txt. Resolve that pointer when
continuing; earlier CI success is historical. Read-only baseline includes main
app identity/files, data/cart/session,7 JVMs/.env and existing frontend build
artifacts. Source-only/remote verification must preserve this runtime.
## Current task completed: legacy local-data upgrade and normal app update

User authorized isolated QA upgrade acceptance, then install-r of the normal
app using the same package/signing key, retaining all data/wallets/coins/login.
Completed on emulator5554; no future deployment/commit/push implied by context.
No subagents. clean-code-context absent at requested paths; direct continuity
rules followed. Email/OTP deferred. Canonical Android signing/build settings,
existing source changes and global developer settings were not replaced.

Native fixture files integration_test/local_upgrade_seed_test.dart and
local_upgrade_acceptance_test.dart plus docs/local-data-upgrade.md are new.
Seed target runs on old753c09b source copy; acceptance runs on0665916. Guarded
QA defines/port18180 and literal .e2e package; no real app token/data copied.
Old APK creates4 V1 wallets,2 transactions, real+sample search/cards, settings,
legacy viewed IDs and pending checkout. QA install-r keeps UID and secure/prefs
files. Both first upgrade and actual cold restart pass every assertion, with
counter2 and wallet blobs unchanged. Official native integration responses true,
zero failures for3 stages. Host collector reads SDK ext.flutter.driver protocol
directly after Dart-driver memory issues; assertions were not removed. Test
synchronization waits for initial history refresh and payment route rendering.
Migration version is decoded via JSON store. Both fixtures formatted and analyze
--fatal-infos clean; later edits only improve assertion reason strings.

Normal package com.ecommerce.app.ecommerce_fe now runs published0665916 using
config/dev.json. Reused previously verified lib/main.dart dev-debug APK, matched
456 runtime input files and existing signing SHA256; read installed APK SHA from
device after update. UID10213/firstInstallTime and all8 persistent files unchanged
before first launch. Three original owner/guest wallet JSONs preserved exactly
from task start and pre-install, including money, coins, vouchers/transactions.
App restores same authenticated account without login entry; foreground with
no uncaught own-process exceptions. Existing session rows retained; valid
successor refresh is allowed and old token backups must never overwrite it.
68 main business tables/carts/.env and7 original main JVMs/health unchanged.

Only test/docs/handoff files added, no application runtime code or schema change.
Prior474 tests/hosted0665916 CI are historical publication evidence, not a claim
that new uncommitted fixtures ran on GitHub. QA runtime/source/build/APK/credential
fixtures removed;2 empty Windows-locked source directories remain only. Normal
original APK + consistent private data tar retained under backend ignored
.local-runtime/local-upgrade/current.txt. Tar does not include Android Keystore;
never uninstall/clear normal package to restore it. Backend sanitized receipt:
docs/local-data-upgrade-acceptance.json. No current task commit/push. Next:
review/commit these new acceptance assets only if requested; profile/preferences
server synchronization remains separate backlog work.
## Current publication: reviewed backend/frontend commits and exact CI

User explicitly authorized separating the pending backend/frontend changes,
committing and pushing to GitHub, fixing failing Actions, preserving live data
and the normal app/session. Both actual checkouts track main/origin/main at
publication start (backend b96c58e, frontend753c09b); earlier dev-only notes are
historical. Do not force-push, reset user edits or merge an unrelated branch.

Reviewed plan: backend3 groups (Gemini overload, encrypted offsite/SMTP backup,
isolated checkout QA tools/docs); frontend2 groups (mock cleanup/local migration,
checkout recovery/reauth). No private .env, backup, token, APK, key or runtime
fixture is included. Email verification/OTP and real delivery stay deferred.

Local verification: backend325 JUnit tests/74 suites, zero skipped/failures,
Checkstyle and7 bootJARs against disposable PostgreSQL/Redis; helper10 and
SMTP7 tests. Frontend474 tests, analyze/format and9 runner guards; APK built
only on disposable source. No live service/app deployment or business API write.

Authoritative publication evidence: backend ignored
.local-runtime/ci-release/e237577a2bfd465e89f3c37aac1f4bd3/final.json plus per-repo commit/run/job
receipts. Compare exact pushed head_sha and workflow conclusion there/on GitHub;
a previous successful run is not proof for a new commit. Runtime/account/cart/
session/app/artifact before/after preservation is in the same task receipt.
Do not publish private baseline/log files. No agents; clean-code-context absent
at repository/home paths, supplied continuity workflow followed directly.

<!-- BEGIN checkout-resilience -->
## Latest task: checkout failure/recovery acceptance completed

User authorized isolated QA tests/fixes for network loss, duplicate submission,
actual process restart and expired session, preserving main app/data/sessions.
No commit/push, main backend rollout, OTP/email or normal app install requested.
Preexisting extensive mock-cleanup changes retained by exact-path hashes.
clean-code-context absent at repository/home; direct continuity rules, no agents.

Two regressions reproduced before fix: definitive401 refresh failure stayed on
checkout with snackbar; empty server cart after interrupted commit hid pending
order recovery. Fixed CheckoutScreen login redirect and added CartScreen pending
banner/CheckoutViewModel resolve action. RemoteCheckoutRepository exposes pending
owner state and shares explicit resolve/abandon fence with normal submission.
Resolve never creates an order; lookup404 alone cannot clear the local marker.
503 refresh outage keeps the session. New test/checkout_resilience_test.dart7
cases cover errors, owner isolation, absent/late/failed fence. Source changes:
lib/core/network/remote_repositories.dart; checkout ViewModel/screen/new widget;
cart screen. Existing API contracts and all preexisting source edits preserved.

Disposable source snapshot full474 Flutter tests pass, analyzer clean,9 runner
guards pass, QA APK build pass. Native target integration_test/checkout_resilience_test.dart
passed twice end-to-end using backend scripts/checkout-qa stack/run-native tools.
Own PostgreSQL5DB/Redis/Kafka,7 JVM18080-18086, fault proxy18180. Each full run:
drop-before, drop-after, duplicate concurrent key, real Auth version/refresh
expiry/relogin and actual QA-only force-stop after held commit. Second process
restores QA secure session and finds exact order with empty cart/no new POST.
First driver exit1 is intentional only after guarded checkpoint; recovery exit0.
Independent SQL each run5 orders CANCELLED/RELEASED, COD VOID/collected0, no
remaining holds or unpublished events; real Kafka delivered10 notifications.

Overall preservation:68 non-session tables, account/cart hashes, all7 main JVM
identities and .env unchanged; no old session removed,1 natural refresh with
active successor. Normal package/UID/version/install and7 other persistent files
unchanged; only secure storage naturally refreshed. Never restore stale tokens.
QA package removed after both runs; container/JVM/source/APK/private cleanup and
sanitized receipts recorded under backend .local-runtime/checkout-resilience.
An empty Windows-locked frontend directory remains there, with no test files or
credentials. Existing Gradle/Flutter helpers were not stopped to remove it.
Guide docs/checkout-resilience.md; backend docs/checkout-resilience.md has scope.
Normal installed app intentionally remains its existing binary/session. Next:
review/publish only when requested; no automatic merge/deploy/normal APK update.
<!-- END checkout-resilience -->

## Latest task: remove unused mock remnants, preserve wallet/coins

User authorized cleanup of unused mock data/code, fake search history, sample
cards and fixed4outfits, explicitly keeping NÉORA wallet/coins. Preserved prior
audit docs/context edits and all unrelated work. Removed17 verified unreferenced
widgets (only unchanged tracked files, rechecked Dart imports/exports/parts).
Moved4 test-only SharedPreferences repositories from lib to
test/support/repositories with package imports; existing persistence tests kept.
Lib now215 Dart files; only3 old Flash Sale files remain outside main import
graph, retained because they include an API screen and have tests.

Search now starts with empty recent/trending lists and UI hides empty trend
section. One-time version2 migration removes only the complete known legacy
4-query suffix, retaining prior real searches and ambiguous individual matches.
Explicit new searches survive restarts, including words matching old samples.
Payment repo starts empty/unlinked; legacy cleanup removes only known sample
card fingerprint and resets unfounded old link flags, preserving other entered
card metadata. PaymentMethodsScreen is now COD availability/info with no card
form/link toggles. Settings copy matches. Profile collection CTA renamed to
Gợi ý phối đồ/Khám phá theo dịp and keeps Lookbook routing; no fake saved count.
Removed unused cache48.5MB field/persistence/fake-clear method.

All lib/features/wallet, ProfileUtilitiesSection and main.dart have no diff
from HEAD:activation100000VND and daily100coins/owner persistence kept.
Added7 cleanup regression cases incl migration/preservation and320px/text200%.
Existing demo-checkout test now verifies unlinked default then explicit fixture
link. Removed4 obsolete payment-form layout audit cases with the removed form.
Updated affected state/profile/persistence tests and README/API_STATUS/ROADMAP/
docs/mock-data-audit.md. Final full flutter test --no-pub:467 pass/49s;
flutter analyze --no-pub clean/62.5s; format271 lib/test files clean after changes,
git diff --check clean. Logs build/mock-cleanup-{tests,analyze}-final.log.

No app install/run, real preferences/session read or write, backend/API/provider
call, native E2E/build, dependency changes, agents, commit/push/PR. Migrations
take effect only when running updated app after restart. Historical native
acceptance below predates cleanup. No blocker; source work complete. Skill
clean-code-context still absent, direct supplied continuity workflow followed.

## Previous task: mock/demo and unused-source audit

User asked which frontend data is still mock and which remnants are unused;
review only, no authorization inferred to delete/rework features. Read handoff,
current Git and main.dart overrides, then traced API/demo guards/navigation and
Dart import/export/part graph from main across lib/test/integration_test.
At HEAD753c09b checkout initially clean. clean-code-context still absent at
repository/home locations; supplied continuity workflow followed, no agents.

Findings saved in docs/mock-data-audit.md:236 lib Dart files,19 mock_ files;
24 files outside main graph:17 unreferenced UI widgets,4 local persistence
repositories referenced only by local_demo_persistence_test,3 old Flash Sale
files with tests but no current app navigation. Do not classify remote Flash
Sale screen as mock or all19 mocks as dead. Active seeds:search recent/trending,
visual search exact image-path match, payment card4242/linked-wallet state in
Settings, fixed Profile4outfits, intentional wallet/coins local demo. Home
editorial/Lookbook templates static, public catalog real. MockTracking is a
status-label adapter used for real orders; DemoEntityCodec supports real
recent-product snapshots. Reviews/returns/stylist/payment checkout have API
guards; Gemini chatbot and voucher API remain real. Cache48.5 field/reset
metadata has no current UI consumer. No backend seed/data audit was performed.

Only audit documentation/handoff changed; no app/runtime/data/dependency or
test removal, API/provider call, install/login, commit/push/PR. Static inspection,
reference searches and documentation diff check only; no new full test run.
Next if user requests cleanup:fix misleading active placeholders first, remove
verified orphan widgets, retain approved wallet/coin demo and test dependencies.

<!-- BEGIN frontend-native-acceptance -->
## Latest task: remaining frontend native acceptance completed

User authorized remaining frontend QA, preserving normal app/session, then
commit/push and exact hosted CI verification. Starting dev/origin/dev was clean
at efd1f23; UI/cart/wallet/chat changes already committed at2e38e0a/efd1f23.
No duplicate feature commit or backend rollout/source edits. Concurrent backend
dev-manager/config changes kept separate. clean-code-context absent; direct
continuity workflow used, no agents.

Added integration_test/frontend_release_acceptance_test.dart plus canonical
docs/frontend-acceptance.md; README/API_STATUS/ROADMAP link current evidence.
Existing app/test/Android source hashes match initial baseline. New native target
reuses post-P1 real guest/login/cart/quote/COD/cancel, then QA secure restore,
six-tab navigation/chat draft, real Gemini reply/new conversation, once-only
100000VND/100coin demo rewards with owner persistence, voucher route and logout
session/draft/reward isolation. Guarded exact local API/QA fixture; no credentials
committed. Reviewed concurrent docs/chatbot.md model/runtime clarification.

Local464 unit/widget tests,9 runner guards, format/analyze/devDebug APK pass.
Final native run20261229T044825Z-b363e469 (API35) exit0,2 testWidgets/14 checkpoints;
all assertions including Gemini live pass. Harness failures in earlier attempts
were fixed by waiting for async startup gate, resetting Navigator, native widget
finders and removing unused SemanticsHandle. No app behavior change required.

All6 checkout attempts each created1 QA order and cancelled it: RELEASED/COD VOID,
collected0, stock restored. Independent API verification: all6 old QA orders,
cart IDs/quantity/revision, addresses/wishlist and business order digest preserved.
All existing account hashes/usable sessions preserved;15 non-QA carts unchanged.
Normal app package/UID/install/update and8 persistent files remain; only encrypted
secure storage changed in one legitimate refresh, with valid server successor.
Do not claim byte-identical whole-app storage or restore older tokens. Every
native run preserved normal data/artifact and removed only .e2e. No normal app
install/run/clear/uninstall, permission/account change or token-value inspection.

Fresh verified backup b20261229041242433-931b547b retained. Owned disposable
source/APKs/defines/app backups are cleaned after acceptance; compact receipts in
backend ignored .local-runtime/frontend-acceptance/<UUID>, via current.txt.
Cancelled QA orders/audit remain classified, not deleted. Snapshot/source and
real backup are distinct; never clean another task's runtime files.

Publish this acceptance on existing dev branch, not an implicit merge/deploy of
main. Exact final commit/run status is in acceptance/hosted receipts there and
GitHub Actions; the earlier efd1f23 CI success is not proof for a later commit.
Next: observe exact published CI result, then staging/off-machine backup work per
roadmap. Production device/iOS/load tests remain outside this acceptance scope.
<!-- END frontend-native-acceptance -->

## Latest task: Gemini live connection verified

User added the Gemini key and authorized connection testing/running the chatbot.
Confirmed key via model listing without logging it. Actual runtime now uses
seven user-started bootRun JVMs, not the stale dev-manager PIDs recorded earlier.
Gemini helium returned provider HTTP503/high demand; direct Java Flash-Lite
structured generation passed. Changed only GEMINI_MODEL in backend .env to
gemini-3.1-flash-lite, preserving key/other values. Restarted only verified
Customer PID24552 gracefully as hidden bootRun; new Customer PID37296. Gateway
and the other five JVM identities remained unchanged; all7 live health UP.

Live public Gateway checks: coin question HTTP200/100coins per day/demo; wallet
activation HTTP200/100000VND demo; follow-up HTTP200/cannot withdraw; allowlisted
actions and no-store headers valid; >1000-character input HTTP400. No login,
business write, session/Android install action or automatic provider retry.
Backend focused fix maps provider503 to CHATBOT_PROVIDER_BUSY/Retry-After30;
16 Customer chatbot JUnit tests rerun/pass/no skips with fake providers. Frontend
code unchanged; previous464 tests are historical, not rerun this turn.

Corrected docs/chatbot.md example/runtime notes. Backend separate handoff has
runtime receipts under ignored .local-runtime/chatbot-live/f762b968-83b9-4ac7-b32b-8b43b9c6d33a.
Frontend ignored .dart_tool/chatbot-live contains guarded operational scripts
and receipts; build/chatbot-live-overload-tests.log records current JUnit run.
The abandoned manager configuration feature was fully removed after exact
fragment/original-hash verification. Its isolated lifecycle tests passed, but
no manager source change remains. A briefly started dormant supervisor safely
refused foreign bootRun ports; disabled its recovery and shut it down without
stopping real services. Default dev-manager state now stopped; do not start it
against current bootRun ports. Original frozen environment was never patched.
No release imported, commit/push/PR or agents. clean-code-context still absent.
Untracked integration_test/frontend_release_acceptance_test.dart appeared
concurrently during this task; it was neither changed nor run here.
No remaining connection blocker; user can try the existing Chatbot tab.

<!-- BEGIN flutter-ci-repair -->
## Latest task: Flutter CI repaired and hosted pipeline passed

User authorized fixing Flutter CI, preserving all existing frontend changes and
normal app/session, and checking full local tests/build plus GitHub. No agents,
backend rollout, app install/run/drive/clear/uninstall or account login. Existing
clean-code-context files remain absent; supplied continuity workflow followed.

CI-only commit9ebbc7cb49f162cf2b2766659788b8c05a8f9c30 created on local dev,
pushed HEAD:main. Exactly5 paths: .github/workflows/flutter-ci.yml, docs/ci.md,
ai_visual_search_dialog.dart, settings_screen.dart, lookbook_screen.dart. Three
Dart edits only format existing expressions. Workflow retains Flutter3.44.0,
adds manual trigger/concurrency/30min timeout, Ubuntu24.04, no persisted checkout
credential, enforced lockfile and expanded test logs. No dependency upgrade.

Hosted run52369546691 completed success, actual job161981874764 logs:
276 Dart files format clean, analyze clean,436 tests,9 native-runner guards,
APK devDebug built. URL:
https://github.com/Imitoralog02/ecommerce_fe/actions/runs/52369546691
All setup/post steps passed. No later corrective commit was needed.

Local isolated source snapshot including pre-existing UI/cart/demo wallet changes
passed dependencies/format/analyze/452 tests/9 guards/devDebug APK. A second full
pass also included chatbot files concurrently added by another task: same452
plus9 guards/build pass. These are unit/widget and helper tests, not emulator
E2E. Windows desktop flags disabled only in verification child to avoid missing
symlink privilege; no OS/Flutter global setting change. Existing plugin Java8
warnings retained. Original checkout caches/APK were not built or replaced.

All32 initial dirty source/document files were hash-identical before publication;
none were staged. Additional chatbot changes remained outside commit and kept
in place; chatbot_screen.dart continued changing after the second snapshot.
The accessibility test also gained a Chatbot assertion afterward. Do not claim subsequent edits were covered by that snapshot. This handoff
block is the only intentional edit to the previous dirty context content.

Normal app UID/package/install/update metadata and persistent file count8 stayed
unchanged. Aggregate data hash changed: only secure storage mtime advanced into
the task window, at2026-12-28T19:27:48Z. Read-only server check found1 refresh
successor at that time, active/unrevoked with consumed predecessor;0 revocations
in task window. Other file mtimes predate baseline. Do not claim byte-identical
app data or restore old tokens over the legitimate successor. No token values
read/stored. Real app/session not used as a test fixture.

Compact evidence in backend ignored .local-runtime/flutter-ci/<UUID> (pointer
current.txt): acceptance.json, local receipts and hosted run receipt. Disposable
source/APK, private app baseline and temporary helper files are cleaned after
verification. Previous user changes remain uncommitted; local branch stays dev,
origin/main contains only the CI fix. Backend/admin work was not committed here.
<!-- END flutter-ci-repair -->

## Latest task: Gemini AI chatbot tab and backend integration

User requested a new NÉORA assistant and explicitly chose a Chatbot tab in the
bottom menu, real AI via backend, and Google Gemini. New features/chatbot has
typed reply/action models, a public RemoteChatbotRepository, bounded in-memory
conversation ViewModel and cream/olive chat screen with short topic chips,
text composer, loading/error/retry, clear conversation and allowlisted actions.
No keyword/canned fallback when Gemini is unavailable. Existing Stylist demo
and staff support ticket flows remain distinct. Corrected Help Center's daily
coin text from50 to100 to match current rewards.

MainNav keeps existing IDs0 Home/1 Shop/2 Notifications/3 Cart/4 Profile and adds
5 Chatbot. Visual order: Home, Shop, Chatbot, Notifications, Cart, Profile.
Chatbot is public; private buttons keep requireLogin. Navigation keeps chat when
switching tabs. Added HeroMode around each IndexedStack child so hidden product
tabs cannot conflict when opening login/detail routes (found in integration
widget test). Composer draft/history clear on account change; generation fences
discard old responses after clear/account changes. No persistence of chat text,
no personal orders/profile/address/tokens automatically sent to Gemini.

Backend repo is D:\app\srcvscode\ecommerce_be, with its own updated handoff.
Added POST /api/v1/chatbot/messages in Customer and Gateway route, server-only
Gemini env template, curated NÉORA knowledge/public catalog context, response
schema + action allowlist, Redis IP/global-day budgets and 128KiB body guard.
Docs/backend smoke script prepared. External edits used exact-path/SHA256 guards
under ignored .dart_tool/chatbot-backend. Did not touch real .env, DB/business
data, manager frozen environment, main service processes or Android install.
Backend docs/prioritized-roadmap.md was concurrently dirty and was preserved.

Observed final checks: 464 Flutter tests pass (39s), analyzer clean (9.2s), diff
checks clean. 17 targeted backend JUnit tests pass/no skips with fake Gemini,
catalog, MockMvc/security and rate decisions; Customer/Gateway bootJar builds
pass. A prior test tapped before the send button repainted; fixed test timing.
Final evidence: build/neora-chatbot-tests-final.log,
neora-chatbot-analyze-final.log, neora-chatbot-backend-tests.log,
neora-chatbot-backend-build.log. Preview build/editorial-previews/neora_chatbot.png
reviewed at390px; tests cover320/360px,150/200% text and keyboard.

At that earlier source-only handoff the key was absent and live acceptance was
pending; the successful live checks at the top of this file supersede that
blocker. Do not patch manager snapshots or change auth/internal secrets.
See frontend docs/chatbot.md and backend docs/neora-chatbot.md.
No agents, commit or PR by this assistant;
clean-code-context absent, direct continuity followed. Concurrent frontend Git
publication occurred in another workflow: current HEAD2e38e0a includes most
earlier UI/chat changes. Remaining dirty paths at handoff are this context,
chatbot_screen.dart draft clearing and its neora_chatbot_test.dart regression.
Do not reset/recommit the other workflow's changes or infer publication was
authorized by this task. Backend chatbot changes remain uncommitted separately.

## Previous task: reference-image layout for Profile utilities

Latest clarification: user supplied a full Profile reference after the narrow
panel adjustment and wants a broad, shallow utilities section. Removed the
extra 16px insets and 320px cap, restoring the same width as neighboring Profile
sections. Reduced card padding, header gap, icon size, title/action spacing and
coin caption to make the panel compact. User then explicitly requested less
vertical space: outer padding 14→10px, header-to-icons 16→10px, icon box 34→30px,
icon-to-label 6→4px, label-to-action 6→3px and smaller action/caption padding.
At the 390px preview it remains 350px wide and is now about 150px high (was
176px). Keep the three
existing functions and olive styling; no added financial products from reference.
10 Profile utilities tests pass including 320px/150% text; analyzer/diff checks
clean. Reviewed refreshed profile_utilities.png. Evidence:
build/profile-utilities-spacing-{tests,analyze}.log. Only the utilities widget and
this handoff changed for this correction; no device/install action.

User supplied a shopping-app utilities reference and requested matching its
layout. Reworked ProfileUtilitiesSection into one rounded white panel titled
"Tiện ích của tôi" with three evenly spaced, centered outline icons and labels.
Wallet activation uses an outlined action and 100000 VND gift caption; activated
wallet shows its actual demo balance. Coins show daily claim/actual balance and
a dot only when today's claim is available. Voucher uses neutral discovery copy
without an invented count. Kept the approved cream/olive palette and a compact
wallet/coin demo label. Existing auth gates, navigation and reward logic stay.

Only lib/features/profile/presentation/widgets/profile_utilities_section.dart
and this handoff changed in this task; preserve earlier UI/cart/reward changes.
13 targeted Profile utilities/order-shortcut/guest tests pass, including
320px/150% text layouts; analyzer and git diff --check clean. Reviewed updated
build/editorial-previews/profile_utilities.png at 390px. Logs:
build/profile-utilities-reference-tests.log and
build/profile-utilities-reference-analyze.log. Prior full 452-test suite is
historical, not rerun for this visual-only change. No new dependency, API/data
change, device/build/install, agents, commit or PR. clean-code-context still
absent; supplied continuity followed. No blocker; safe device review if asked.

## Previous task: Profile utilities, activation gift and daily coins

User requested Profile utilities with a wallet, coins and voucher warehouse;
explicitly selected 100000 VND activation gift and 100 coins/day equivalent to
100 VND. User accepted local demo wallet/coins. Added cream/olive three-card
ProfileUtilitiesSection after the existing four order shortcuts; guest cards
route to sign-in. NeoraWalletScreen confirms one-time activation and records a
separate cash transaction; NeoraCoinsScreen shows balance/equivalent, local-week
check-in calendar, daily claim and coin history. Both clearly label demo data;
no withdrawal/transfer or real checkout use. Voucher shortcut retains existing
VoucherWalletScreen routing to RemoteVoucherWalletScreen in API mode.

Extended WalletSnapshot/WalletState with isActivated and wallet transactions
with optional cashDelta (old records default zero). Initial new demo balances
are zero, no fake transaction history; old persisted data retains balances and
records. Activation id plus state flag prevents duplicate gift. Daily reward
changed 50→100, retaining per-day IDs, midnight timer, resume refresh and restart
checks. Old voucher preview daily copy and cash display now match these values.

SharedPreferencesWalletRepository accepts ownerId; main overrides it reactively
from auth state with API userId. WalletViewModel watches repository changes to
reload after account changes; pending activation cannot credit a new owner.
Each account has its own demo_wallet_v1_user_<id> key. Legacy unscoped key stays
untouched and is not assigned to an arbitrary signed-in owner. No wallet API,
actual funds, backend/business-data writes, device install or session action.

Changed main.dart; Profile screen and new widgets/profile_utilities_section;
wallet domain snapshot/transaction, mock/shared-preferences repositories,
WalletViewModel, VoucherWalletScreen and new neora_rewards_screen.dart.
Updated daily/state test expectations, added wallet_activation_test and
profile_utilities_test. Cart tab test now explicitly disposes its container
before timer invariants (Profile is also mounted in navigation's IndexedStack).
Updated README, FRONTEND_API_STATUS and FRONTEND_ROADMAP.

Checks: final full suite 452 tests pass (38s), final analyzer clean (9.2s),
git diff --check clean. Also 25 related regressions and 13 new tests pass.
Initial full run exposed two cart-tab tests needing container timer cleanup;
fixed test ownership, no app behavior workaround.
Previews under build/editorial-previews/{profile_utilities,neora_wallet,
neora_coins}.png reviewed at 390px; new layout tests include 320px/150% text.
Final logs build/profile-utilities-tests-final.log and
build/profile-utilities-analyze-final.log. Preserve previous UI/cart dirty work.
clean-code-context remains absent; supplied continuity followed. No agents,
commit or PR. No remaining blocker. Next: safe device review if requested.

## Previous task: cohesive Cart layout

User found the Cart layout fragmented after the cream/olive refresh and requested
a redesign. CartScreen now uses one bordered white sheet containing select-all,
a scrolling product list with inset separators, and a fixed payment summary.
The summary is part of the sheet's Column rather than a separate Scaffold bottom
bar; only the list expands/scrolls. Larger product photos, variant labels,
aligned price/quantity/remove controls and one grouped quantity stepper replace
individual outlined product cards. Narrow/large-text rows stack their actions.
Empty cart uses the same sheet and scrolls if space is constrained.

Changed only lib/features/cart/presentation/views/cart_screen.dart and added
test/cart_tab_layout_test.dart in this task, plus this handoff. Existing selection
keys, variant identity, quantity/remove callbacks, unavailable-item guards,
selected-only totals and checkout routing are retained. Other dirty paths are
the previous UI refresh and were preserved. No API, repository, business data,
package, backend, build/install/device action, commit or PR.

Checks: 28 cart/checkout/reconciliation/contract tests pass; 8 cart layout tests
pass at 320/360/390px including 150% text; 2 new tests cover the actual Cart tab
above its navigation dock, quantity/price synchronization, removal and fixed
summary while scrolling. Final analyzer and git diff --check are clean.
Full 437-test suite from prior task was not rerun this task.
Logs: build/cart-redesign-{regression,layout,tab-tests,analyze}.log. Visually
reviewed build/editorial-previews/cart.png and cart_tab.png (demo/widget fixtures).
The new test initially tapped before the scrolled layout repainted; fixed test
timing, no app behavior workaround. clean-code-context remains absent; follow
supplied continuity guidance. No remaining blocker. Next: device review when
requested using the existing safe workflow; no normal-app reinstall.

## Previous task: cream/olive UI refresh, Home shopping discovery

User requested a fuller UI throughout the app, especially Home, and explicitly
selected the existing cream/olive direction with a more modern appearance.
Home now has a prominent search entry, compact rounded editorial carousel,
catalog-derived image categories and an eight-product horizontal discovery rail
before the existing stylist/editorial sections. Category taps open Shop with
the matching filter; product taps open existing detail. Pull-to-refresh reloads
catalog, featured products and storefront banners. Existing lower Home sections,
login gates, remote data/error behavior and profile's four order shortcuts stay.

Shared theme distinguishes white surfaces from cream background, improves muted
text contrast, rounds default buttons/cards and styles snackbars. Navigation has
a white surface and solid olive selected indicator. Shared product cards have
bordered white containers; Shop search, profile identity, cart cards/empty state,
notification typography/empty state and detail gallery follow the same styling.
Shop sort text now flexes on narrow screens (found through category navigation).
No new package, generated asset, backend/API change, install or device action.

Changed lib/core/theme/{app_colors,app_theme}.dart, core/widgets/
floating_liquid_glass_dock.dart; home screen, editorial_home_story,
product_card_widget and new home_discovery_section; Shop/Profile/Cart/
Notifications/ProductDetail screens. Updated accessibility test to scroll to
content rather than assume a fixed page length; added Home category→Shop→back
regression in search_back_navigation_test.dart.

Checks: final full suite 437 tests pass (46s), final analyzer clean (7.8s),
git diff --check clean. Targeted navigation/accessibility 10 tests also pass.
Logs: build/ui-refresh-tests-final.log and build/ui-refresh-analyze-final.log.
Widget previews exported under
build/editorial-previews and visually reviewed Home, Shop and Profile (390px).
Preview catalog is the existing test/demo fixture, not a new live API acceptance.
No native test/build/install, no normal app/session/data changes, commit or PR.
clean-code-context skill absent at repository/Codex-home paths and searched
catalog; supplied continuity guidance followed directly. No remaining blocker.
Next: review the updated UI on device using the safe existing workflow when
requested; do not run plain native integration tests or reinstall normal app.

## Previous task: seven dev services updated and native Auth/catalog accepted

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
