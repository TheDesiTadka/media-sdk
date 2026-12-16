<#
.SYNOPSIS
    Checks local Windows 10/11 toolchain availability for the Media SDK Per-Site Compatibility Lab.
#>
[CmdletBinding()]
param(
    [switch]$Json
)

$ErrorActionPreference = "SilentlyContinue"

function Resolve-ToolPath {
    param([string]$Name, [string[]]$ExtraPaths = @())
    $cmd = Get-Command $Name -ErrorAction SilentlyContinue | Select-Object -First 1
    if ($cmd) { return $cmd.Source }
    foreach ($p in $ExtraPaths) {
        if ($p -and (Test-Path $p)) { return $p }
    }
    return $null
}

$isolatedDart = Join-Path $env:LOCALAPPDATA "dart-sdk-isolated\dart-sdk\bin\dart.exe"
$dartPath = Resolve-ToolPath -Name "dart" -ExtraPaths @($isolatedDart)
$flutterPath = Resolve-ToolPath -Name "flutter"
$pythonPath = Resolve-ToolPath -Name "python"
$nodePath = Resolve-ToolPath -Name "node"
$javaPath = Resolve-ToolPath -Name "java"
$androidSdk = if ($env:ANDROID_SDK_ROOT) { $env:ANDROID_SDK_ROOT } elseif ($env:ANDROID_HOME) { $env:ANDROID_HOME } else { $null }

$result = [ordered]@{
    os = [System.Environment]::OSVersion.VersionString
    architecture = [System.Runtime.InteropServices.RuntimeInformation]::OSArchitecture.ToString()
    dart = @{
        available = [bool]$dartPath
        path = $dartPath
        version = if ($dartPath) { (& $dartPath --version 2>&1) -join " " } else { $null }
    }
    flutter = @{
        available = [bool]$flutterPath
        path = $flutterPath
        version = if ($flutterPath) { ((& $flutterPath --version 2>&1) | Select-Object -First 1) } else { $null }
    }
    python = @{
        available = [bool]$pythonPath
        path = $pythonPath
        version = if ($pythonPath) { (& $pythonPath --version 2>&1) -join " " } else { $null }
    }
    node = @{
        available = [bool]$nodePath
        path = $nodePath
        version = if ($nodePath) { (& $nodePath --version 2>&1) -join " " } else { $null }
    }
    java = @{
        available = [bool]$javaPath
        path = $javaPath
        version = if ($javaPath) { ((& $javaPath -version 2>&1) | Select-Object -First 1) } else { $null }
    }
    android_sdk = @{
        available = [bool]($androidSdk -and (Test-Path $androidSdk))
        path = $androidSdk
    }
}

if ($Json) {
    $result | ConvertTo-Json -Depth 4
} else {
    Write-Host "=== Media SDK Windows Environment Check ==="
    Write-Host "OS: $($result.os) ($($result.architecture))"
    foreach ($tool in @("dart", "flutter", "python", "node", "java", "android_sdk")) {
        $entry = $result[$tool]
        $status = if ($entry.available) { "AVAILABLE" } else { "MISSING" }
        Write-Host ("{0,-12}: {1,-10} {2}" -f $tool, $status, $entry.path)
    }
}
