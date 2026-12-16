<#
.SYNOPSIS
    Prepares user-level isolated test directories and verifies Dart/Python dependencies without global installs.
#>
[CmdletBinding()]
param(
    [string]$ReportDir = "",
    [string]$FixtureCacheDir = ""
)

$ErrorActionPreference = "Stop"
$RepoRoot = (Resolve-Path "$PSScriptRoot\..\..").Path
if (-not $ReportDir) { $ReportDir = Join-Path $RepoRoot "reports\site-compatibility" }
if (-not $FixtureCacheDir) { $FixtureCacheDir = Join-Path $RepoRoot "tests\site-compatibility\fixtures-cache" }

New-Item -ItemType Directory -Force -Path $ReportDir | Out-Null
New-Item -ItemType Directory -Force -Path $FixtureCacheDir | Out-Null

& "$PSScriptRoot\check_environment.ps1"

$isolatedDart = Join-Path $env:LOCALAPPDATA "dart-sdk-isolated\dart-sdk\bin\dart.exe"
$dartCmd = (Get-Command dart -ErrorAction SilentlyContinue).Source
if (-not $dartCmd -and (Test-Path $isolatedDart)) {
    $dartCmd = $isolatedDart
}

if ($dartCmd) {
    Write-Host "Running dart pub get in $RepoRoot\sdk\dart ..."
    Push-Location (Join-Path $RepoRoot "sdk\dart")
    try {
        & $dartCmd pub get
    } finally {
        Pop-Location
    }
} else {
    Write-Warning "Dart SDK not found. Python-based site lab checks will still run, while Dart runtime checks will be marked SKIPPED/BLOCKED."
}

Write-Host "Test environment initialized:"
Write-Host "  ReportDir      : $ReportDir"
Write-Host "  FixtureCacheDir: $FixtureCacheDir"
