# Builds the release APK and copies it to build\apk\DailyDose_<date>_<time>.apk
#
#   powershell -ExecutionPolicy Bypass -File tool\build_apk.ps1
#   powershell -ExecutionPolicy Bypass -File tool\build_apk.ps1 -SkipBuild   # just rename the last build
#
# Flutter always writes build\app\outputs\flutter-apk\app-release.apk; this
# leaves that file alone (flutter run/install expect it) and adds a named copy.

param([switch]$SkipBuild)

$ErrorActionPreference = 'Stop'
$root = Split-Path -Parent $PSScriptRoot
Set-Location $root

if (-not (Test-Path (Join-Path $root 'android\key.properties'))) {
    Write-Warning 'No android\key.properties: signing with the debug key (fine to share, not for the Play Store). See docs\FINISH_SETUP.md step 1.'
}

if (-not $SkipBuild) {
    flutter build apk --release
    if ($LASTEXITCODE -ne 0) { exit $LASTEXITCODE }
}

$src = Join-Path $root 'build\app\outputs\flutter-apk\app-release.apk'
if (-not (Test-Path $src)) { throw "No APK at $src - build first." }

# Date/time of the build itself, so -SkipBuild names it by when it was made.
$stamp = (Get-Item $src).LastWriteTime.ToString('yyyy-MM-dd_HH-mm')
$outDir = Join-Path $root 'build\apk'
New-Item -ItemType Directory -Force $outDir | Out-Null
$dest = Join-Path $outDir "DailyDose_$stamp.apk"
Copy-Item $src $dest -Force

Write-Host "APK: $dest"
