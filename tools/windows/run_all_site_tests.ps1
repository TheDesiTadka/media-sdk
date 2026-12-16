<#
.SYNOPSIS
    Runs compatibility tests independently for every configured provider and generates consolidated reports.
#>
[CmdletBinding()]
param(
    [ValidateSet("both", "plugin", "no-plugin")]
    [string]$Mode = "both",
    [switch]$Live,
    [string]$ReportDir = ""
)

$ErrorActionPreference = "Stop"
$RepoRoot = (Resolve-Path "$PSScriptRoot\..\..").Path
if (-not $ReportDir) { $ReportDir = Join-Path $RepoRoot "reports\site-compatibility" }
$Runner = Join-Path $RepoRoot "tools\site_lab.py"

$argsList = @($Runner, "run-all", "--mode", $Mode, "--report-dir", $ReportDir)
if ($Live) { $argsList += "--live" }

& python @argsList
exit $LASTEXITCODE
