# OpenCode Go Meter

**English** | [Türkçe](#türkçe)

OpenCode Go Meter is a small native SwiftUI menu bar app for macOS that shows your OpenCode Go usage limits at a glance: the 5-hour rolling window, the weekly limit, and the monthly limit.

> This is an unofficial project. It is not affiliated with, endorsed by, or supported by OpenCode. The OpenCode name and logo belong to their respective owners.

## English

### Features

- Menu bar icon and percentage for the selected window (default: **5-hour**). Choose **5-hour**, **weekly**, **monthly**, or **highest** percentage from the `…` menu.
- Popover panel with all three windows, color-coded progress bars, and reset times.
- Limit warning: when a limit is reached, the panel shows a red `LİMİT` label and the menu bar shows a warning triangle.
- Short Console budgets summary when budgets are returned by the API.
- Refresh, open OpenCode Console, launch at login, pick a custom `opencode` path, and quit.

The app interface is currently in Turkish. This README documents every control in English.

### Requirements

- macOS 14 (Sonoma) or later
- Swift 6 toolchain (Xcode 16 or newer, or Swift 6 command line tools) to build from source
- [OpenCode CLI](https://opencode.ai) installed and signed in to an account with an active OpenCode Go subscription (Go, Go Plus, or Go Teams)

The build script produces a binary for the architecture of the Mac it runs on (Apple silicon or Intel).

### How it works

The app reads usage data through your local OpenCode CLI:

```bash
opencode api get /api/experimental/usage/limits
```

- Authentication is handled entirely by the OpenCode CLI. The app does not read, store, or transmit API keys or session tokens.
- The CLI endpoint is marked **experimental** by OpenCode. If its command or response schema changes, update `Sources/OpenCodeGoMeter/UsageClient.swift`.
- The public usage endpoint `https://opencode.ai/inference/go/v1/usage` is the alternative target, but it is not a drop-in replacement: it needs its own authentication and response handling.

### Privacy

- No analytics, telemetry, crash reporting, or advertising SDKs.
- The app does not make network requests itself. It runs your local `opencode` CLI, which communicates with OpenCode on your behalf, and opens OpenCode Console in your default browser only when you click **Console**.
- Preferences (selected menu bar metric and optional custom CLI path) are stored locally in `UserDefaults`.
- **Launch at login** uses macOS `SMAppService` and can be disabled from the app or from System Settings > General > Login Items.
- Diagnostic messages are written to the local macOS unified log and are not sent anywhere by the app.
- When sharing `--check` output or logs publicly, redact your workspace name and local paths.

### Installation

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

Notes:

- Do not run both copies at the same time; you will see two icons in the menu bar. Keep only the `/Applications` copy for everyday use.
- The app is ad-hoc signed and not notarized. Building from source is the supported way to run it. If you publish prebuilt binaries, sign them with a Developer ID certificate and notarize them.
- An ad-hoc signature changes with every rebuild. After rebuilding and reinstalling with `--install`, refresh the login item once with `--login-off`, then `--login-on`.

### Usage

- The menu bar shows the OpenCode mark and the percentage for the selected window.
- Click the item to open the panel with the 5-hour, weekly, and monthly windows, reset times, and Console budgets (if any).
- Use the `…` menu to switch the menu bar metric, toggle **Açılışta başlat** (Launch at Login), choose the `opencode` executable, view the version, or quit.
- Data refreshes every 2 minutes, when the panel is opened with data older than 30 seconds, and after wake from sleep. Each usage fetch times out after 30 seconds.

### CLI flags and verification

You can test the data path without the UI:

```bash
"/Applications/OpenCode Go Meter.app/Contents/MacOS/OpenCodeGoMeter" --check
```

Example output:

```text
version: 1.1.0 (2)
cli: /Users/you/.opencode/bin/opencode
workspace: Default
rolling: 4% limited=false
weekly: 19% limited=false
monthly: 35% limited=false
budgets: 0
menuBarMetric: rolling
```

Other flags:

| Flag | Description |
| --- | --- |
| `--check` | Prints version, resolved CLI path, workspace, current limits, budget count, and selected metric, then exits. |
| `--login-status` | Prints the launch-at-login status and exits. |
| `--login-on` | Registers the app as a login item and exits. |
| `--login-off` | Unregisters the app as a login item and exits. |

### Troubleshooting

- **`opencode` command not found:** choose the executable from `…` > `opencode yolunu seç…` (**Select opencode path…**). The app tries, in order: the saved custom path, `OPENCODE_BIN`, `~/.opencode/bin/opencode`, `/opt/homebrew/bin/opencode`, `/usr/local/bin/opencode`, `/usr/bin/opencode`, and finally `command -v opencode` in a `zsh` login shell.
- **OpenCode Console session not found:** run `opencode auth login` in a terminal, then refresh.
- **No OpenCode Go subscription shown:** make sure Go, Go Plus, or Go Teams is active and the CLI is signed in to the correct workspace.
- **Limit data could not be read:** the experimental endpoint may have changed or the CLI returned an unexpected response. Run `opencode api get /api/experimental/usage/limits` manually and check the output.
- **Launch at login does not work:** use the `/Applications` copy, approve the app in System Settings > General > Login Items, and refresh the registration with `--login-off` followed by `--login-on` after a rebuild.
- **Check login item status:** `"/Applications/OpenCode Go Meter.app/Contents/MacOS/OpenCodeGoMeter" --login-status`.

### Project structure

| Path | Purpose |
| --- | --- |
| `Sources/OpenCodeGoMeter/OpenCodeGoMeterApp.swift` | App entry point, menu bar label, and CLI flags |
| `Sources/OpenCodeGoMeter/MenuContent.swift` | Menu bar popover UI |
| `Sources/OpenCodeGoMeter/UsageClient.swift` | CLI invocation, response models, and `--check` |
| `Sources/OpenCodeGoMeter/UsageModel.swift` | Refresh loop, preferences, and launch at login |
| `Sources/OpenCodeGoMeter/UsageFormat.swift` | Compact duration formatting |
| `Sources/OpenCodeGoMeter/MenuBarMetric.swift` | Menu bar metric selection |
| `Sources/OpenCodeGoMeter/OpenCodeMark.swift` | Template menu bar icon drawn in code |
| `Resources/Info.plist` | App bundle metadata |
| `scripts/build-app.sh` | Release build, app bundle assembly, and ad-hoc signing |
| `.github/workflows/build.yml` | CI build on macOS |

### Contributing

Issues and pull requests are welcome. Keep changes focused, run `./scripts/build-app.sh` before opening a PR, and avoid including personal data (workspace names, local paths, tokens) in issues or logs.

### License

[MIT](LICENSE). This project is unofficial and is not affiliated with OpenCode.

---

## Türkçe

OpenCode Go Meter, OpenCode Go kullanım limitlerini tek bakışta gösteren küçük ve yerel bir SwiftUI macOS menü çubuğu uygulamasıdır: 5 saatlik kayan pencere, haftalık limit ve aylık limit.

> Bu resmî olmayan bir projedir. OpenCode ile bağlantılı değildir; OpenCode tarafından desteklenmez veya onaylanmaz. OpenCode adı ve logosu ilgili sahiplerine aittir.

### Özellikler

- Menü çubuğunda OpenCode simgesi ve seçilen pencerenin yüzdesi (varsayılan: **5 saatlik**). `…` menüsünden **5 saatlik**, **haftalık**, **aylık** veya **en yüksek** yüzde seçilebilir.
- Açılır panelde üç pencerenin yüzdesi, renkli ilerleme çubukları ve sıfırlanma zamanları.
- Limit uyarısı: bir limit dolduğunda panelde kırmızı `LİMİT` etiketi, menü çubuğunda uyarı üçgeni görünür.
- API bütçe döndürdüğünde Console bütçeleri için kısa bir özet.
- Yenile, OpenCode Console'u aç, açılışta başlat, özel `opencode` yolu seç ve çıkış.

Uygulama arayüzü şu anda Türkçedir. Bu README'deki İngilizce bölüm tüm kontrolleri açıklar.

### Gereksinimler

- macOS 14 (Sonoma) veya üzeri
- Kaynaktan derlemek için Swift 6 araç zinciri (Xcode 16 veya üzeri ya da Swift 6 komut satırı araçları)
- Kurulu ve aktif bir OpenCode Go aboneliğine (Go, Go Plus veya Go Teams) sahip hesapla oturum açmış [OpenCode CLI](https://opencode.ai)

Derleme betiği, çalıştığı Mac'in mimarisine (Apple silicon veya Intel) uygun bir ikili üretir.

### Nasıl çalışır?

Uygulama kullanım verisini yerel OpenCode CLI üzerinden okur:

```bash
opencode api get /api/experimental/usage/limits
```

- Kimlik doğrulama tamamen OpenCode CLI tarafından yönetilir. Uygulama API anahtarı veya oturum belirteci okumaz, saklamaz ve iletmez.
- CLI uç noktası OpenCode tarafından **experimental** olarak işaretlenmiştir. Komut veya yanıt şeması değişirse `Sources/OpenCodeGoMeter/UsageClient.swift` dosyasını güncelleyin.
- Herkese açık kullanım uç noktası `https://opencode.ai/inference/go/v1/usage` alternatif hedeftir; ancak doğrudan yerine geçmez: kendi kimlik doğrulamasına ve yanıt işlemesine ihtiyaç duyar.

### Gizlilik

- Analitik, telemetri, çökme raporlama veya reklam SDK'sı yoktur.
- Uygulama kendisi ağ isteği yapmaz. Sizin adınıza OpenCode ile iletişim kuran yerel `opencode` CLI'sını çalıştırır ve yalnızca **Console** düğmesine tıkladığınızda OpenCode Console'u varsayılan tarayıcınızda açar.
- Tercihler (seçilen menü çubuğu metriği ve isteğe bağlı özel CLI yolu) `UserDefaults` içinde yerel olarak saklanır.
- **Açılışta başlat** macOS `SMAppService` kullanır; uygulamadan veya Sistem Ayarları > Genel > Giriş Öğeleri bölümünden kapatılabilir.
- Tanılama mesajları yerel macOS birleşik günlüğüne yazılır; uygulama tarafından hiçbir yere gönderilmez.
- `--check` çıktısını veya günlükleri herkese açık paylaşırken çalışma alanı adınızı ve yerel yollarınızı gizleyin.

### Kurulum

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

Notlar:

- İki kopyayı aynı anda çalıştırmayın; menü çubuğunda iki simge görünür. Günlük kullanımda yalnızca `/Applications` kopyasını tutun.
- Uygulama ad-hoc imzalanır ve notarization yapılmaz. Desteklenen kullanım kaynaktan derlemektir. Önceden derlenmiş ikili dosyalar yayımlarsanız Developer ID sertifikasıyla imzalayıp notarize edin.
- Ad-hoc imza her derlemede değişir. `--install` ile yeniden derleyip kurduktan sonra giriş öğesini bir kez `--login-off`, ardından `--login-on` ile yenileyin.

### Kullanım

- Menü çubuğunda OpenCode simgesi ve seçilen pencerenin yüzdesi görünür.
- Öğeye tıklayınca 5 saatlik, haftalık ve aylık pencereleri, sıfırlanma zamanlarını ve varsa Console bütçelerini gösteren panel açılır.
- `…` menüsünden menü çubuğu metriği değiştirilebilir, **Açılışta başlat** açılıp kapatılabilir, `opencode` çalıştırılabilir dosyası seçilebilir, sürüm görüntülenebilir veya uygulamadan çıkılabilir.
- Veri 2 dakikada bir, panel açıldığında veri 30 saniyeden eskiyse ve uyku sonrası yenilenir. Her kullanım verisi çağrısı 30 saniye sonra zaman aşımına uğrar.

### CLI bayrakları ve doğrulama

Veri yolunu arayüz olmadan test edebilirsiniz:

```bash
"/Applications/OpenCode Go Meter.app/Contents/MacOS/OpenCodeGoMeter" --check
```

Örnek çıktı:

```text
version: 1.1.0 (2)
cli: /Users/you/.opencode/bin/opencode
workspace: Default
rolling: 4% limited=false
weekly: 19% limited=false
monthly: 35% limited=false
budgets: 0
menuBarMetric: rolling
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

### Proje yapısı

| Yol | Amaç |
| --- | --- |
| `Sources/OpenCodeGoMeter/OpenCodeGoMeterApp.swift` | Uygulama girişi, menü çubuğu etiketi ve CLI bayrakları |
| `Sources/OpenCodeGoMeter/MenuContent.swift` | Menü çubuğu açılır panel arayüzü |
| `Sources/OpenCodeGoMeter/UsageClient.swift` | CLI çağrısı, yanıt modelleri ve `--check` |
| `Sources/OpenCodeGoMeter/UsageModel.swift` | Yenileme döngüsü, tercihler ve açılışta başlatma |
| `Sources/OpenCodeGoMeter/UsageFormat.swift` | Kısa süre biçimlendirme |
| `Sources/OpenCodeGoMeter/MenuBarMetric.swift` | Menü çubuğu metriği seçimi |
| `Sources/OpenCodeGoMeter/OpenCodeMark.swift` | Kodla çizilen template menü çubuğu simgesi |
| `Resources/Info.plist` | Uygulama paketi meta verileri |
| `scripts/build-app.sh` | Release derleme, uygulama paketi oluşturma ve ad-hoc imzalama |
| `.github/workflows/build.yml` | macOS üzerinde CI derlemesi |

### Katkıda bulunma

Hata bildirimleri ve pull request'ler memnuniyetle karşılanır. Değişiklikleri odaklı tutun, PR açmadan önce `./scripts/build-app.sh` çalıştırın ve hata bildirimlerinde veya günlüklerde kişisel verileri (çalışma alanı adları, yerel yollar, belirteçler) paylaşmaktan kaçının.

### Lisans

[MIT](LICENSE). Bu proje resmî olmayan bir projedir ve OpenCode ile bağlantılı değildir.
