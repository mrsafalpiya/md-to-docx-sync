<#
.SYNOPSIS
  Build md-to-docx-sync as a self-contained single-file binary and install it on Windows.

.EXAMPLE
  .\scripts\install.ps1                      # build + install to %LOCALAPPDATA%\Programs\md-to-docx-sync
  .\scripts\install.ps1 -InstallDir C:\Tools # install somewhere else
  .\scripts\install.ps1 -BuildOnly           # build into .\dist\<rid>\ without installing
  .\scripts\install.ps1 -Uninstall           # remove the binary and its PATH entry
#>
[CmdletBinding()]
param(
    [string]$InstallDir = (Join-Path $env:LOCALAPPDATA 'Programs\md-to-docx-sync'),
    [string]$Rid,
    [string]$Configuration = 'Release',
    [switch]$BuildOnly,
    [switch]$Uninstall,
    [switch]$NoPath
)

$ErrorActionPreference = 'Stop'
$AppName = 'md-to-docx-sync'
$RepoRoot = Split-Path -Parent $PSScriptRoot
$Project = Join-Path $RepoRoot 'md-to-docx-sync.csproj'
$Target = Join-Path $InstallDir "$AppName.exe"

function Get-UserPathEntries {
    $current = [Environment]::GetEnvironmentVariable('Path', 'User')
    if ([string]::IsNullOrEmpty($current)) { return @() }
    return @($current.Split(';') | Where-Object { $_ -ne '' })
}

function Test-SamePath([string]$a, [string]$b) {
    return $a.TrimEnd('\') -ieq $b.TrimEnd('\')
}

if ($Uninstall) {
    if (Test-Path $Target) {
        Remove-Item $Target -Force
        Write-Host "Removed $Target"
    } else {
        Write-Host "$Target is not installed."
    }
    if ((Test-Path $InstallDir) -and -not (Get-ChildItem $InstallDir -Force)) {
        Remove-Item $InstallDir -Force
    }
    $entries = Get-UserPathEntries
    $kept = @($entries | Where-Object { -not (Test-SamePath $_ $InstallDir) })
    if ($kept.Count -ne $entries.Count) {
        [Environment]::SetEnvironmentVariable('Path', ($kept -join ';'), 'User')
        Write-Host "Removed $InstallDir from your user PATH."
    }
    exit 0
}

if (-not $Rid) {
    $arch = [System.Runtime.InteropServices.RuntimeInformation]::OSArchitecture
    switch ($arch) {
        'X64'   { $Rid = 'win-x64' }
        'Arm64' { $Rid = 'win-arm64' }
        'X86'   { $Rid = 'win-x86' }
        default { throw "Unsupported architecture: $arch" }
    }
}

if (-not (Get-Command dotnet -ErrorAction SilentlyContinue)) {
    Write-Error @"
The .NET SDK was not found. Install the .NET 10 SDK first, e.g.:
  winget install Microsoft.DotNet.SDK.10
  or https://dotnet.microsoft.com/download
"@
    exit 1
}
$sdkVersion = (& dotnet --version) 2>$null
$sdkMajor = 0
if ($sdkVersion) { [int]::TryParse(($sdkVersion -split '\.')[0], [ref]$sdkMajor) | Out-Null }
if ($sdkMajor -lt 10) {
    Write-Error "The .NET 10 SDK or newer is required (found: $(if ($sdkVersion) { $sdkVersion } else { 'none' }))."
    exit 1
}

if (-not $env:DOTNET_CLI_TELEMETRY_OPTOUT) { $env:DOTNET_CLI_TELEMETRY_OPTOUT = '1' }
$env:DOTNET_NOLOGO = '1'

$OutDir = Join-Path $RepoRoot "dist\$Rid"
Write-Host "==> Building $AppName ($Configuration, $Rid)"
& dotnet publish $Project `
    -c $Configuration `
    -r $Rid `
    --self-contained true `
    -p:PublishSingleFile=true `
    -p:IncludeNativeLibrariesForSelfExtract=true `
    -p:DebugType=None `
    -o $OutDir
if ($LASTEXITCODE -ne 0) { throw "dotnet publish failed with exit code $LASTEXITCODE" }

$Built = Join-Path $OutDir "$AppName.exe"
if (-not (Test-Path $Built)) { throw "Build finished but $Built was not found." }
Write-Host "==> Built $Built"

if ($BuildOnly) { exit 0 }

Write-Host "==> Installing to $Target"
New-Item -ItemType Directory -Force -Path $InstallDir | Out-Null
Copy-Item $Built $Target -Force

if (-not $NoPath) {
    $entries = Get-UserPathEntries
    if (-not ($entries | Where-Object { Test-SamePath $_ $InstallDir })) {
        [Environment]::SetEnvironmentVariable('Path', (($entries + $InstallDir) -join ';'), 'User')
        Write-Host "Added $InstallDir to your user PATH. Open a new terminal to use '$AppName'."
    }
    if (-not ($env:Path.Split(';') | Where-Object { Test-SamePath $_ $InstallDir })) {
        $env:Path = "$env:Path;$InstallDir"
    }
}

Write-Host "==> Installed $AppName to $Target"
