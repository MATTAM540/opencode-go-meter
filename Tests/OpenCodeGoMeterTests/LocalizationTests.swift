import XCTest
@testable import OpenCodeGoMeter

final class LocalizationTests: XCTestCase {
    func testLanguageResolution() {
        XCTAssertEqual(
            AppLanguage.resolve(preference: .system, preferredLanguages: ["tr-TR", "en-US"]),
            .turkish
        )
        XCTAssertEqual(
            AppLanguage.resolve(preference: .system, preferredLanguages: ["en-US", "tr-TR"]),
            .english
        )
        XCTAssertEqual(
            AppLanguage.resolve(preference: .system, preferredLanguages: ["de-DE"]),
            .english
        )
        XCTAssertEqual(
            AppLanguage.resolve(preference: .system, preferredLanguages: []),
            .english
        )
        XCTAssertEqual(
            AppLanguage.resolve(preference: .turkish, preferredLanguages: ["en-US"]),
            .turkish
        )
        XCTAssertEqual(
            AppLanguage.resolve(preference: .english, preferredLanguages: ["tr-TR"]),
            .english
        )
    }

    func testLanguagePreferenceTitles() {
        XCTAssertEqual(AppLanguagePreference.system.title(in: .turkish), "Sistem")
        XCTAssertEqual(AppLanguagePreference.system.title(in: .english), "System")
        XCTAssertEqual(AppLanguagePreference.turkish.title(in: .english), "Türkçe")
        XCTAssertEqual(AppLanguagePreference.english.title(in: .turkish), "English")
    }

    func testLocalizedStrings() {
        let tr = L10n(language: .turkish)
        let en = L10n(language: .english)

        XCTAssertEqual(tr.refresh, "Yenile")
        XCTAssertEqual(en.refresh, "Refresh")
        XCTAssertEqual(tr.donate, "Bağış yap")
        XCTAssertEqual(en.donate, "Donate")
        XCTAssertEqual(tr.limitBadge, "LİMİT")
        XCTAssertEqual(en.limitBadge, "LIMIT")
        XCTAssertEqual(tr.languageMenu, "Dil")
        XCTAssertEqual(en.languageMenu, "Language")
        XCTAssertEqual(tr.resetsIn("5dk"), "5dk sonra sıfırlanır")
        XCTAssertEqual(en.resetsIn("5m"), "Resets in 5m")
        XCTAssertEqual(tr.checkForUpdates, "Güncellemeleri kontrol et…")
        XCTAssertEqual(en.checkForUpdates, "Check for Updates…")
        XCTAssertEqual(tr.version("1.2.0 (3)"), "Sürüm 1.2.0 (3)")
        XCTAssertEqual(en.version("1.2.0 (3)"), "Version 1.2.0 (3)")
        XCTAssertEqual(
            tr.tooltip(rolling: 4, weekly: 19, monthly: 35),
            "5 saat %4 · Haftalık %19 · Aylık %35"
        )
        XCTAssertEqual(
            en.tooltip(rolling: 4, weekly: 19, monthly: 35),
            "5-hour 4% · Weekly 19% · Monthly 35%"
        )
    }

    func testUsageErrorMessages() {
        XCTAssertEqual(
            UsageError.cliNotFound.message(in: .english),
            "opencode command not found. Choose its path below."
        )
        XCTAssertEqual(
            UsageError.cliNotFound.message(in: .turkish),
            "opencode komutu bulunamadı. Aşağıdan yolunu seçebilirsin."
        )
        XCTAssertEqual(
            UsageError.commandExited(3).message(in: .english),
            "opencode exited with code 3."
        )
        XCTAssertEqual(
            UsageError.commandExited(3).message(in: .turkish),
            "opencode komutu 3 koduyla çıktı."
        )
        XCTAssertEqual(
            UsageError.commandFailed("Unauthorized: Not signed in").message(in: .turkish),
            "Unauthorized: Not signed in"
        )
        XCTAssertEqual(
            UsageError.launchFailed("boom").message(in: .english),
            "Could not run opencode: boom"
        )
        XCTAssertEqual(
            UsageError.invalidOutput("bad json").message(in: .turkish),
            "Limit verisi okunamadı: bad json"
        )
    }

    func testMenuBarMetricTitlesAndPercentages() {
        let go = GoUsage(
            rolling: UsageMeter(percent: 12, limited: false, resetsAt: nil),
            weekly: UsageMeter(percent: 64, limited: false, resetsAt: nil),
            monthly: UsageMeter(percent: 71, limited: true, resetsAt: nil)
        )

        XCTAssertEqual(MenuBarMetric.defaultMetric, .maximum)
        XCTAssertEqual(MenuBarMetric.rolling.title(in: .turkish), "5 saatlik")
        XCTAssertEqual(MenuBarMetric.rolling.title(in: .english), "5-hour")
        XCTAssertEqual(MenuBarMetric.weekly.title(in: .english), "Weekly")
        XCTAssertEqual(MenuBarMetric.monthly.title(in: .turkish), "Aylık")
        XCTAssertEqual(MenuBarMetric.maximum.title(in: .english), "Highest")

        XCTAssertEqual(MenuBarMetric.rolling.percent(from: go), 12, accuracy: 0.001)
        XCTAssertEqual(MenuBarMetric.weekly.percent(from: go), 64, accuracy: 0.001)
        XCTAssertEqual(MenuBarMetric.monthly.percent(from: go), 71, accuracy: 0.001)
        XCTAssertEqual(MenuBarMetric.maximum.percent(from: go), 71, accuracy: 0.001)
    }

    func testCompactDuration() {
        XCTAssertEqual(UsageFormat.compactDuration(90_061, language: .turkish), "1g 1sa")
        XCTAssertEqual(UsageFormat.compactDuration(90_061, language: .english), "1d 1h")
        XCTAssertEqual(UsageFormat.compactDuration(3_661, language: .turkish), "1sa 1dk")
        XCTAssertEqual(UsageFormat.compactDuration(3_661, language: .english), "1h 1m")
        XCTAssertEqual(UsageFormat.compactDuration(61, language: .turkish), "1dk")
        XCTAssertEqual(UsageFormat.compactDuration(61, language: .english), "1m")
        XCTAssertEqual(UsageFormat.compactDuration(5, language: .turkish), "5sn")
        XCTAssertEqual(UsageFormat.compactDuration(5, language: .english), "5s")
        XCTAssertEqual(UsageFormat.compactDuration(-3, language: .english), "0s")
    }
}
