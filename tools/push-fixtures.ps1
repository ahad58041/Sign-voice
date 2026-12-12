# Copies the on-phone test fixtures (plan 13.6) into the app's external
# files folder, where integration_test/model_on_device_test.dart reads them.
# Make them first with:
#   ml/.venv/Scripts/python.exe -I ml/tools/make_device_fixtures.py
# Usage, from the project root:
#   powershell -ExecutionPolicy Bypass -File tools/push-fixtures.ps1 [-Serial <adb serial>]
# The fixtures are test data only; they are not app assets and never ship.
param([string]$Serial = '')

$ErrorActionPreference = 'Stop'
$root = Split-Path -Parent $PSScriptRoot
$source = Join-Path $root 'ml/data/external/device-fixtures'
$target = '/sdcard/Android/data/com.signvoice.signvoice/files/test_fixtures'
$adb = Join-Path $env:LOCALAPPDATA 'Android/Sdk/platform-tools/adb.exe'
if (-not (Test-Path $adb)) { $adb = 'adb' }
$serialArgs = @()
if ($Serial) { $serialArgs = @('-s', $Serial) }

if (-not (Test-Path (Join-Path $source 'replay.json'))) {
    throw "No fixtures in $source. Run ml/tools/make_device_fixtures.py first."
}
& $adb @serialArgs shell mkdir -p $target
if ($LASTEXITCODE -ne 0) { throw 'adb could not create the folder. Is the app installed and the phone connected?' }
foreach ($file in Get-ChildItem $source -Filter '*.json') {
    & $adb @serialArgs push $file.FullName "$target/$($file.Name)"
    if ($LASTEXITCODE -ne 0) { throw "adb push failed for $($file.Name)" }
}
Write-Output "Fixtures copied to $target"
