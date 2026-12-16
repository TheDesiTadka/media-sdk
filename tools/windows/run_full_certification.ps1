<#
.SYNOPSIS
    Single Windows entry point for Media SDK Full Production Certification.
#>
[CmdletBinding()]
param(
    [switch]$Live,
    [string]$ProviderId = ""
)

$ErrorActionPreference = "Stop"
$RepoRoot = (Resolve-Path "$PSScriptRoot\..\..").Path
$DartDir = Join-Path $RepoRoot "sdk\dart"
$FlutterDir = Join-Path $RepoRoot "examples\flutter"

Write-Host "=== Media SDK Full Certification (Windows) ==="
& "$PSScriptRoot\check_environment.ps1"

$isolatedDart = Join-Path $env:LOCALAPPDATA "dart-sdk-isolated\dart-sdk\bin\dart.exe"
$dartExe = (Get-Command dart -ErrorAction SilentlyContinue).Source
if (-not $dartExe -and (Test-Path $isolatedDart)) { $dartExe = $isolatedDart }
if (-not $dartExe) {
    Write-Error "MANDATORY CHECK FAILED: Dart SDK not found."
    exit 1
}

$failed = $false

# 1. Dart SDK checks
Push-Location $DartDir
try {
    & $dartExe pub get; if ($LASTEXITCODE -ne 0) { $failed = $true }
    & $dartExe format --output=none --set-exit-if-changed .; if ($LASTEXITCODE -ne 0) { $failed = $true }
    & $dartExe analyze --fatal-infos; if ($LASTEXITCODE -ne 0) { $failed = $true }
    & $dartExe test -r expanded; if ($LASTEXITCODE -ne 0) { $failed = $true }
} finally {
    Pop-Location
}

# 2. Python, Schema, Registry, Config, Security & TypeScript checks
Push-Location $RepoRoot
try {
    & python tools\validate_plugins.py; if ($LASTEXITCODE -ne 0) { $failed = $true }
    & python tools\validate_registry.py; if ($LASTEXITCODE -ne 0) { $failed = $true }
    & python tools\validate_configs.py; if ($LASTEXITCODE -ne 0) { $failed = $true }
    & python -m unittest discover -s tests -v; if ($LASTEXITCODE -ne 0) { $failed = $true }
    & python -m unittest discover -s sdk\python\tests -v; if ($LASTEXITCODE -ne 0) { $failed = $true }
    & node tests\interoperability\ts_conformance.ts; if ($LASTEXITCODE -ne 0) { $failed = $true }

    if ($ProviderId) {
        if ($Live) {
            & python tools\site_lab.py --provider $ProviderId --live
        } else {
            & python tools\site_lab.py --provider $ProviderId --fixture
        }
    } else {
        if ($Live) {
            & python tools\site_lab.py --all --live
        } else {
            & python tools\site_lab.py --all --fixture
        }
    }
    if ($LASTEXITCODE -ne 0) { $failed = $true }
} finally {
    Pop-Location
}

# 3. Optional Flutter check (reported as BLOCKED if Flutter SDK is missing)
$flutterExe = (Get-Command flutter -ErrorAction SilentlyContinue).Source
if ($flutterExe) {
    Push-Location $FlutterDir
    try {
        & $flutterExe pub get
        & $flutterExe analyze
    } finally {
        Pop-Location
    }
} else {
    Write-Warning "Flutter SDK not installed locally: Flutter verification is BLOCKED."
}

if ($failed) {
    Write-Error "Certification failed: one or more mandatory checks returned non-zero."
    exit 1
}

Write-Host "ALL MANDATORY CERTIFICATION CHECKS PASSED."
exit 0
