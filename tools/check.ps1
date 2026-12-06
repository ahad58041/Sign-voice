# SignVoice project check (plan 16.1 and 16.4).
#
# Runs, in order: flutter analyze, dart format check, flutter test, a web
# build (catches imports that break the browser preview), and the ml/
# unit tests (stdlib unittest, so no extra package) once they exist. Stops at the first failure and exits with code 1.
#
# Usage, from anywhere:
#   powershell -ExecutionPolicy Bypass -File tools/check.ps1
#   powershell -ExecutionPolicy Bypass -File tools/check.ps1 -SkipWeb

param(
    [switch]$SkipWeb
)

$ErrorActionPreference = 'Stop'
$root = Split-Path -Parent $PSScriptRoot
$app = Join-Path $root 'signvoice'

function Invoke-Step {
    param([string]$Name, [scriptblock]$Action)
    Write-Host ''
    Write-Host "== $Name" -ForegroundColor Cyan
    & $Action
    if ($LASTEXITCODE -ne 0) {
        Write-Host "FAILED: $Name" -ForegroundColor Red
        exit 1
    }
}

Push-Location $app
try {
    Invoke-Step 'flutter analyze' { flutter analyze }

    # dart format fails on a missing path, so pass only folders that exist.
    $formatDirs = @('lib', 'test', 'integration_test') | Where-Object { Test-Path $_ }
    Invoke-Step 'dart format (check only)' {
        dart format --output=none --set-exit-if-changed @formatDirs
    }

    Invoke-Step 'flutter test' { flutter test }

    if ($SkipWeb) {
        Write-Host ''
        Write-Host '== web build skipped (-SkipWeb)' -ForegroundColor Yellow
    } else {
        Invoke-Step 'flutter build web' { flutter build web --no-web-resources-cdn --no-wasm-dry-run }
    }
} finally {
    Pop-Location
}

$mlTests = Join-Path $root 'ml\tests'
if (Test-Path $mlTests) {
    $python = Join-Path $root 'ml\.venv\Scripts\python.exe'
    if (-not (Test-Path $python)) {
        Write-Host "FAILED: ml/tests exists but ml/.venv is missing (plan 9.6)" -ForegroundColor Red
        exit 1
    }
    Invoke-Step 'ml unit tests' { & $python -I -m unittest discover -s $mlTests }
} else {
    Write-Host ''
    Write-Host '== ml unit tests skipped: ml/tests does not exist yet' -ForegroundColor Yellow
}

Write-Host ''
Write-Host 'All checks passed.' -ForegroundColor Green
exit 0
