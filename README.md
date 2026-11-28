# 2:40 FM — каркас iOS-плеера

Параметры: deployment target **iOS 16.0**, Xcode **26.6** (iOS 26.5 SDK), Swift language mode **5**, version **38.1**, build **1**.

## Как собрать

1. В Xcode 26.6 создай новый **iOS App** (SwiftUI, interface SwiftUI, lifecycle SwiftUI App).
   - Bundle Identifier: свой, например `com.example.twofortyfm`.
   - Deployment Target: `16.0`.
   - Version `38.1`, Build `1`.
   - Build Settings → Swift Language Version: **Swift 5**.
2. Скопируй содержимое `Sources/` в проект (галочка «Copy items if needed»).
3. В `Signing & Capabilities` выбери свой Team и provisioning profile, соответствующий bundle ID и типу сертификата.
4. В `Info.plist` добавь ключи:

```xml
<key>UIFileSharingEnabled</key>
<true/>
<key>LSSupportsOpeningDocumentsInPlace</key>
<true/>
<key>UIBackgroundModes</key>
<array>
    <string>audio</string>
</array>
```

`UIFileSharingEnabled` + `LSSupportsOpeningDocumentsInPlace` делают Documents приложения видимой в «Файлы» → «Местоположения» → «2:40 FM».

## Как добавлять треки

Открой «Файлы» → «Мои файлы» → «Местоположения» → **2:40 FM** и скопируй туда `.mp3`. Перезапуск не нужен: список обновляется при `.task` и при возврате приложения в активное состояние (`scenePhase == .active`).

Альтернатива: подключить iPhone к Mac и в Finder → «Файлы» приложения 2:40 FM перетащить mp3 прямо в Documents.

## Что внутри

- `Library.swift` — рекурсивное сканирование Documents на `.mp3`, чтение названия/исполнителя/длительности через `AVAsset`.
- `PlayerEngine.swift` — `AVAudioPlayer` с `enableRate = true`; скорость 0.5–2× меняет тон вместе со скоростью; фоновое воспроизведение, Lock Screen (`MPNowPlayingInfoCenter`) и play/pause (`MPRemoteCommandCenter`).
- `ContentView.swift` — список треков, мини-плеер, слайдер скорости и перемотки.

## Ограничения

- Приложение видит только свою папку Documents. Автоматически сканировать произвольные папки в «Файлах» iOS не разрешает — для этого потребовался бы `.fileImporter` + security-scoped bookmark.
- Формат только `.mp3` (фильтр по расширению).
- Если метаданные в файле отсутствуют, в списке показывается имя файла.

## Проверка на iOS 27

Xcode 26.6 может не содержать DeviceSupport для iOS 27 — если дебаг на устройстве не запустится, скопируй соответствующую папку из Xcode 27 в `.../Xcode.app/Contents/Developer/Platforms/iPhoneOS.platform/DeviceSupport/`. Само приложение при этом бинарно совместимо и работает на iOS 27.

## Сборка с Windows (без своего Mac)

`project.yml` описывает Xcode-проект для XcodeGen, а `.github/workflows/build-ios.yml` собирает его на macOS-раннере GitHub Actions:

1. Залей папку в публичный GitHub-репозиторий (публичный — раннеры бесплатные).
2. Нажми **Actions → Build 2:40 FM IPA → Run workflow** (или запушь тег `v*`).
3. Скачай артефакт `TwoFortyFM-unsigned-ipa`.

Xcode для Windows не существует; Visual Studio 2026 умеет собирать iOS فقط через **Pair to Mac** и только проекты .NET MAUI/C#, так что наш SwiftUI-проект он не соберёт. GitHub Actions подходит: macOS-раннер делает компиляцию, а Windows только хранит код.

### Установка IPA на iPhone с Windows

iOS не принимает неподписанный код и не «переподписывает при установке» — подпись накладывается **на ПК до установки**. Для этого подходит Sideloadly (Windows):

- поставить веб-версии iTunes и iCloud с сайта Apple (не из Microsoft Store);
- подключить iPhone, доверить компьютер;
- перетащить IPA в Sideloadly, ввести Apple ID, нажать Start;
- на iPhone: «Настройки → Основные → VPN и управление устройствами» → доверить профиль, и включить «Режим разработчика» (iOS 16+).

С бесплатным Apple ID подпись живёт 7 дней и лимит 3 приложения; с платным аккаунтом — до года. Если хочешь подписать именно своим сертификатом с 237 днями, лучше подписывать прямо при сборке на Mac/CI (нужны сам сертификат с приватным ключом `.p12` и matching provisioning profile) — так надёжнее, чем переподписывать готовый IPA.

