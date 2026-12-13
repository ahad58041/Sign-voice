# Runs the on-phone tests (plan 13.6) without losing the app's data.
#
# `flutter test integration_test` on a device UNINSTALLS the app when it
# finishes, which deletes history and settings (found 12 Dec 2026). This
# script backs up the database and settings first, runs the tests, puts the
# normal debug app back with `adb install -r`, restores the data and grants
# the camera again. Debug builds only (it uses run-as).
#
# Usage, from the project root:
#   powershell -ExecutionPolicy Bypass -File tools/device-tests.ps1 -Serial <ip:port or serial>
# Flutter cannot parse the mDNS name of wireless debugging; connect with
# `adb connect <ip:port>` (see `adb mdns services`) and pass that.
param([Parameter(Mandatory = $true)][string]$Serial)

$ErrorActionPreference = 'Stop'
$root = Split-Path -Parent $PSScriptRoot
$app = Join-Path $root 'signvoice'
$package = 'com.signvoice.signvoice'
$adb = Join-Path $env:LOCALAPPDATA 'Android/Sdk/platform-tools/adb.exe'
$backup = Join-Path $env:TEMP "signvoice-data-$(Get-Date -Format yyyyMMdd-HHmmss).tar"

function Invoke-Adb { & $adb -s $Serial @args; if ($LASTEXITCODE -ne 0) { throw "adb $args failed" } }

# 1. Back up history and settings (cmd keeps the tar bytes intact).
cmd /c "`"$adb`" -s $Serial exec-out run-as $package tar -cf - databases shared_prefs > `"$backup`""
if ((Get-Item $backup).Length -lt 1024) { throw "Backup of $package looks empty; stopping before any install." }
Write-Output "Backed up app data to $backup"

# 2. Fixtures and tests.
& powershell -ExecutionPolicy Bypass -File (Join-Path $PSScriptRoot 'push-fixtures.ps1') -Serial $Serial
Push-Location $app
try {
    flutter test integration_test -d $Serial
    $testsFailed = $LASTEXITCODE -ne 0

    # 3. The normal app back, then the data.
    flutter build apk --debug
    Invoke-Adb install -r build/app/outputs/flutter-apk/app-debug.apk
} finally { Pop-Location }
Invoke-Adb shell am force-stop $package
cmd /c "`"$adb`" -s $Serial exec-in run-as $package tar -xf - < `"$backup`""
Invoke-Adb shell pm grant $package android.permission.CAMERA
Write-Output "Restored app data from $backup"
if ($testsFailed) { throw 'On-phone tests failed (data restored).' }
Write-Output 'On-phone tests passed; data restored.'
