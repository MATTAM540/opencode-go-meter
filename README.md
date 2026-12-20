<img src="docs/icon.png" width="128" alt="OpenCode Go Meter icon">

# OpenCode Go Meter

**English** | [Türkçe](#türkçe)

OpenCode Go Meter is a small native SwiftUI menu bar app for macOS that shows your OpenCode Go usage limits at a glance: the 5-hour rolling window, the weekly limit, and the monthly limit.

> This is an unofficial project. It is not affiliated with, endorsed by, or supported by OpenCode. The OpenCode name and logo belong to their respective owners.

## English

<img src="docs/screenshots/panel-en.png" width="360" alt="OpenCode Go Meter panel in English">

*Screenshot uses sample data.*

### Features

- Menu bar icon and percentage for the selected window (default: **highest**). Choose **5-hour**, **weekly**, **monthly**, or **highest** percentage from the `…` menu.
- Popover panel with all three windows, color-coded progress bars, and reset times.
- Limit warning: when a limit is reached, the panel shows a red `LİMİT` label and the menu bar shows a warning triangle.
- Short Console budgets summary when budgets are returned by the API.
- Refresh, open OpenCode Console, use the heart button for the donation page, launch at login, pick a custom `opencode` path, and quit.
- Built-in updates with [Sparkle 2](https://sparkle-project.org): automatic update checks plus **Check for Updates…** in the `…` menu. An available update is downloaded, verified against its EdDSA signature, and installed with a **Relaunch** button.
- Interface in **English** and **Turkish**. By default the app follows your system language (Turkish for Turkish systems, English otherwise); change it from `…` > **Language** at any time.

### Requirements

- macOS 14 (Sonoma) or later
- Swift 6 toolchain (Xcode 16 or newer, or Swift 6 command line tools) to build from source. The first build resolves Sparkle 2.11.0 through Swift Package Manager and embeds `Sparkle.framework` in the app bundle.
- [OpenCode CLI](https://opencode.ai) installed and signed in to an account with an active OpenCode Go subscription (Go, Go Plus, or Go Teams)

`./scripts/build-app.sh` builds for the architecture of the current Mac. `./scripts/build-app.sh --universal` and `./scripts/build-dmg.sh` build a universal binary for Apple silicon and Intel Macs.

### How it works

The app reads usage data through your local OpenCode CLI:

```bash
opencode api get /api/experimental/usage/limits
```

- Authentication is handled entirely by the OpenCode CLI. The app does not read, store, or transmit API keys or session tokens.
- The CLI endpoint is marked **experimental** by OpenCode. If its command or response schema changes, update `Sources/OpenCodeGoMeter/UsageClient.swift`.
- The public usage endpoint `https://opencode.ai/inference/go/v1/usage` is the alternative target, but it is not a drop-in replacement: it needs its own authentication and response handling.
- App updates use Sparkle 2. Each GitHub release publishes a signed `appcast.xml` alongside the DMG; the app's feed URL is `https://github.com/MATTAM540/opencode-go-meter/releases/latest/download/appcast.xml`.

### Privacy

- No analytics, telemetry, crash reporting, or advertising SDKs.
- Usage data is read locally through your own `opencode` CLI. The app opens OpenCode Console or the donation page in your default browser only when you click the corresponding button.
- **App updates:** Sparkle contacts `github.com` to fetch the appcast from this repository's GitHub Releases and, when you install an update, downloads the DMG from the same release. Update checks do not include your usage data, workspace, or credentials. Automatic update checks are enabled; you can turn them off from Sparkle's update window.
- Preferences (selected menu bar metric, app language, and optional custom CLI path) are stored locally in `UserDefaults`.
- **Launch at login** uses macOS `SMAppService` and can be disabled from the app or from System Settings > General > Login Items.
- Diagnostic messages are written to the local macOS unified log and are not sent anywhere by the app.
- When sharing `--check` output or logs publicly, redact your workspace name and local paths.

### Install from a release

Prebuilt universal DMGs (Apple silicon and Intel) are attached to the [Releases page](../../releases/latest).

1. Download `OpenCode-Go-Meter-<version>.dmg` and `OpenCode-Go-Meter-<version>.dmg.sha256` from the latest release.
2. Optionally verify the download:

   ```bash
   shasum -a 256 -c OpenCode-Go-Meter-1.3.1.dmg.sha256
   ```

3. Open the DMG, drag **OpenCode Go Meter** to **Applications**, eject the disk image, and launch the app.

Release builds are signed with a **Developer ID Application** certificate and notarized by Apple, so they open without the unidentified-developer warning. Download builds only from this repository's Releases page.

**Updating:** versions 1.3.0 and later update themselves via `…` > **Check for Updates…** or the automatic update check. If you are on 1.2.1 or earlier, install 1.3.0 manually once; later releases can then be installed from inside the app.

### Build from source

Build and install a copy in `/Applications` for everyday use:

```bash
./scripts/build-app.sh --install
open "/Applications/OpenCode Go Meter.app"
```

Build a development copy in `build/` only:

```bash
./scripts/build-app.sh
open "build/OpenCode Go Meter.app"
```

Build a universal release DMG locally:

```bash
./scripts/build-dmg.sh
```

This produces `build/release/OpenCode-Go-Meter-<version>.dmg` and a matching `.sha256` file. The script embeds `Sparkle.framework`, verifies the app signature, mounts the DMG, checks that the app bundle and `Applications` link are present, and confirms both `arm64` and `x86_64` slices.

Notes:

- Do not run both copies at the same time; you will see two icons in the menu bar. Keep only the `/Applications` copy for everyday use.
- Local builds without `CODE_SIGN_IDENTITY` are ad-hoc signed and not notarized. Set `CODE_SIGN_IDENTITY` (and `NOTARIZE=1` with `NOTARY_KEY_PATH`, `NOTARY_KEY_ID`, and `NOTARY_ISSUER_ID`) to build a Developer ID signed and notarized DMG like the release workflow does.
- An ad-hoc signature changes with every rebuild. After rebuilding and reinstalling with `--install`, refresh the login item once with `--login-off`, then `--login-on`.
- To generate the Sparkle appcast locally after building a DMG, run `RELEASE_TAG=v<version> SPARKLE_PRIVATE_KEY_FILE=<key-file> ./scripts/make-appcast.sh`.

### Usage

- The menu bar shows the OpenCode mark and the percentage for the selected window.
- Click the item to open the panel with the 5-hour, weekly, and monthly windows, reset times, and Console budgets (if any).
- Use the `…` menu to switch the menu bar metric, change the app language, toggle **Launch at login** (Turkish: `Açılışta başlat`), choose the `opencode` executable, check for updates, view the version, or quit.
- **Check for Updates…** (Turkish: `Güncellemeleri kontrol et…`) asks Sparkle to look for a newer release. Sparkle also checks automatically after launch. When an update is available, Sparkle downloads it, verifies its EdDSA signature, and offers **Install and Relaunch**.
- The heart button in the footer opens the donation page in your default browser.
- Data refreshes every 2 minutes, when the panel is opened with data older than 30 seconds, and after wake from sleep. Each usage fetch times out after 30 seconds.

### CLI flags and verification

You can test the data path without the UI:

```bash
"/Applications/OpenCode Go Meter.app/Contents/MacOS/OpenCodeGoMeter" --check
```

Example output:

```text
version: 1.3.1 (6)
cli: /Users/you/.opencode/bin/opencode
workspace: Default
rolling: 4% limited=false
weekly: 19% limited=false
monthly: 35% limited=false
budgets: 0
menuBarMetric: maximum
```

Other flags:

| Flag | Description |
| --- | --- |
| `--check` | Prints version, resolved CLI path, workspace, current limits, budget count, and selected metric, then exits. |
| `--login-status` | Prints the launch-at-login status and exits. |
| `--login-on` | Registers the app as a login item and exits. |
| `--login-off` | Unregisters the app as a login item and exits. |

### Troubleshooting

- **`opencode` command not found:** choose the executable from `…` > **Choose opencode path…** (Turkish: `opencode yolunu seç…`). The app tries, in order: the saved custom path, `OPENCODE_BIN`, `~/.opencode/bin/opencode`, `/opt/homebrew/bin/opencode`, `/usr/local/bin/opencode`, `/usr/bin/opencode`, and finally `command -v opencode` in a `zsh` login shell.
- **OpenCode Console session not found:** run `opencode auth login` in a terminal, then refresh.
- **No OpenCode Go subscription shown:** make sure Go, Go Plus, or Go Teams is active and the CLI is signed in to the correct workspace.
- **Limit data could not be read:** the experimental endpoint may have changed or the CLI returned an unexpected response. Run `opencode api get /api/experimental/usage/limits` manually and check the output.
- **Launch at login does not work:** use the `/Applications` copy, approve the app in System Settings > General > Login Items, and refresh the registration with `--login-off` followed by `--login-on` after a rebuild.
- **Check login item status:** `"/Applications/OpenCode Go Meter.app/Contents/MacOS/OpenCodeGoMeter" --login-status`.
- **Update check fails or no updates appear:** make sure the app is in `/Applications` and the release includes `appcast.xml` and the `sparkle:version` build number in `Info.plist` increases with each release. Check your network access to `github.com`.

### Project structure

| Path | Purpose |
| --- | --- |
| `Sources/OpenCodeGoMeter/OpenCodeGoMeterApp.swift` | App entry point, menu bar label, and CLI flags |
| `Sources/OpenCodeGoMeter/MenuContent.swift` | Menu bar popover UI |
| `Sources/OpenCodeGoMeter/AppLanguage.swift` | Language resolution, preference options, and Turkish/English strings |
| `Sources/OpenCodeGoMeter/UsageClient.swift` | CLI invocation, response models, and `--check` |
| `Sources/OpenCodeGoMeter/UsageModel.swift` | Refresh loop, preferences, and launch at login |
| `Sources/OpenCodeGoMeter/UpdaterModel.swift` | Sparkle updater controller and update checks |
| `Sources/OpenCodeGoMeter/UsageFormat.swift` | Compact duration formatting |
| `Sources/OpenCodeGoMeter/MenuBarMetric.swift` | Menu bar metric selection |
| `Sources/OpenCodeGoMeter/OpenCodeMark.swift` | Template menu bar icon drawn in code |
| `Resources/Info.plist` | App bundle metadata and donation URL |
| `Resources/AppIcon.icns` | macOS app icon (all standard sizes) |
| `Resources/AppIcon-1024.png` | Master 1024px app icon |
| `Tests/OpenCodeGoMeterTests/LocalizationTests.swift` | Unit tests for localization, metrics, and duration formatting |
| `Tests/OpenCodeGoMeterTests/ScreenshotRendererTests.swift` | README screenshot generator (runs when `RENDER_SCREENSHOTS_DIR` is set) |
| `docs/screenshots/` | README screenshots rendered from the app UI with sample data |
| `scripts/build-app.sh` | Release build, Sparkle embedding, bundle assembly, signing, and optional install |
| `scripts/build-dmg.sh` | Universal DMG build, optional notarization, mount/signature verification, and SHA-256 checksum |
| `scripts/make-appcast.sh` | Sparkle EdDSA signs the DMG and writes `appcast.xml` |
| `.github/actions/import-signing` | CI keychain import and notarization credentials |
| `.github/workflows/build.yml` | CI tests and DMG build on macOS |
| `.github/workflows/release.yml` | Tag-triggered signed/notarized GitHub Release with DMG, checksum, and appcast |

### Contributing

Issues and pull requests are welcome. Keep changes focused, run `swift test` and `./scripts/build-dmg.sh` before opening a PR, and avoid including personal data (workspace names, local paths, tokens) in issues or logs. To regenerate the README screenshots, run `RENDER_SCREENSHOTS_DIR=docs/screenshots swift test --filter ScreenshotRendererTests`. Maintainers publish a release by pushing a version tag such as `v1.3.1`; the Release workflow runs the tests, builds a Developer ID signed and notarized DMG, creates the Sparkle appcast, and attaches the DMG, checksum, and appcast to the GitHub Release. Release publishing requires the repository secrets `DEVELOPER_ID_P12`, `DEVELOPER_ID_P12_PASSWORD`, `ASC_API_KEY`, `ASC_KEY_ID`, `ASC_ISSUER_ID`, and `SPARKLE_PRIVATE_KEY`.

### License

[MIT](LICENSE). This project is unofficial and is not affiliated with OpenCode.

---

## Türkçe

OpenCode Go Meter, OpenCode Go kullanım limitlerini tek bakışta gösteren küçük ve yerel bir SwiftUI macOS menü çubuğu uygulamasıdır: 5 saatlik kayan pencere, haftalık limit ve aylık limit.

> Bu resmî olmayan bir projedir. OpenCode ile bağlantılı değildir; OpenCode tarafından desteklenmez veya onaylanmaz. OpenCode adı ve logosu ilgili sahiplerine aittir.

<img src="docs/screenshots/panel-tr.png" width="360" alt="OpenCode Go Meter paneli (Türkçe)">

*Ekran görüntüsü örnek veri kullanır.*

### Özellikler

- Menü çubuğunda OpenCode simgesi ve seçilen pencerenin yüzdesi (varsayılan: **en yüksek**). `…` menüsünden **5 saatlik**, **haftalık**, **aylık** veya **en yüksek** yüzde seçilebilir.
- Açılır panelde üç pencerenin yüzdesi, renkli ilerleme çubukları ve sıfırlanma zamanları.
- Limit uyarısı: bir limit dolduğunda panelde kırmızı `LİMİT` etiketi, menü çubuğunda uyarı üçgeni görünür.
- API bütçe döndürdüğünde Console bütçeleri için kısa bir özet.
- Yenile, OpenCode Console'u aç, bağış sayfası için kalp düğmesini kullan, açılışta başlat, özel `opencode` yolu seç ve çıkış.
- [Sparkle 2](https://sparkle-project.org) ile yerleşik güncelleme: otomatik güncelleme kontrolü ve `…` menüsünde **Güncellemeleri kontrol et…**. Yeni sürüm indirilir, EdDSA imzası doğrulanır ve **Yeniden başlat** düğmesiyle kurulur.
- **Türkçe** ve **İngilizce** arayüz. Uygulama varsayılan olarak sistem dilini izler (Türkçe sistemlerde Türkçe, diğerlerinde İngilizce); dil `…` > **Dil** menüsünden her zaman değiştirilebilir.

README'nin İngilizce ve Türkçe bölümleri aynı içeriği sunar.

### Gereksinimler

- macOS 14 (Sonoma) veya üzeri
- Kaynaktan derlemek için Swift 6 araç zinciri (Xcode 16 veya üzeri ya da Swift 6 komut satırı araçları). İlk derleme Sparkle 2.11.0'ı Swift Package Manager ile indirir ve uygulama paketine `Sparkle.framework` olarak gömer.
- Kurulu ve aktif bir OpenCode Go aboneliğine (Go, Go Plus veya Go Teams) sahip hesapla oturum açmış [OpenCode CLI](https://opencode.ai)

`./scripts/build-app.sh` çalıştığı Mac'in mimarisi için derler. `./scripts/build-app.sh --universal` ve `./scripts/build-dmg.sh` Apple silicon ve Intel Mac'ler için evrensel bir ikili üretir.

### Nasıl çalışır?

Uygulama kullanım verisini yerel OpenCode CLI üzerinden okur:

```bash
opencode api get /api/experimental/usage/limits
```

- Kimlik doğrulama tamamen OpenCode CLI tarafından yönetilir. Uygulama API anahtarı veya oturum belirteci okumaz, saklamaz ve iletmez.
- CLI uç noktası OpenCode tarafından **experimental** olarak işaretlenmiştir. Komut veya yanıt şeması değişirse `Sources/OpenCodeGoMeter/UsageClient.swift` dosyasını güncelleyin.
- Herkese açık kullanım uç noktası `https://opencode.ai/inference/go/v1/usage` alternatif hedeftir; ancak doğrudan yerine geçmez: kendi kimlik doğrulamasına ve yanıt işlemesine ihtiyaç duyar.
- Uygulama güncellemeleri Sparkle 2 kullanır. Her GitHub sürümü DMG ile birlikte imzalı bir `appcast.xml` yayımlar; uygulamanın besleme adresi `https://github.com/MATTAM540/opencode-go-meter/releases/latest/download/appcast.xml` şeklindedir.

### Gizlilik

- Analitik, telemetri, çökme raporlama veya reklam SDK'sı yoktur.
- Kullanım verisi kendi `opencode` CLI'nız üzerinden yerel olarak okunur. Uygulama OpenCode Console'u veya bağış sayfasını yalnızca ilgili düğmeye tıkladığınızda varsayılan tarayıcınızda açar.
- **Uygulama güncellemeleri:** Sparkle, bu deponun GitHub Sürümlerinden appcast almak için `github.com` ile iletişim kurar; bir güncellemeyi kurduğunuzda DMG'yi aynı sürümden indirir. Güncelleme kontrolleri kullanım verinizi, çalışma alanınızı veya kimlik bilgilerinizi içermez. Otomatik güncelleme kontrolü açıktır; Sparkle'ın güncelleme penceresinden kapatabilirsiniz.
- Tercihler (seçilen menü çubuğu metriği, uygulama dili ve isteğe bağlı özel CLI yolu) `UserDefaults` içinde yerel olarak saklanır.
- **Açılışta başlat** macOS `SMAppService` kullanır; uygulamadan veya Sistem Ayarları > Genel > Giriş Öğeleri bölümünden kapatılabilir.
- Tanılama mesajları yerel macOS birleşik günlüğüne yazılır; uygulama tarafından hiçbir yere gönderilmez.
- `--check` çıktısını veya günlükleri herkese açık paylaşırken çalışma alanı adınızı ve yerel yollarınızı gizleyin.

### Sürümden kurulum

Önceden derlenmiş evrensel DMG'ler (Apple silicon ve Intel) [Sürümler sayfasında](../../releases/latest) yer alır.

1. En son sürümden `OpenCode-Go-Meter-<sürüm>.dmg` ve `OpenCode-Go-Meter-<sürüm>.dmg.sha256` dosyalarını indirin.
2. İsteğe bağlı olarak indirmeyi doğrulayın:

   ```bash
   shasum -a 256 -c OpenCode-Go-Meter-1.3.1.dmg.sha256
   ```

3. DMG'yi açın, **OpenCode Go Meter** uygulamasını **Applications** klasörüne sürükleyin, disk imajını çıkarın ve uygulamayı başlatın.

Sürüm derlemeleri **Developer ID Application** sertifikasıyla imzalanır ve Apple tarafından notarize edilir; bu yüzden "geliştirici doğrulanamadı" uyarısı çıkmadan açılır. Derlemeleri yalnızca bu deponun Sürümler sayfasından indirin.

**Güncelleme:** 1.3.0 ve sonrası sürümler `…` > **Güncellemeleri kontrol et…** veya otomatik güncelleme kontrolüyle kendini günceller. 1.2.1 veya daha eski bir sürümdeyseniz 1.3.0'ı bir kez elle kurun; sonraki sürümler uygulama içinden kurulabilir.

### Kaynaktan derleme

Günlük kullanım için `/Applications` içine bir kopya derleyip kurun:

```bash
./scripts/build-app.sh --install
open "/Applications/OpenCode Go Meter.app"
```

Yalnızca `build/` içinde geliştirme kopyası derlemek için:

```bash
./scripts/build-app.sh
open "build/OpenCode Go Meter.app"
```

Evrensel sürüm DMG'sini yerel olarak derlemek için:

```bash
./scripts/build-dmg.sh
```

Betik `build/release/OpenCode-Go-Meter-<sürüm>.dmg` ve eşleşen `.sha256` dosyasını üretir. Betik `Sparkle.framework` paketini gömer, uygulama imzasını doğrular, DMG'yi bağlar, uygulama paketinin ve `Applications` bağlantısının varlığını kontrol eder ve hem `arm64` hem `x86_64` dilimlerinin bulunduğunu doğrular.

Notlar:

- İki kopyayı aynı anda çalıştırmayın; menü çubuğunda iki simge görünür. Günlük kullanımda yalnızca `/Applications` kopyasını tutun.
- `CODE_SIGN_IDENTITY` olmadan yapılan yerel derlemeler ad-hoc imzalanır ve notarize edilmez. Sürüm workflow'undaki gibi Developer ID ile imzalı ve notarize edilmiş bir DMG için `CODE_SIGN_IDENTITY` ve `NOTARIZE=1` ile `NOTARY_KEY_PATH`, `NOTARY_KEY_ID`, `NOTARY_ISSUER_ID` değişkenlerini ayarlayın.
- Ad-hoc imza her derlemede değişir. `--install` ile yeniden derleyip kurduktan sonra giriş öğesini bir kez `--login-off`, ardından `--login-on` ile yenileyin.
- DMG'yi derledikten sonra Sparkle appcast'ini yerel olarak üretmek için `RELEASE_TAG=v<sürüm> SPARKLE_PRIVATE_KEY_FILE=<anahtar-dosyası> ./scripts/make-appcast.sh` çalıştırın.

### Kullanım

- Menü çubuğunda OpenCode simgesi ve seçilen pencerenin yüzdesi görünür.
- Öğeye tıklayınca 5 saatlik, haftalık ve aylık pencereleri, sıfırlanma zamanlarını ve varsa Console bütçelerini gösteren panel açılır.
- `…` menüsünden menü çubuğu metriği değiştirilebilir, uygulama dili seçilebilir, **Açılışta başlat** açılıp kapatılabilir, `opencode` çalıştırılabilir dosyası seçilebilir, güncellemeler kontrol edilebilir, sürüm görüntülenebilir veya uygulamadan çıkılabilir.
- **Güncellemeleri kontrol et…** Sparkle'a yeni bir sürüm olup olmadığını sorar. Sparkle açılıştan sonra otomatik olarak da kontrol eder. Yeni sürüm bulunduğunda indirir, EdDSA imzasını doğrular ve **Install and Relaunch / Kur ve Yeniden Başlat** seçeneği sunar.
- Alt satırdaki kalp düğmesi bağış sayfasını varsayılan tarayıcınızda açar.
- Veri 2 dakikada bir, panel açıldığında veri 30 saniyeden eskiyse ve uyku sonrası yenilenir. Her kullanım verisi çağrısı 30 saniye sonra zaman aşımına uğrar.

### CLI bayrakları ve doğrulama

Veri yolunu arayüz olmadan test edebilirsiniz:

```bash
"/Applications/OpenCode Go Meter.app/Contents/MacOS/OpenCodeGoMeter" --check
```

Örnek çıktı:

```text
version: 1.3.1 (6)
cli: /Users/you/.opencode/bin/opencode
workspace: Default
rolling: 4% limited=false
weekly: 19% limited=false
monthly: 35% limited=false
budgets: 0
menuBarMetric: maximum
```

Diğer bayraklar:

| Bayrak | Açıklama |
| --- | --- |
| `--check` | Sürümü, bulunan CLI yolunu, çalışma alanını, güncel limitleri, bütçe sayısını ve seçili metriği yazdırıp çıkar. |
| `--login-status` | Açılışta başlatma durumunu yazdırıp çıkar. |
| `--login-on` | Uygulamayı giriş öğesi olarak kaydedip çıkar. |
| `--login-off` | Uygulamanın giriş öğesi kaydını kaldırıp çıkar. |

### Sorun giderme

- **`opencode` komutu bulunamadı:** Çalıştırılabilir dosyayı `…` > `opencode yolunu seç…` ile seçin. Uygulama sırasıyla şunları dener: kayıtlı özel yol, `OPENCODE_BIN`, `~/.opencode/bin/opencode`, `/opt/homebrew/bin/opencode`, `/usr/local/bin/opencode`, `/usr/bin/opencode` ve son olarak `zsh` giriş kabuğunda `command -v opencode`.
- **OpenCode Console oturumu bulunamadı:** Terminalde `opencode auth login` çalıştırın, ardından yenileyin.
- **OpenCode Go aboneliği görünmüyor:** Go, Go Plus veya Go Teams aboneliğinin aktif olduğundan ve CLI'nin doğru çalışma alanına giriş yaptığından emin olun.
- **Limit verisi okunamadı:** Experimental uç nokta değişmiş veya CLI beklenmeyen bir yanıt döndürmüş olabilir. `opencode api get /api/experimental/usage/limits` komutunu elle çalıştırıp çıktıyı kontrol edin.
- **Açılışta başlat çalışmıyor:** `/Applications` kopyasını kullanın, uygulamayı Sistem Ayarları > Genel > Giriş Öğeleri bölümünden onaylayın ve yeniden derlemeden sonra kaydı `--login-off` ardından `--login-on` ile yenileyin.
- **Giriş öğesi durumunu kontrol etme:** `"/Applications/OpenCode Go Meter.app/Contents/MacOS/OpenCodeGoMeter" --login-status`.
- **Güncelleme kontrolü başarısız veya güncelleme görünmüyor:** uygulamanın `/Applications` içinde olduğundan, sürümün `appcast.xml` içerdiğinden ve `Info.plist` içindeki `sparkle:version` derleme numarasının her sürümde arttığından emin olun. `github.com` erişiminizi kontrol edin.

### Proje yapısı

| Yol | Amaç |
| --- | --- |
| `Sources/OpenCodeGoMeter/OpenCodeGoMeterApp.swift` | Uygulama girişi, menü çubuğu etiketi ve CLI bayrakları |
| `Sources/OpenCodeGoMeter/MenuContent.swift` | Menü çubuğu açılır panel arayüzü |
| `Sources/OpenCodeGoMeter/AppLanguage.swift` | Dil çözümleme, tercih seçenekleri ve Türkçe/İngilizce metinler |
| `Sources/OpenCodeGoMeter/UsageClient.swift` | CLI çağrısı, yanıt modelleri ve `--check` |
| `Sources/OpenCodeGoMeter/UsageModel.swift` | Yenileme döngüsü, tercihler ve açılışta başlatma |
| `Sources/OpenCodeGoMeter/UpdaterModel.swift` | Sparkle güncelleyici denetleyicisi ve güncelleme kontrolleri |
| `Sources/OpenCodeGoMeter/UsageFormat.swift` | Kısa süre biçimlendirme |
| `Sources/OpenCodeGoMeter/MenuBarMetric.swift` | Menü çubuğu metriği seçimi |
| `Sources/OpenCodeGoMeter/OpenCodeMark.swift` | Kodla çizilen template menü çubuğu simgesi |
| `Resources/Info.plist` | Uygulama paketi meta verileri ve bağış adresi |
| `Resources/AppIcon.icns` | macOS uygulama ikonu (tüm standart boyutlar) |
| `Resources/AppIcon-1024.png` | 1024px ana uygulama ikonu |
| `Tests/OpenCodeGoMeterTests/LocalizationTests.swift` | Yerelleştirme, metrikler ve süre biçimlendirme birim testleri |
| `Tests/OpenCodeGoMeterTests/ScreenshotRendererTests.swift` | README ekran görüntüsü üreticisi (`RENDER_SCREENSHOTS_DIR` ayarlıysa çalışır) |
| `docs/screenshots/` | Uygulama arayüzünden örnek veriyle üretilen README ekran görüntüleri |
| `scripts/build-app.sh` | Release derleme, Sparkle gömme, paket oluşturma, imzalama ve isteğe bağlı kurulum |
| `scripts/build-dmg.sh` | Evrensel DMG derleme, isteğe bağlı notarization, bağlama/imza doğrulaması ve SHA-256 sağlama toplamı |
| `scripts/make-appcast.sh` | DMG'yi Sparkle EdDSA ile imzalar ve `appcast.xml` yazar |
| `.github/actions/import-signing` | CI anahtar zinciri içe aktarma ve notarization kimlik bilgileri |
| `.github/workflows/build.yml` | macOS üzerinde CI testleri ve DMG derlemesi |
| `.github/workflows/release.yml` | Etiketle tetiklenen, imzalı/notarize DMG, sağlama toplamı ve appcast ekleyen GitHub Sürümü |

### Katkıda bulunma

Hata bildirimleri ve pull request'ler memnuniyetle karşılanır. Değişiklikleri odaklı tutun, PR açmadan önce `swift test` ve `./scripts/build-dmg.sh` çalıştırın ve hata bildirimlerinde veya günlüklerde kişisel verileri (çalışma alanı adları, yerel yollar, belirteçler) paylaşmaktan kaçının. README ekran görüntülerini yeniden üretmek için `RENDER_SCREENSHOTS_DIR=docs/screenshots swift test --filter ScreenshotRendererTests` çalıştırın. Bakımcılar `v1.3.1` gibi bir sürüm etiketi göndererek sürüm yayımlar; Release workflow testleri çalıştırır, Developer ID ile imzalı ve notarize edilmiş DMG'yi derler, Sparkle appcast'ini oluşturur ve DMG, sağlama toplamı ve appcast'i GitHub Sürümüne ekler. Sürüm yayımlamak için `DEVELOPER_ID_P12`, `DEVELOPER_ID_P12_PASSWORD`, `ASC_API_KEY`, `ASC_KEY_ID`, `ASC_ISSUER_ID` ve `SPARKLE_PRIVATE_KEY` deposu secret'ları gerekir.

### Lisans

[MIT](LICENSE). Bu proje resmî olmayan bir projedir ve OpenCode ile bağlantılı değildir.
