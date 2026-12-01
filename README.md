# chromium-codecs

Оригинальный Chromium для Windows ARM64, собранный на раннерах GitHub Actions.
Единственное отличие от снапшотов `chromium-browser-snapshots` — включённые кодеки
(`proprietary_codecs=true`, `ffmpeg_branding="Chrome"`): H.264, AAC, MP4.

- Исходники: `chromium/src` по тегу стабильной версии, через `depot_tools`. Патчей нет.
- Аргументы сборки: [`args.gn`](args.gn).
- Брендинга Google нет: ключи OAuth/API задаются переменными `GOOGLE_*` (см. лаунчер).
- Каждый готовый zip подписан attestation (`actions/attest-build-provenance`).

## Запуск
Actions → **build** → Run workflow. Поле версии пустое — берётся текущий Stable для Windows.
Сборка идёт цепочкой этапов (до 12 × ≤ 6 ч). Готовый zip — артефакт `chromium-<версия>-win-arm64`
в запуске; релизы не публикуются.

## Проверка происхождения
```
gh attestation verify chromium-<версия>-win-arm64.zip --repo akaWolf/chromium-codecs
```

## Устройство
- `.github/workflows/build.yml` — определение версии и цепочка этапов.
- `.github/actions/stage` — один этап: подготовка или продолжение, ninja с таймаутом, передача дерева.
- `ci/setup.ps1` — depot_tools, `gclient sync`, `gn gen` (первый этап).
- `ci/sdk.ps1` — Windows SDK нужной версии (на каждом этапе).
- `ci/ninja_timeout.py` — ninja с остановкой по Ctrl+Break (приём из ungoogled-chromium-windows).
- `ci/package.ps1` — `chrome.7z` → `chrome-win` → zip.

Все сторонние actions закреплены по хэшу коммита.
