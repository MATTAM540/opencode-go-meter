import AppKit
import Combine
import ServiceManagement
import os

private let logger = Logger(subsystem: Bundle.main.bundleIdentifier ?? "com.opencodegometer.app", category: "usage")

private enum RefreshOutcome: Sendable {
    case success(UsageData, String)
    case failure(UsageError, String?)
}

private enum ErrorState: Sendable {
    case usage(UsageError)
    case selectedFileNotExecutable
    case launchAtLoginRequiresApproval
    case launchAtLoginFailed(String)

    func message(in language: AppLanguage) -> String {
        let l10n = L10n(language: language)
        switch self {
        case .usage(let error):
            return error.message(in: language)
        case .selectedFileNotExecutable:
            return l10n.selectedFileNotExecutable
        case .launchAtLoginRequiresApproval:
            return l10n.launchAtLoginRequiresApproval
        case .launchAtLoginFailed(let message):
            return l10n.launchAtLoginFailed(message)
        }
    }
}

@MainActor
final class UsageModel: ObservableObject {
    @Published private(set) var data: UsageData?
    @Published private(set) var lastUpdated: Date?
    @Published private(set) var isLoading = false
    @Published private(set) var resolvedCLIPath: String?
    @Published private(set) var language: AppLanguage = .english
    let shortVersion: String
    let versionText: String
    @Published private var errorState: ErrorState?

    @Published var languagePreference: AppLanguagePreference = .system {
        didSet {
            guard languagePreference != oldValue else { return }
            UserDefaults.standard.set(languagePreference.rawValue, forKey: SettingsKeys.language)
            language = AppLanguage.resolve(preference: languagePreference)
        }
    }

    @Published var menuBarMetric: MenuBarMetric = MenuBarMetric.defaultMetric {
        didSet {
            UserDefaults.standard.set(menuBarMetric.rawValue, forKey: SettingsKeys.menuBarMetric)
        }
    }

    @Published var launchAtLogin: Bool = false {
        didSet {
            guard !isUpdatingLaunchAtLogin else { return }
            updateLaunchAtLogin(launchAtLogin)
        }
    }

    var errorMessage: String? {
        errorState?.message(in: language)
    }

    private static let refreshInterval: TimeInterval = 120
    private static let staleAfter: TimeInterval = 30
    private static let donateURLInfoKey = "OpenCodeGoMeterDonateURL"

    private let isPreview: Bool
    private var timer: Timer?
    private var refreshTask: Task<Void, Never>?
    private var wakeObserver: NSObjectProtocol?
    private var isUpdatingLaunchAtLogin = false

    init() {
        isPreview = false
        let info = Bundle.main.infoDictionary
        let short = info?["CFBundleShortVersionString"] as? String ?? "?"
        let build = info?["CFBundleVersion"] as? String ?? "?"
        shortVersion = short
        versionText = "\(short) (\(build))"

        resolvedCLIPath = UserDefaults.standard.string(forKey: SettingsKeys.cliPath)
        if let path = resolvedCLIPath,
           !FileManager.default.isExecutableFile(atPath: path) {
            resolvedCLIPath = nil
        }

        let preference = UserDefaults.standard.string(forKey: SettingsKeys.language)
            .flatMap(AppLanguagePreference.init(rawValue:)) ?? .system
        languagePreference = preference
        language = AppLanguage.resolve(preference: preference)

        if let raw = UserDefaults.standard.string(forKey: SettingsKeys.menuBarMetric),
           let metric = MenuBarMetric(rawValue: raw) {
            menuBarMetric = metric
        }

        isUpdatingLaunchAtLogin = true
        launchAtLogin = SMAppService.mainApp.status == .enabled
        isUpdatingLaunchAtLogin = false
        logger.info("initial login status=\(SMAppService.mainApp.status.rawValue, privacy: .public) menuBarMetric=\(self.menuBarMetric.rawValue, privacy: .public) language=\(self.language.rawValue, privacy: .public)")

        timer = Timer.scheduledTimer(withTimeInterval: Self.refreshInterval, repeats: true) { [weak self] _ in
            Task { @MainActor in
                self?.refresh()
            }
        }
        timer?.tolerance = 15

        wakeObserver = NSWorkspace.shared.notificationCenter.addObserver(
            forName: NSWorkspace.didWakeNotification,
            object: nil,
            queue: .main
        ) { [weak self] _ in
            Task { @MainActor in
                self?.refresh()
            }
        }

        refresh()
    }

    /// Creates a model with fixed data for previews and documentation snapshots.
    init(
        previewData: UsageData,
        language: AppLanguage,
        lastUpdated: Date,
        shortVersion: String,
        buildVersion: String
    ) {
        isPreview = true
        self.shortVersion = shortVersion
        self.versionText = "\(shortVersion) (\(buildVersion))"
        self.data = previewData
        self.lastUpdated = lastUpdated
        self.language = language
    }

    // MARK: Refresh

    func refresh() {
        guard !isPreview, refreshTask == nil else { return }

        isLoading = true
        let cliOverride = resolvedCLIPath
        logger.debug("usage refresh started")

        refreshTask = Task { [weak self] in
            let outcome = await Task.detached(priority: .utility) { () -> RefreshOutcome in
                do {
                    let client = try UsageClient.resolve(preferredPath: cliOverride)
                    do {
                        let data = try client.fetch()
                        return .success(data, client.executablePath)
                    } catch let error as UsageError {
                        return .failure(error, client.executablePath)
                    } catch {
                        return .failure(.launchFailed(error.localizedDescription), client.executablePath)
                    }
                } catch let error as UsageError {
                    return .failure(error, nil)
                } catch {
                    return .failure(.launchFailed(error.localizedDescription), nil)
                }
            }.value

            guard let self else { return }
            self.apply(outcome)
        }
    }

    func refreshIfStale() {
        if let lastUpdated,
           Date().timeIntervalSince(lastUpdated) < Self.staleAfter {
            return
        }
        refresh()
    }

    private func apply(_ outcome: RefreshOutcome) {
        switch outcome {
        case .success(let data, let path):
            self.data = data
            self.resolvedCLIPath = path
            self.lastUpdated = Date()
            self.errorState = nil
            if let go = data.go {
                logger.info("usage updated rolling=\(Int(go.rolling.percent)) weekly=\(Int(go.weekly.percent)) monthly=\(Int(go.monthly.percent))")
            }
        case .failure(let error, let path):
            if let path {
                self.resolvedCLIPath = path
            }
            self.errorState = .usage(error)
            logger.error("usage refresh failed: \(error.message(in: .english), privacy: .public)")
        }

        isLoading = false
        refreshTask = nil
    }

    // MARK: Actions

    func openConsole() {
        let fallback = URL(string: "https://opencode.ai/console")!
        if let raw = data?.workspace.usageURL,
           let url = URL(string: raw) {
            NSWorkspace.shared.open(url)
        } else {
            NSWorkspace.shared.open(fallback)
        }
    }

    func openDonatePage() {
        guard let raw = Bundle.main.object(forInfoDictionaryKey: Self.donateURLInfoKey) as? String,
              let url = URL(string: raw) else {
            return
        }
        NSWorkspace.shared.open(url)
    }

    func chooseCLIPath() {
        let l10n = L10n(language: language)
        NSApp.activate(ignoringOtherApps: true)

        let panel = NSOpenPanel()
        panel.title = l10n.chooseCLIPanelTitle
        panel.message = l10n.chooseCLIPanelMessage
        panel.prompt = l10n.chooseCLIPanelPrompt
        panel.canChooseDirectories = false
        panel.canChooseFiles = true
        panel.allowsMultipleSelection = false
        panel.showsHiddenFiles = true
        panel.treatsFilePackagesAsDirectories = true

        guard panel.runModal() == .OK, let url = panel.url else {
            return
        }

        guard FileManager.default.isExecutableFile(atPath: url.path) else {
            errorState = .selectedFileNotExecutable
            return
        }

        resolvedCLIPath = url.path
        UserDefaults.standard.set(url.path, forKey: SettingsKeys.cliPath)
        refresh()
    }

    var tooltip: String {
        let l10n = L10n(language: language)
        guard let go = data?.go else {
            return errorMessage ?? l10n.defaultTooltip
        }
        return l10n.tooltip(
            rolling: Int(go.rolling.percent),
            weekly: Int(go.weekly.percent),
            monthly: Int(go.monthly.percent)
        )
    }

    // MARK: Launch at login

    private func updateLaunchAtLogin(_ enabled: Bool) {
        do {
            if enabled {
                try SMAppService.mainApp.register()
            } else {
                try SMAppService.mainApp.unregister()
            }

            if SMAppService.mainApp.status == .requiresApproval {
                errorState = .launchAtLoginRequiresApproval
                logger.info("launch at login requires approval")
            } else {
                errorState = nil
                logger.info("launch at login set to \(enabled, privacy: .public)")
            }
        } catch {
            isUpdatingLaunchAtLogin = true
            launchAtLogin = SMAppService.mainApp.status == .enabled
            isUpdatingLaunchAtLogin = false
            errorState = .launchAtLoginFailed(error.localizedDescription)
            logger.error("launch at login failed: \(error.localizedDescription, privacy: .public)")
        }
    }
}
