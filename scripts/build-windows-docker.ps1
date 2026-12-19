param(
    [Parameter(Mandatory)][ValidatePattern('^\d+\.\d+\.\d+$')][string]$Version,
    [string]$Image = 'mcr.microsoft.com/windows/server:ltsc2022'
)
$ErrorActionPreference = 'Stop'
$root = (Resolve-Path "$PSScriptRoot\..").Path
$vswhere = "${env:ProgramFiles(x86)}\Microsoft Visual Studio\Installer\vswhere.exe"
$vs = & $vswhere -latest -products '*' -requires Microsoft.VisualStudio.Component.VC.Tools.x86.x64 -property installationPath
if (!$vs) { throw 'MSVC x64 build tools not found' }
$kits = "${env:ProgramFiles(x86)}\Windows Kits\10"
$sdk = (Get-ChildItem "$kits\Include" -Directory | Where-Object { Test-Path "$($_.FullName)\um\Windows.h" } |
    Sort-Object { [version]$_.Name } -Descending | Select-Object -First 1).Name
$msvc = (Get-Content "$vs\VC\Auxiliary\Build\Microsoft.VCToolsVersion.default.txt").Trim()
$crt = (Get-ChildItem "$vs\VC\Redist\MSVC\*\x64\Microsoft.VC*.CRT" -Directory | Sort-Object FullName -Descending | Select-Object -First 1).FullName
$cmake = Split-Path (Split-Path (Get-Command cmake.exe).Source)
$git = Split-Path (Split-Path (Get-Command git.exe).Source)
$ffmpeg = (Get-Command ffmpeg.exe).Source
if ($ffmpeg -like '*\chocolatey\bin\*') {
    $ffmpeg = (Get-ChildItem "$env:ChocolateyInstall\lib\ffmpeg" -Recurse -Filter ffmpeg.exe | Select-Object -First 1).FullName
}
$tools = New-Item -ItemType Directory -Force "$root\build-win-tools"
# Chocolatey may expose a launcher that cannot resolve its target in Docker.
Copy-Item "$vs\Common7\IDE\CommonExtensions\Microsoft\CMake\Ninja\ninja.exe" $tools
Copy-Item $ffmpeg $tools

# Keep the toolchain read-only. Only the checkout receives build outputs.
docker run --rm --workdir C:\src -e "VERSION=$Version" -e "SDK=$sdk" `
    -v "${root}:C:\src" -v "$vs\VC\Tools\MSVC\${msvc}:C:\msvc:ro" `
    -v "${kits}:C:\kits:ro" -v "${crt}:C:\crt:ro" `
    -v "${cmake}:C:\cmake:ro" -v "${git}:C:\git:ro" `
    -v "${env:VCPKG_INSTALLATION_ROOT}:C:\vcpkg:ro" `
    -v "C:\vcpkg_installed:C:\vcpkg_installed:ro" `
    $Image cmd /S /C scripts\windows-container.cmd
if ($LASTEXITCODE) { throw "Windows container failed ($LASTEXITCODE)" }
