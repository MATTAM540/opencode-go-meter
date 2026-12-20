import AppKit
import Combine
import ServiceManagement
import os

private let logger = Logger(subsystem: Bundle.main.bundleIdentifier ?? "com.opencodegometer.app", category: "usage")

private enum RefreshOutcome: Sendable {
    case success(UsageData, String)
    case failure(UsageError, String?)
}

@MainActor
final class UsageModel: ObservableObject {
    @Published private(set) var data: UsageData?
    @Published private(set) var lastUpdated: Date?
    @Published private(set) var errorMessage: String?
    @Published private(set) var isLoading = false
    @Published private(set) var resolvedCLIPath: String?
    @Published var menuBarMetric: MenuBarMetric = .rolling {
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

    private static let refreshInterval: TimeInterval = 120
    private static let staleAfter: TimeInterval = 30

    private var timer: Timer?
    private var refreshTask: Task<Void, Never>?
    private var wakeObserver: NSObjectProtocol?
    private var isUpdatingLaunchAtLogin = false

    init() {
        resolvedCLIPath = UserDefaults.standard.string(forKey: SettingsKeys.cliPath)
        if let path = resolvedCLIPath,
           !FileManager.default.isExecutableFile(atPath: path) {
            resolvedCLIPath = nil
        }

        if let raw = UserDefaults.standard.string(forKey: SettingsKeys.menuBarMetric),
           let metric = MenuBarMetric(rawValue: raw) {
            menuBarMetric = metric
        }

        isUpdatingLaunchAtLogin = true
        launchAtLogin = SMAppService.mainApp.status == .enabled
        isUpdatingLaunchAtLogin = false
        logger.info("initial login status=\(SMAppService.mainApp.status.rawValue, privacy: .public) menuBarMetric=\(self.menuBarMetric.rawValue, privacy: .public)")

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

    // MARK: Refresh

    func refresh() {
        guard refreshTask == nil else { return }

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
            self.errorMessage = nil
            if let go = data.go {
                logger.info("usage updated rolling=\(Int(go.rolling.percent)) weekly=\(Int(go.weekly.percent)) monthly=\(Int(go.monthly.percent))")
            }
        case .failure(let error, let path):
            if let path {
                self.resolvedCLIPath = path
            }
            self.errorMessage = error.errorDescription
            logger.error("usage refresh failed: \(error.errorDescription ?? "unknown", privacy: .public)")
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

    func chooseCLIPath() {
        NSApp.activate(ignoringOtherApps: true)

        let panel = NSOpenPanel()
        panel.title = "opencode komutunu seç"
        panel.message = "OpenCode CLI çalıştırılabilir dosyasını seç."
        panel.prompt = "Seç"
        panel.canChooseDirectories = false
        panel.canChooseFiles = true
        panel.allowsMultipleSelection = false
        panel.showsHiddenFiles = true
        panel.treatsFilePackagesAsDirectories = true

        guard panel.runModal() == .OK, let url = panel.url else {
            return
        }

        guard FileManager.default.isExecutableFile(atPath: url.path) else {
            errorMessage = "Seçilen dosya çalıştırılabilir değil."
            return
        }

        resolvedCLIPath = url.path
        UserDefaults.standard.set(url.path, forKey: SettingsKeys.cliPath)
        refresh()
    }

    var tooltip: String {
        guard let go = data?.go else {
            return errorMessage ?? "OpenCode Go limitleri"
        }
        return "5 saat %\(Int(go.rolling.percent)) · Haftalık %\(Int(go.weekly.percent)) · Aylık %\(Int(go.monthly.percent))"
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
                errorMessage = "Açılışta başlatmak için Sistem Ayarları > Genel > Giriş Öğeleri bölümünden onay ver."
                logger.info("launch at login requires approval")
            } else {
                errorMessage = nil
                logger.info("launch at login set to \(enabled, privacy: .public)")
            }
        } catch {
            isUpdatingLaunchAtLogin = true
            launchAtLogin = SMAppService.mainApp.status == .enabled
            isUpdatingLaunchAtLogin = false
            errorMessage = "Açılışta başlatma ayarlanamadı: \(error.localizedDescription)"
            logger.error("launch at login failed: \(error.localizedDescription, privacy: .public)")
        }
    }
}
