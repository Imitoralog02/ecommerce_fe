Set-StrictMode -Version Latest
$script:NormalPackage = 'com.ecommerce.app.ecommerce_fe'
$script:QaPackage = 'com.ecommerce.app.ecommerce_fe.e2e'

function ConvertFrom-ApkBadging([string]$Text) {
    $packageMatch = [regex]::Match($Text, "(?m)^package: name='([^']+)' ")
    $activityMatch = [regex]::Match($Text, "(?m)^launchable-activity: name='([^']+)'")
    if (-not $packageMatch.Success -or -not $activityMatch.Success) {
        throw 'APK metadata does not contain a package and launchable activity.'
    }
    [pscustomobject]@{ Package = $packageMatch.Groups[1].Value; Activity = $activityMatch.Groups[1].Value }
}

function Assert-QaApkIdentity($Identity) {
    if ($Identity.Package -cne $script:QaPackage -or
        $Identity.Activity -cne "$script:NormalPackage.MainActivity") {
        throw 'Refusing to run: APK is not the dedicated NEORA QA package/activity.'
    }
}

function ConvertFrom-AndroidPackageIdentity([string]$PackagePath, [string]$Dump, [string]$Uid) {
    if (-not $PackagePath.StartsWith('package:') -or $Uid -notmatch '^[0-9]+$') { throw 'Cannot read normal app installation identity.' }
    # Android35 reports appId rather than userId in dumpsys. run-as id -u gives
    # the actual UID independently of that version-specific field name.
    $identity = [ordered]@{ PackagePath = $PackagePath; Uid = $Uid }
    foreach ($field in @('versionCode', 'firstInstallTime', 'lastUpdateTime')) {
        $match = [regex]::Match($Dump, "(?m)^\s*$field=([^\r\n]+)")
        if (-not $match.Success) { throw 'Cannot read normal app installation identity.' }
        $identity[$field] = $match.Groups[1].Value.Trim()
    }
    $identity
}

function Get-NativeTestTarget([string]$Project, [string]$Target) {
    $directory = [IO.Path]::GetFullPath((Join-Path $Project 'integration_test')) + [IO.Path]::DirectorySeparatorChar
    $file = [IO.Path]::GetFullPath((Join-Path $Project $Target))
    if (-not $file.StartsWith($directory, [StringComparison]::OrdinalIgnoreCase) -or
        [IO.Path]::GetExtension($file) -cne '.dart' -or -not (Test-Path -LiteralPath $file -PathType Leaf)) {
        throw 'Target must be an existing Dart test under integration_test.'
    }
    $file
}

function Get-DriveArguments([string]$Snapshot, [string]$Apk, [string]$Device, [string]$Driver, [string]$Target) {
    if ($Device -notmatch '^emulator-[0-9]+$') { throw 'Select an explicit Android emulator serial.' }
    @($Snapshot, 'drive', '--no-pub', '--debug', '--no-keep-app-running',
        "--device-id=$Device", "--use-application-binary=$Apk", "--driver=$Driver", "--target=$Target")
}

function Invoke-NativeProcess {
    param([string]$Executable, [string[]]$Arguments, [string]$WorkingDirectory,
        [hashtable]$Environment = @{}, [string]$LogFile, [string]$BinaryOutputFile)
    $start = [Diagnostics.ProcessStartInfo]::new()
    $start.FileName = $Executable
    $start.WorkingDirectory = $WorkingDirectory
    $start.UseShellExecute = $false
    $start.CreateNoWindow = $true
    $start.RedirectStandardOutput = $true
    $start.RedirectStandardError = $true
    foreach ($arg in $Arguments) { $start.ArgumentList.Add($arg) }
    foreach ($key in $Environment.Keys) { $start.Environment[$key] = $Environment[$key] }
    $process = [Diagnostics.Process]::new()
    $process.StartInfo = $start
    $outputStream = $null
    $errorStream = $null
    $started = $false
    try {
        if (-not $process.Start()) { throw 'Could not start native command.' }
        $started = $true
        if ($LogFile -or $BinaryOutputFile) {
            $destination = if ($BinaryOutputFile) { $BinaryOutputFile } else { $LogFile }
            $outputStream = [IO.File]::Create($destination)
            $outputTask = $process.StandardOutput.BaseStream.CopyToAsync($outputStream)
        } else { $outputTask = $process.StandardOutput.ReadToEndAsync() }
        if ($LogFile) {
            $errorStream = [IO.File]::Create($LogFile + '.stderr')
            $errorTask = $process.StandardError.BaseStream.CopyToAsync($errorStream)
        } else { $errorTask = $process.StandardError.ReadToEndAsync() }
        $process.WaitForExit()
        $output = $outputTask.GetAwaiter().GetResult()
        $errorText = $errorTask.GetAwaiter().GetResult()
        [pscustomobject]@{ ExitCode = $process.ExitCode; Output = [string]$output; Error = [string]$errorText }
    } finally {
        if ($started -and -not $process.HasExited) { $process.Kill($true); $process.WaitForExit() }
        if ($outputStream) { $outputStream.Dispose() }
        if ($errorStream) { $errorStream.Dispose() }
        $process.Dispose()
    }
}

function Invoke-CheckedAdb {
    param([string]$Adb, [string]$Device, [string[]]$Arguments, [string]$Project, [string]$BinaryOutputFile)
    $result = Invoke-NativeProcess -Executable $Adb -Arguments (@('-s', $Device) + $Arguments) `
        -WorkingDirectory $Project -BinaryOutputFile $BinaryOutputFile
    if ($result.ExitCode -ne 0 -or $result.Error.Trim()) { throw "ADB read/QA operation failed (exit $($result.ExitCode))." }
    $result.Output.Trim()
}

function Get-ProtectedAppSnapshot {
    param([string]$Adb, [string]$Device, [string]$Project, [string]$BackupFile)
    $packagePath = Invoke-CheckedAdb $Adb $Device @('shell', 'pm', 'path', $script:NormalPackage) $Project
    if (-not $packagePath.StartsWith('package:')) { throw 'Normal app is missing. Refusing to run without a preservation baseline.' }
    $dump = Invoke-CheckedAdb $Adb $Device @('shell', 'dumpsys', 'package', $script:NormalPackage) $Project
    $uid = Invoke-CheckedAdb $Adb $Device @('exec-out', 'run-as', $script:NormalPackage, 'id', '-u') $Project
    $identity = ConvertFrom-AndroidPackageIdentity $packagePath $dump $uid
    # Values/tokens are never printed. Fingerprint persistent files, excluding caches.
    $command = "find . -type f ! -path './cache/*' ! -path './code_cache/*' -exec sha256sum {} \; | sort"
    # ArgumentList/adb preserve the command argument; extra shell quoting makes
    # Android treat the whole script as a command name.
    $manifest = Invoke-CheckedAdb $Adb $Device @('exec-out', 'run-as', $script:NormalPackage, 'sh', '-c', $command) $Project
    if (-not $manifest -or @($manifest -split "`n" | Where-Object { $_ -notmatch '^[a-f0-9]{64}  ' }).Count) { throw 'Normal app data fingerprint unavailable (debuggable app required).' }
    if ($BackupFile) {
        $null = Invoke-CheckedAdb $Adb $Device @('exec-out', 'run-as', $script:NormalPackage, 'tar', '-cf', '-',
            '--exclude=./cache', '--exclude=./code_cache', '.') $Project -BinaryOutputFile $BackupFile
        if ((Get-Item -LiteralPath $BackupFile).Length -lt 512) { throw 'App data backup is empty.' }
        $again = Invoke-CheckedAdb $Adb $Device @('exec-out', 'run-as', $script:NormalPackage, 'sh', '-c', $command) $Project
        if ($again -cne $manifest) { throw 'Normal app data changed while backing up. Retry after the app is idle.' }
    }
    $bytes = [Text.Encoding]::UTF8.GetBytes($manifest)
    [pscustomobject]@{ Identity = $identity; DataDigest = [Convert]::ToHexString([Security.Cryptography.SHA256]::HashData($bytes)); FileCount = @($manifest -split "`n").Count }
}

function Assert-ProtectedAppUnchanged($Before, $After) {
    if (($Before.Identity | ConvertTo-Json -Compress) -cne ($After.Identity | ConvertTo-Json -Compress) -or
        $Before.DataDigest -cne $After.DataDigest -or $Before.FileCount -ne $After.FileCount) {
        throw 'Normal app installation or persistent data changed. See private baseline; no automatic restore was attempted.'
    }
}

function Save-NormalArtifact([string]$File, [string]$Directory) {
    $entries = @()
    foreach ($item in @($File, ($File + '.sha1'))) {
        $exists = Test-Path -LiteralPath $item
        $copy = Join-Path $Directory ([IO.Path]::GetFileName($item))
        if ($exists) { Copy-Item -LiteralPath $item -Destination $copy }
        $entries += [pscustomobject]@{ Path = $item; Existed = $exists; Backup = $copy; Digest = if ($exists) { (Get-FileHash $copy).Hash } else { $null } }
    }
    ,$entries
}

function Restore-NormalArtifact($Entries) {
    foreach ($entry in $Entries) {
        if ($entry.Existed) {
            if ((Get-FileHash $entry.Backup).Hash -cne $entry.Digest) { throw 'Normal artifact backup changed.' }
            Copy-Item -LiteralPath $entry.Backup -Destination $entry.Path
            if ((Get-FileHash $entry.Path).Hash -cne $entry.Digest) { throw 'Normal artifact restore failed.' }
        } elseif (Test-Path -LiteralPath $entry.Path) {
            Remove-Item -LiteralPath $entry.Path -Force
        }
    }
}

function Remove-QaTestPackage {
    param([string]$Adb, [string]$Device, [string]$Project, [string]$Package)
    if ($Package -cne $script:QaPackage) { throw 'Only the exact QA package may be stopped or uninstalled.' }
    $packages = Invoke-CheckedAdb $Adb $Device @('shell', 'pm', 'list', 'packages', $Package) $Project
    if (($packages -split "`n") -ccontains "package:$script:QaPackage") {
        $null = Invoke-CheckedAdb $Adb $Device @('shell', 'am', 'force-stop', $script:QaPackage) $Project
        $null = Invoke-CheckedAdb $Adb $Device @('uninstall', $script:QaPackage) $Project
    }
}

Export-ModuleMember -Function ConvertFrom-ApkBadging, Assert-QaApkIdentity, ConvertFrom-AndroidPackageIdentity, Get-NativeTestTarget,
    Get-DriveArguments, Invoke-NativeProcess, Invoke-CheckedAdb, Get-ProtectedAppSnapshot,
    Assert-ProtectedAppUnchanged, Save-NormalArtifact, Restore-NormalArtifact, Remove-QaTestPackage
