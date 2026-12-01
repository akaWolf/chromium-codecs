# Этап 1: depot_tools, исходники Chromium по тегу, Windows SDK, gn gen.
# Всё дерево сборки живёт в C:\b (depot_tools, src) и передаётся между этапами архивом.
param([Parameter(Mandatory)][string]$Version)
$ErrorActionPreference = 'Stop'
$root = 'C:\b'
New-Item -ItemType Directory -Force $root | Out-Null

function Invoke-Native([string]$Exe, [string[]]$Arguments) {
    Write-Host ">> $Exe $($Arguments -join ' ')"
    & $Exe @Arguments
    if ($LASTEXITCODE -ne 0) { throw "$Exe завершился с кодом $LASTEXITCODE" }
}

Write-Host "Свободно на дисках:"; Get-PSDrive -PSProvider FileSystem | ForEach-Object { "  $($_.Name): $([math]::Round($_.Free/1GB,1)) ГБ" }

# --- depot_tools (официальный архив chrome-infra) ---
$dt = Join-Path $root 'depot_tools'
Invoke-WebRequest 'https://storage.googleapis.com/chrome-infra/depot_tools.zip' -OutFile "$env:RUNNER_TEMP\depot_tools.zip"
Expand-Archive "$env:RUNNER_TEMP\depot_tools.zip" -DestinationPath $dt -Force
$env:PATH = "$dt;$env:PATH"
$env:DEPOT_TOOLS_WIN_TOOLCHAIN = '0'   # компилятор MSVC/SDK с раннера, а не закрытый пакет Google
Invoke-Native 'cmd.exe' @('/c', 'gclient')   # первичная настройка depot_tools

# --- исходники: тег стабильной версии, без истории ---
@"
solutions = [{
  "name": "src",
  "url": "https://chromium.googlesource.com/chromium/src.git@refs/tags/$Version",
  "managed": False,
  "custom_deps": {},
  "custom_vars": {"checkout_pgo_profiles": False},
}]
target_os = ["win"]
target_cpu = ["arm64"]
"@ | Set-Content (Join-Path $root '.gclient') -Encoding ascii
Push-Location $root
Invoke-Native 'cmd.exe' @('/c', 'gclient', 'sync', '--no-history', '--shallow', '-D', '--nohooks', '-j', '8')
Invoke-Native 'cmd.exe' @('/c', 'gclient', 'runhooks')
Pop-Location

# --- Windows SDK (нужен на каждом этапе, поэтому отдельный скрипт) ---
& "$PSScriptRoot\sdk.ps1"

# --- gn gen ---
New-Item -ItemType Directory -Force "$root\src\out\Default" | Out-Null
Copy-Item "$env:GITHUB_WORKSPACE\args.gn" "$root\src\out\Default\args.gn"
Push-Location "$root\src"
Invoke-Native 'cmd.exe' @('/c', 'gn', 'gen', 'out\Default', '--fail-on-unused-args')
Pop-Location
Set-Content "$root\VERSION" $Version
Write-Host "Свободно после подготовки:"; Get-PSDrive -PSProvider FileSystem | ForEach-Object { "  $($_.Name): $([math]::Round($_.Free/1GB,1)) ГБ" }
