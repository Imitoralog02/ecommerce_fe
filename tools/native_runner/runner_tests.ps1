#requires -Version 7.2
$ErrorActionPreference = 'Stop'
Set-StrictMode -Version Latest
Import-Module (Join-Path $PSScriptRoot 'NativeRunner.psm1') -Force
$passed = 0
function Check([bool]$Condition, [string]$Message) { if (-not $Condition) { throw $Message } }
function Reject([scriptblock]$Action, [string]$Message) {
    $rejected = $false
    try { & $Action } catch { $rejected = $true }
    Check $rejected $Message
}
function Case([string]$Name, [scriptblock]$Action) { & $Action; $script:passed++; Write-Host "PASS $Name" }
$temp = Join-Path ([IO.Path]::GetTempPath()) ('neora-runner-' + [Guid]::NewGuid().ToString('N'))
$null = New-Item -ItemType Directory -Path $temp
try {
    Case 'Android35 appId and earlier userId formats retain actual UID and install metadata' {
        foreach ($field in @('appId', 'userId')) {
            $identity = ConvertFrom-AndroidPackageIdentity 'package:/data/app/base.apk' "$field=10100`nversionCode=1 minSdk=24`nfirstInstallTime=original`nlastUpdateTime=original" '10100'
            Check ($identity.Uid -ceq '10100' -and $identity.firstInstallTime -ceq 'original') 'Install metadata changed'
        }
        Reject { ConvertFrom-AndroidPackageIdentity 'package:/data/app/base.apk' 'incomplete dump' '10100' } 'Incomplete identity accepted'
    }
    Case 'APK identity requires exact QA package and activity' {
        foreach ($package in @('com.ecommerce.app.ecommerce_fe', 'org.example.app', 'com.ecommerce.app.ecommerce_fe.e2e.extra')) {
            Reject { Assert-QaApkIdentity (ConvertFrom-ApkBadging "package: name='$package' versionCode='1' `nlaunchable-activity: name='com.ecommerce.app.ecommerce_fe.MainActivity'") } 'Unsafe APK accepted'
        }
        Assert-QaApkIdentity (ConvertFrom-ApkBadging "package: name='com.ecommerce.app.ecommerce_fe.e2e' versionCode='1' `nlaunchable-activity: name='com.ecommerce.app.ecommerce_fe.MainActivity'")
        Reject { ConvertFrom-ApkBadging 'invalid metadata' } 'Invalid badging accepted'
    }
    Case 'cleanup rejects normal and foreign packages before any ADB command' {
        foreach ($package in @('com.ecommerce.app.ecommerce_fe', 'com.ecommerce.app.ecommerce_fe.e2e.extra')) {
            $message = ''
            try { Remove-QaTestPackage -Adb 'does-not-exist.exe' -Device emulator-5554 -Project $temp -Package $package } catch { $message = $_.Exception.Message }
            Check ($message -like 'Only the exact QA package*') 'Cleanup did not fail at package boundary'
        }
    }
    Case 'driver pins the supplied immutable APK independently from normal cache' {
        $qa = Join-Path $temp 'verified qa.apk'
        $argsForDrive = @(Get-DriveArguments 'flutter_tools.snapshot' $qa emulator-5554 'driver.dart' 'test.dart')
        Check ($argsForDrive -ccontains "--use-application-binary=$qa") 'Prebuilt binary is missing'
        Check ($argsForDrive -ccontains '--no-keep-app-running') 'Cleanup policy is missing'
        Reject { Get-DriveArguments 'snapshot' $qa 'physical-device' 'driver' 'test' } 'Implicit/physical device accepted'
    }
    Case 'test target rejects path traversal and non-test files' {
        $null = New-Item -ItemType Directory -Path (Join-Path $temp 'integration_test')
        Set-Content (Join-Path $temp 'integration_test/test.dart') 'test'
        Set-Content (Join-Path $temp 'outside.dart') 'outside'
        $null = Get-NativeTestTarget $temp 'integration_test/test.dart'
        Reject { Get-NativeTestTarget $temp 'integration_test/../outside.dart' } 'Traversal accepted'
        Reject { Get-NativeTestTarget $temp 'integration_test/missing.dart' } 'Missing file accepted'
    }
    Case 'normal APK and sidecar restore even after a failed QA build' {
        $apk = Join-Path $temp 'app-debug.apk'
        $backup = Join-Path $temp 'artifact-backup'
        $null = New-Item -ItemType Directory -Path $backup
        [IO.File]::WriteAllBytes($apk, [byte[]](1, 2, 3, 4)); Set-Content ($apk + '.sha1') 'normal-sidecar'
        $saved = Save-NormalArtifact $apk $backup
        Check ($saved.Count -eq 2) 'Artifact and sidecar must both be backed up'
        try { Set-Content $apk 'partial QA build'; throw 'simulated build failure' } catch {} finally { Restore-NormalArtifact $saved }
        Check ((Get-FileHash $apk).Hash -ceq $saved[0].Digest) 'Normal APK changed'
        Check ((Get-FileHash ($apk + '.sha1')).Hash -ceq $saved[1].Digest) 'Sidecar changed'
    }
    Case 'a previously missing artifact is not left behind by a failed build' {
        $apk = Join-Path $temp 'missing.apk'
        $saved = Save-NormalArtifact $apk $temp
        Set-Content $apk 'partial QA build'; Set-Content ($apk + '.sha1') 'qa hash'
        Restore-NormalArtifact $saved
        Check (-not (Test-Path $apk) -and -not (Test-Path ($apk + '.sha1'))) 'Partial build artifacts remain'
    }
    Case 'data/UID/install metadata differences fail preservation check' {
        $before = [pscustomobject]@{ Identity = [ordered]@{ UID = '10100'; Installed = 'original' }; DataDigest = 'original'; FileCount = 5 }
        Assert-ProtectedAppUnchanged $before $before
        foreach ($after in @(
            [pscustomobject]@{ Identity = [ordered]@{ UID = '10101'; Installed = 'original' }; DataDigest = 'original'; FileCount = 5 },
            [pscustomobject]@{ Identity = $before.Identity; DataDigest = 'changed'; FileCount = 5 },
            [pscustomobject]@{ Identity = $before.Identity; DataDigest = 'original'; FileCount = 4 }
        )) { Reject { Assert-ProtectedAppUnchanged $before $after } 'Mutated normal app accepted' }
    }
    Case 'native process reports failure and preserves argument boundaries' {
        $script = Join-Path $temp 'argument probe.ps1'
        Set-Content $script 'param([string]$Value) [Console]::Write($Value); exit 7'
        $process = Invoke-NativeProcess (Get-Process -Id $PID).Path @('-NoProfile', '-File', $script, 'space and literal $value') $temp
        Check ($process.ExitCode -eq 7 -and $process.Output -ceq 'space and literal $value') 'Process exit/arguments changed'
    }
    Write-Host "All $passed native-runner guard tests passed."
} finally {
    # Exact temporary directory created above, verified under the system temp root.
    $resolved = [IO.Path]::GetFullPath($temp)
    $tempRoot = [IO.Path]::GetFullPath([IO.Path]::GetTempPath())
    if (-not $resolved.StartsWith($tempRoot, [StringComparison]::OrdinalIgnoreCase) -or
        [IO.Path]::GetFileName($resolved) -notmatch '^neora-runner-[a-f0-9]{32}$') { throw 'Unsafe test temporary path' }
    Remove-Item -LiteralPath $resolved -Recurse -Force
}
