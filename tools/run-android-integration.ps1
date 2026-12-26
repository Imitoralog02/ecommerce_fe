#requires -Version 7.2
[CmdletBinding()]
param(
    [ValidatePattern('^emulator-[0-9]+$')][string]$Device = 'emulator-5554',
    [string]$Target = 'integration_test/runner_isolation_test.dart',
    [string]$DefinesFile,
    [string]$TestApk,
    [switch]$ProbeFailure
)
$ErrorActionPreference = 'Stop'
Set-StrictMode -Version Latest
Import-Module (Join-Path $PSScriptRoot 'native_runner/NativeRunner.psm1') -Force
$project = (Resolve-Path (Join-Path $PSScriptRoot '..')).Path
$targetPath = Get-NativeTestTarget $project $Target
if ($ProbeFailure -and [IO.Path]::GetFileName($targetPath) -cne 'runner_isolation_test.dart') { throw 'ProbeFailure is only supported by the local isolation probe.' }
$properties = Get-Content (Join-Path $project 'android/local.properties')
function Read-LocalProperty([string]$Name) {
    $line = @($properties | Where-Object { $_.StartsWith($Name + '=') })
    if ($line.Count -ne 1) { throw "Missing $Name in android/local.properties." }
    $line[0].Substring($Name.Length + 1).Replace('\\', '\').Replace('\:', ':')
}
$flutterSdk = Read-LocalProperty 'flutter.sdk'
$androidSdk = Read-LocalProperty 'sdk.dir'
$dart = Join-Path $flutterSdk 'bin/cache/dart-sdk/bin/dart.exe'
$flutter = Join-Path $flutterSdk 'bin/cache/flutter_tools.snapshot'
$adb = Join-Path $androidSdk 'platform-tools/adb.exe'
$aapt = (Get-ChildItem (Join-Path $androidSdk 'build-tools/*/aapt.exe') | Sort-Object FullName -Descending | Select-Object -First 1).FullName
foreach ($tool in @($dart, $flutter, $adb, $aapt)) { if (-not (Test-Path -LiteralPath $tool)) { throw 'Android/Flutter toolchain is incomplete.' } }
$driver = Join-Path $project 'test_driver/android_integration.dart'
if ($DefinesFile) { $DefinesFile = (Resolve-Path -LiteralPath $DefinesFile).Path }
function Read-QaIdentity([string]$Apk) {
    $result = Invoke-NativeProcess $aapt @('dump', 'badging', $Apk) $project
    if ($result.ExitCode -ne 0) { throw 'aapt could not read APK.' }
    $identity = ConvertFrom-ApkBadging $result.Output
    Assert-QaApkIdentity $identity
    $identity
}
# Reject a supplied normal/foreign APK BEFORE any ADB call.
if ($TestApk) { $TestApk = (Resolve-Path -LiteralPath $TestApk).Path; $null = Read-QaIdentity $TestApk }
$directory = Join-Path $project '.dart_tool/android-integration'
$null = New-Item -ItemType Directory -Path $directory -Force
$lock = [IO.File]::Open((Join-Path $directory 'runner.lock'), [IO.FileMode]::OpenOrCreate, [IO.FileAccess]::ReadWrite, [IO.FileShare]::None)
$run = Join-Path $directory ('runs/' + [DateTime]::UtcNow.ToString('yyyyMMddTHHmmssZ') + '-' + [Guid]::NewGuid().ToString('N').Substring(0, 8))
$null = New-Item -ItemType Directory -Path $run -Force
$audit = [ordered]@{ Device = $Device; Target = $Target; StartedAt = [DateTime]::UtcNow.ToString('o'); ProtectedPackage = 'com.ecommerce.app.ecommerce_fe'; QaPackage = 'com.ecommerce.app.ecommerce_fe.e2e'; ProtectedAppUnchanged = $false; NormalArtifactUnchanged = $false; QaPackageRemoved = $false; TestExitCode = $null; Errors = @() }
$before = $null
$artifact = $null
$apkReadLock = $null
$failure = $null
try {
    $emulator = Invoke-CheckedAdb $adb $Device @('shell', 'getprop', 'ro.kernel.qemu') $project
    if ($emulator -cne '1') { throw 'Selected device is not an Android emulator.' }
    $existingQa = Invoke-CheckedAdb $adb $Device @('shell', 'pm', 'list', 'packages', 'com.ecommerce.app.ecommerce_fe.e2e') $project
    if (($existingQa -split "`n") -ccontains 'package:com.ecommerce.app.ecommerce_fe.e2e') { throw 'QA package already installed. Inspect it before starting a fresh disposable test.' }
    $before = Get-ProtectedAppSnapshot $adb $Device $project -BackupFile (Join-Path $run 'normal-app-data.private.tar')
    $before | ConvertTo-Json -Depth 5 | Set-Content (Join-Path $run 'before.json')
    # Business definitions and app data backups remain inside ignored .dart_tool.
    $defines = @()
    if ($DefinesFile) {
        $copy = Join-Path $run 'defines.private.json'
        Copy-Item -LiteralPath $DefinesFile -Destination $copy
        $defines += "--dart-define-from-file=$copy"
    }
    if ($ProbeFailure) { $defines += '--dart-define=NATIVE_RUNNER_FORCE_FAILURE=true' }
    $qaApk = Join-Path $run 'qa-test.private.apk'
    if ($TestApk) { Copy-Item -LiteralPath $TestApk -Destination $qaApk }
    else {
        $output = Join-Path $project 'build/app/outputs/flutter-apk/app-dev-debug.apk'
        $artifact = Save-NormalArtifact $output $run
        try {
            Write-Host 'Building a QA APK; the normal installed app is not touched.'
            $build = Invoke-NativeProcess $dart (@($flutter, 'build', 'apk', '--debug', '--flavor=dev', "--target=$targetPath") + $defines) $project `
                -Environment @{ ORG_GRADLE_PROJECT_NEORA_E2E = 'true' } -LogFile (Join-Path $run 'build.log')
            if ($build.ExitCode -ne 0) { throw 'QA APK build failed. See private run build.log.' }
            $null = Read-QaIdentity $output
            Copy-Item -LiteralPath $output -Destination $qaApk
        } finally { Restore-NormalArtifact $artifact }
    }
    $audit.NormalArtifactUnchanged = $true
    $apkReadLock = [IO.File]::Open($qaApk, [IO.FileMode]::Open, [IO.FileAccess]::Read, [IO.FileShare]::Read)
    $identity = Read-QaIdentity $qaApk
    $audit.ApkPackage = $identity.Package
    $audit.ApkSha256 = (Get-FileHash $qaApk).Hash
    $argsForDrive = Get-DriveArguments $flutter $qaApk $Device $driver $targetPath
    Write-Host 'Running only the verified, pinned QA APK with flutter drive.'
    $drive = Invoke-NativeProcess $dart $argsForDrive $project -LogFile (Join-Path $run 'drive.log')
    $audit.TestExitCode = $drive.ExitCode
    if ($drive.ExitCode -ne 0) { throw 'Native test failed. Preservation checks and QA-only cleanup still run.' }
} catch { $failure = $_; $audit.Errors += $_.Exception.Message }
finally {
    if ($apkReadLock) { $apkReadLock.Dispose() }
    try {
        if ($before) {
            Remove-QaTestPackage $adb $Device $project -Package 'com.ecommerce.app.ecommerce_fe.e2e'
            $audit.QaPackageRemoved = $true
            $after = Get-ProtectedAppSnapshot $adb $Device $project
            $after | ConvertTo-Json -Depth 5 | Set-Content (Join-Path $run 'after.json')
            Assert-ProtectedAppUnchanged $before $after
            $audit.ProtectedAppUnchanged = $true
        }
    } catch { $audit.Errors += $_.Exception.Message; if (-not $failure) { $failure = $_ } }
    $audit.CompletedAt = [DateTime]::UtcNow.ToString('o')
    $audit | ConvertTo-Json -Depth 6 | Set-Content (Join-Path $run 'result.json')
    $lock.Dispose()
    Write-Host "Run evidence: $run"
    Write-Host "Normal app unchanged: $($audit.ProtectedAppUnchanged); QA package removed: $($audit.QaPackageRemoved)"
}
if ($failure) { throw $failure }
Write-Host 'PASS: native test completed and normal app installation/persistent data are unchanged.'
