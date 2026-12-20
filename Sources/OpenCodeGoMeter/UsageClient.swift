import Darwin
import Foundation

// MARK: - Response models

struct UsageSnapshot: Decodable, Sendable {
    let location: SnapshotLocation?
    let data: UsageData?
}

struct SnapshotLocation: Decodable, Sendable {
    let directory: String?
}

struct UsageData: Decodable, Sendable {
    let workspace: Workspace
    let go: GoUsage?
    let budgets: [UsageBudget]?
}

struct Workspace: Decodable, Sendable {
    let id: String
    let name: String?
    let usageURL: String
}

struct GoUsage: Decodable, Sendable {
    let rolling: UsageMeter
    let weekly: UsageMeter
    let monthly: UsageMeter
}

struct UsageMeter: Decodable, Sendable {
    let percent: Double
    let limited: Bool
    let resetsAt: Double?
}

struct UsageBudget: Decodable, Sendable, Identifiable {
    let id: String
    let limit: Double
    let spent: Double
    let scope: String?
    let per: String?
    let coverage: String?
    let resetsAt: Double?
}

// MARK: - Errors

enum UsageError: Error, Sendable {
    case cliNotFound
    case launchFailed(String)
    case timedOut
    case commandFailed(String)
    case commandExited(Int32)
    case invalidOutput(String)
    case notSignedIn
    case noGoPlan

    func message(in language: AppLanguage) -> String {
        let l10n = L10n(language: language)
        switch self {
        case .cliNotFound:
            return l10n.cliNotFound
        case .launchFailed(let message):
            return l10n.launchFailed(message)
        case .timedOut:
            return l10n.timedOut
        case .commandFailed(let message):
            return message
        case .commandExited(let code):
            return l10n.commandExited(code)
        case .invalidOutput(let message):
            return l10n.invalidOutput(message)
        case .notSignedIn:
            return l10n.notSignedIn
        case .noGoPlan:
            return l10n.noGoPlan
        }
    }
}

// MARK: - Settings

enum SettingsKeys {
    static let cliPath = "cliPath"
    static let menuBarMetric = "menuBarMetric"
    static let language = "appLanguage"
}

// MARK: - Client

struct UsageClient: Sendable {
    let executablePath: String
    let timeout: TimeInterval

    init(executablePath: String, timeout: TimeInterval = 30) {
        self.executablePath = executablePath
        self.timeout = timeout
    }

    static func resolve(preferredPath: String?) throws -> UsageClient {
        if let preferredPath,
           FileManager.default.isExecutableFile(atPath: preferredPath) {
            return UsageClient(executablePath: preferredPath)
        }
        if let located = locateExecutable() {
            return UsageClient(executablePath: located)
        }
        throw UsageError.cliNotFound
    }

    static func locateExecutable() -> String? {
        let defaults = UserDefaults.standard
        if let saved = defaults.string(forKey: SettingsKeys.cliPath),
           FileManager.default.isExecutableFile(atPath: saved) {
            return saved
        }

        if let fromEnvironment = ProcessInfo.processInfo.environment["OPENCODE_BIN"],
           FileManager.default.isExecutableFile(atPath: fromEnvironment) {
            return fromEnvironment
        }

        let home = FileManager.default.homeDirectoryForCurrentUser.path
        let candidates = [
            "\(home)/.opencode/bin/opencode",
            "/opt/homebrew/bin/opencode",
            "/usr/local/bin/opencode",
            "/usr/bin/opencode"
        ]

        for candidate in candidates where FileManager.default.isExecutableFile(atPath: candidate) {
            return candidate
        }

        return loginShellLookup()
    }

    func fetch() throws -> UsageData {
        let result = try run(timeout: timeout)

        if result.exitCode != 0 {
            if let message = decodeErrorMessage(from: result.stdout)
                ?? trimmedString(from: result.stderr) {
                throw UsageError.commandFailed(message)
            }
            throw UsageError.commandExited(result.exitCode)
        }

        let snapshot: UsageSnapshot
        do {
            snapshot = try JSONDecoder().decode(UsageSnapshot.self, from: result.stdout)
        } catch {
            throw UsageError.invalidOutput(error.localizedDescription)
        }

        guard let data = snapshot.data else {
            throw UsageError.notSignedIn
        }
        guard data.go != nil else {
            throw UsageError.noGoPlan
        }
        return data
    }

    // MARK: Process execution

    private struct CommandResult: Sendable {
        let exitCode: Int32
        let stdout: Data
        let stderr: Data
    }

    private func run(timeout: TimeInterval) throws -> CommandResult {
        let process = Process()
        process.executableURL = URL(fileURLWithPath: executablePath)
        process.arguments = ["api", "get", "/api/experimental/usage/limits"]

        var environment = ProcessInfo.processInfo.environment
        let binaryDirectory = URL(fileURLWithPath: executablePath)
            .deletingLastPathComponent()
            .path
        environment["PATH"] = [
            binaryDirectory,
            "/opt/homebrew/bin",
            "/usr/local/bin",
            "/usr/bin",
            "/bin",
            "/usr/sbin",
            "/sbin"
        ].joined(separator: ":")

        process.environment = environment
        process.standardInput = FileHandle.nullDevice

        let stdoutPipe = Pipe()
        let stderrPipe = Pipe()
        process.standardOutput = stdoutPipe
        process.standardError = stderrPipe

        do {
            try process.run()
        } catch {
            throw UsageError.launchFailed(error.localizedDescription)
        }

        let deadline = Date().addingTimeInterval(timeout)
        while process.isRunning && Date() < deadline {
            Thread.sleep(forTimeInterval: 0.05)
        }

        if process.isRunning {
            process.terminate()
            let killDeadline = Date().addingTimeInterval(1)
            while process.isRunning && Date() < killDeadline {
                Thread.sleep(forTimeInterval: 0.05)
            }
            if process.isRunning {
                Darwin.kill(process.processIdentifier, SIGKILL)
            }
            throw UsageError.timedOut
        }

        let stdout = stdoutPipe.fileHandleForReading.readDataToEndOfFile()
        let stderr = stderrPipe.fileHandleForReading.readDataToEndOfFile()
        return CommandResult(
            exitCode: process.terminationStatus,
            stdout: stdout,
            stderr: stderr
        )
    }

    // MARK: Helpers

    private struct CLIErrorEnvelope: Decodable {
        let tag: String?
        let message: String?

        enum CodingKeys: String, CodingKey {
            case tag = "_tag"
            case message
        }
    }

    private func decodeErrorMessage(from data: Data) -> String? {
        guard !data.isEmpty,
              let envelope = try? JSONDecoder().decode(CLIErrorEnvelope.self, from: data),
              let message = envelope.message,
              !message.isEmpty
        else {
            return nil
        }
        if let tag = envelope.tag, !tag.isEmpty {
            return "\(tag): \(message)"
        }
        return message
    }

    private func trimmedString(from data: Data) -> String? {
        let text = String(decoding: data, as: UTF8.self)
            .trimmingCharacters(in: .whitespacesAndNewlines)
        guard !text.isEmpty else { return nil }
        return String(text.prefix(400))
    }

    private static func loginShellLookup() -> String? {
        let process = Process()
        process.executableURL = URL(fileURLWithPath: "/bin/zsh")
        process.arguments = ["-lc", "command -v opencode"]
        process.standardInput = FileHandle.nullDevice
        process.standardError = FileHandle.nullDevice

        let pipe = Pipe()
        process.standardOutput = pipe

        do {
            try process.run()
        } catch {
            return nil
        }

        let deadline = Date().addingTimeInterval(5)
        while process.isRunning && Date() < deadline {
            Thread.sleep(forTimeInterval: 0.05)
        }
        if process.isRunning {
            process.terminate()
            return nil
        }

        let data = pipe.fileHandleForReading.readDataToEndOfFile()
        let path = String(decoding: data, as: UTF8.self)
            .trimmingCharacters(in: .whitespacesAndNewlines)
        guard path.hasPrefix("/"),
              FileManager.default.isExecutableFile(atPath: path)
        else {
            return nil
        }
        return path
    }
}

// MARK: - Diagnostics

extension UsageClient {
    /// Headless verification used by `OpenCodeGoMeter --check`.
    static func runCheck() -> Never {
        do {
            let preferred = UserDefaults.standard.string(forKey: SettingsKeys.cliPath)
            let client = try resolve(preferredPath: preferred)
            let data = try client.fetch()
            let version = Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? "?"
            let build = Bundle.main.infoDictionary?["CFBundleVersion"] as? String ?? "?"
            print("version: \(version) (\(build))")
            print("cli: \(client.executablePath)")
            print("workspace: \(data.workspace.name ?? "-")")
            if let go = data.go {
                print("rolling: \(Int(go.rolling.percent))% limited=\(go.rolling.limited)")
                print("weekly: \(Int(go.weekly.percent))% limited=\(go.weekly.limited)")
                print("monthly: \(Int(go.monthly.percent))% limited=\(go.monthly.limited)")
            }
            print("budgets: \(data.budgets?.count ?? 0)")
            print("menuBarMetric: \(UserDefaults.standard.string(forKey: SettingsKeys.menuBarMetric) ?? MenuBarMetric.defaultMetric.rawValue)")
            exit(0)
        } catch {
            let message = (error as? UsageError)?.message(in: .english) ?? error.localizedDescription
            FileHandle.standardError.write(Data("error: \(message)\n".utf8))
            exit(1)
        }
    }
}
