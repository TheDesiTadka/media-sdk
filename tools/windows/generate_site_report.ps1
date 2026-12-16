<#
.SYNOPSIS
    Regenerates Markdown and JSON compatibility reports from existing per-site test results.
#>
[CmdletBinding()]
param(
    [string]$ReportDir = ""
)

$ErrorActionPreference = "Stop"
$RepoRoot = (Resolve-Path "$PSScriptRoot\..\..").Path
if (-not $ReportDir) { $ReportDir = Join-Path $RepoRoot "reports\site-compatibility" }
$Runner = Join-Path $RepoRoot "tools\site_lab.py"

& python $Runner report --report-dir $ReportDir
exit $LASTEXITCODE
