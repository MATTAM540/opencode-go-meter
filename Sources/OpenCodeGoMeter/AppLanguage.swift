import Foundation

enum AppLanguage: String, CaseIterable, Identifiable, Sendable {
    case turkish = "tr"
    case english = "en"

    var id: String { rawValue }

    var locale: Locale {
        Locale(identifier: rawValue)
    }

    static func resolve(
        preference: AppLanguagePreference,
        preferredLanguages: [String] = Locale.preferredLanguages
    ) -> AppLanguage {
        switch preference {
        case .turkish:
            return .turkish
        case .english:
            return .english
        case .system:
            let first = preferredLanguages.first?.lowercased() ?? "en"
            return first.hasPrefix("tr") ? .turkish : .english
        }
    }
}

enum AppLanguagePreference: String, CaseIterable, Identifiable, Sendable {
    case system
    case turkish
    case english

    var id: String { rawValue }

    func title(in language: AppLanguage) -> String {
        switch self {
        case .system:
            return language == .turkish ? "Sistem" : "System"
        case .turkish:
            return "Türkçe"
        case .english:
            return "English"
        }
    }
}

struct L10n: Sendable {
    let language: AppLanguage

    private var tr: Bool { language == .turkish }

    // MARK: Panel

    var limits: String { tr ? "Limitler" : "Limits" }
    var rollingWindow: String { tr ? "5 saat" : "5 hours" }
    var weeklyWindow: String { tr ? "Haftalık" : "Weekly" }
    var monthlyWindow: String { tr ? "Aylık" : "Monthly" }
    var loadingLimits: String { tr ? "Limitler yükleniyor…" : "Loading limits…" }
    var noData: String { tr ? "Henüz veri yok." : "No data yet." }
    var refresh: String { tr ? "Yenile" : "Refresh" }
    var console: String { "Console" }
    var donate: String { tr ? "Bağış yap" : "Donate" }
    var showInMenuBar: String { tr ? "Menü çubuğunda göster" : "Show in menu bar" }
    var languageMenu: String { tr ? "Dil" : "Language" }
    var launchAtLogin: String { tr ? "Açılışta başlat" : "Launch at login" }
    var chooseOpenCodePath: String { tr ? "opencode yolunu seç…" : "Choose opencode path…" }
    var choosePath: String { tr ? "Yol seç" : "Choose path" }
    var checkForUpdates: String { tr ? "Güncellemeleri kontrol et…" : "Check for Updates…" }
    var quit: String { tr ? "Çıkış" : "Quit" }
    var limitBadge: String { tr ? "LİMİT" : "LIMIT" }
    var consoleBudgets: String { tr ? "Console bütçeleri" : "Console budgets" }
    var modelBudget: String { tr ? "Model bütçesi" : "Model budget" }
    var budget: String { tr ? "Bütçe" : "Budget" }

    // MARK: Status and tooltip

    var notUpdatedYet: String { tr ? "Henüz güncellenmedi" : "Not updated yet" }
    var resetInfoUnavailable: String { tr ? "Sıfırlanma bilgisi yok" : "Reset time unavailable" }
    var resetsSoon: String { tr ? "Birazdan sıfırlanır" : "Resets soon" }
    var defaultTooltip: String { tr ? "OpenCode Go limitleri" : "OpenCode Go limits" }

    func version(_ value: String) -> String {
        tr ? "Sürüm \(value)" : "Version \(value)"
    }

    func updated(at time: String) -> String {
        tr ? "Güncellendi \(time)" : "Updated \(time)"
    }

    func resetsIn(_ duration: String) -> String {
        tr ? "\(duration) sonra sıfırlanır" : "Resets in \(duration)"
    }

    func resetAt(_ date: String) -> String {
        tr ? "Sıfırlanma: \(date)" : "Resets: \(date)"
    }

    func tooltip(rolling: Int, weekly: Int, monthly: Int) -> String {
        if tr {
            return "5 saat %\(rolling) · Haftalık %\(weekly) · Aylık %\(monthly)"
        }
        return "5-hour \(rolling)% · Weekly \(weekly)% · Monthly \(monthly)%"
    }

    // MARK: Menu bar metric

    var metricRolling: String { tr ? "5 saatlik" : "5-hour" }
    var metricWeekly: String { tr ? "Haftalık" : "Weekly" }
    var metricMonthly: String { tr ? "Aylık" : "Monthly" }
    var metricMaximum: String { tr ? "En yüksek" : "Highest" }

    // MARK: File picker

    var chooseCLIPanelTitle: String { tr ? "opencode komutunu seç" : "Select opencode command" }
    var chooseCLIPanelMessage: String { tr ? "OpenCode CLI çalıştırılabilir dosyasını seç." : "Select the OpenCode CLI executable." }
    var chooseCLIPanelPrompt: String { tr ? "Seç" : "Select" }

    // MARK: Errors

    var cliNotFound: String {
        tr ? "opencode komutu bulunamadı. Aşağıdan yolunu seçebilirsin."
            : "opencode command not found. Choose its path below."
    }

    func launchFailed(_ message: String) -> String {
        tr ? "opencode çalıştırılamadı: \(message)" : "Could not run opencode: \(message)"
    }

    var timedOut: String {
        tr ? "opencode 30 saniye içinde yanıt vermedi."
            : "opencode did not respond within 30 seconds."
    }

    func commandExited(_ code: Int32) -> String {
        tr ? "opencode komutu \(code) koduyla çıktı." : "opencode exited with code \(code)."
    }

    func invalidOutput(_ message: String) -> String {
        tr ? "Limit verisi okunamadı: \(message)" : "Could not read limit data: \(message)"
    }

    var notSignedIn: String {
        tr ? "OpenCode Console oturumu bulunamadı. Terminalde `opencode auth login` ile giriş yap."
            : "OpenCode Console session not found. Run `opencode auth login` in a terminal to sign in."
    }

    var noGoPlan: String {
        tr ? "Bu hesapta OpenCode Go aboneliği görünmüyor."
            : "No OpenCode Go subscription was found for this account."
    }

    var selectedFileNotExecutable: String {
        tr ? "Seçilen dosya çalıştırılabilir değil." : "The selected file is not executable."
    }

    var launchAtLoginRequiresApproval: String {
        tr ? "Açılışta başlatmak için Sistem Ayarları > Genel > Giriş Öğeleri bölümünden onay ver."
            : "To launch at login, approve the app in System Settings > General > Login Items."
    }

    func launchAtLoginFailed(_ message: String) -> String {
        tr ? "Açılışta başlatma ayarlanamadı: \(message)" : "Could not update launch at login: \(message)"
    }
}
