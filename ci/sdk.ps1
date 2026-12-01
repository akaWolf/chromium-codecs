# Ставит Windows SDK той версии, которую требует build/vs_toolchain.py.
# Вызывается на каждом этапе: каждый этап — новый чистый раннер.
$ErrorActionPreference = 'Stop'
$sdk = ([regex]::Match((Get-Content 'C:\b\src\build\vs_toolchain.py' -Raw), "SDK_VERSION = '([\d.]+)'")).Groups[1].Value
if (-not $sdk) { throw 'Не нашёл SDK_VERSION в build/vs_toolchain.py' }
Write-Host "Нужен Windows SDK $sdk"
if (Test-Path "C:\Program Files (x86)\Windows Kits\10\Include\$sdk") { Write-Host 'Уже установлен'; return }
# Официальные установщики Microsoft. Новая версия SDK — добавить её ссылку сюда.
$urls = @{
    '10.0.28000.0' = 'https://download.microsoft.com/download/38ab8f6d-3676-4860-ae84-3361308b9d7f/KIT_BUNDLE_WINDOWSSDK_MEDIACREATION/winsdksetup.exe'
}
if (-not $urls.ContainsKey($sdk)) { throw "Нет ссылки на установщик SDK $sdk — добавьте её в ci/sdk.ps1" }
$exe = Join-Path $env:RUNNER_TEMP 'winsdksetup.exe'
Invoke-WebRequest $urls[$sdk] -OutFile $exe
$sig = Get-AuthenticodeSignature $exe
if ($sig.Status -ne 'Valid' -or $sig.SignerCertificate.Subject -notmatch 'O=Microsoft Corporation') { throw "Подпись winsdksetup.exe: $($sig.Status) $($sig.SignerCertificate.Subject)" }
$p = Start-Process $exe -ArgumentList '/features OptionId.DesktopCPPx64 OptionId.DesktopCPPx86 OptionId.DesktopCPPArm64 OptionId.WindowsDesktopDebuggers OptionId.SigningTools /q /norestart /ceip off' -PassThru -Wait
if ($p.ExitCode -ne 0) { throw "winsdksetup: код $($p.ExitCode)" }
if (-not (Test-Path "C:\Program Files (x86)\Windows Kits\10\Include\$sdk")) { throw "SDK $sdk не установился" }
