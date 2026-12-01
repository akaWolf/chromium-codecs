# Упаковка: из out\Default\chrome.7z (набор файлов официального установщика,
# chrome/installer/mini_installer/chrome.release) делает chromium-<версия>-win-arm64.zip
# с папкой chrome-win внутри — та же раскладка, что у снапшотов.
$ErrorActionPreference = 'Stop'
$ver = (Get-Content 'C:\b\VERSION' -Raw).Trim()
$dist = Join-Path $env:RUNNER_TEMP 'dist'
$work = Join-Path $env:RUNNER_TEMP 'pkg'
New-Item -ItemType Directory -Force $dist, $work | Out-Null
& 7z x 'C:\b\src\out\Default\chrome.7z' "-o$work" -y | Out-Null
if ($LASTEXITCODE -ne 0) { throw "7z x: $LASTEXITCODE" }
if (-not (Test-Path "$work\Chrome-bin\chrome.exe")) { throw 'В chrome.7z нет Chrome-bin\chrome.exe' }
Rename-Item "$work\Chrome-bin" 'chrome-win'
$name = "chromium-$ver-win-arm64.zip"
Push-Location $work
& 7z a -tzip (Join-Path $dist $name) 'chrome-win' -mx=7 | Out-Null
if ($LASTEXITCODE -ne 0) { throw "7z a: $LASTEXITCODE" }
Pop-Location
$h = (Get-FileHash (Join-Path $dist $name) -Algorithm SHA256).Hash.ToLower()
"$h  $name" | Set-Content (Join-Path $dist 'SHA256SUMS') -Encoding ascii
Write-Host "$name  $h"
"zip=$(Join-Path $dist $name)" | Out-File $env:GITHUB_OUTPUT -Append -Encoding utf8
"name=chromium-$ver-win-arm64" | Out-File $env:GITHUB_OUTPUT -Append -Encoding utf8
