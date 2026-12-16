<#
.SYNOPSIS
    Runs compatibility tests for a single configured provider in plugin and no-plugin modes.
#>
[CmdletBinding()]
param(
    [Parameter(Mandatory = $true)]
    [string]$ProviderId,
    [ValidateSet("both", "plugin", "no-plugin")]
    [string]$Mode = "both",
    [switch]$Live,
    [string]$ReportDir = ""
)

$ErrorActionPreference = "Stop"
$RepoRoot = (Resolve-Path "$PSScriptRoot\..\..").Path
if (-not $ReportDir) { $ReportDir = Join-Path $RepoRoot "reports\site-compatibility" }
$Runner = Join-Path $RepoRoot "tools\site_lab.py"

$argsList = @($Runner, "run-site", "--provider", $ProviderId, "--mode", $Mode, "--report-dir", $ReportDir)
if ($Live) { $argsList += "--live" }

& python @argsList
exit $LASTEXITCODE
