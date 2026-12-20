import Darwin
import ServiceManagement
import SwiftUI

@main
struct OpenCodeGoMeterApp: App {
    @StateObject private var model: UsageModel
    @StateObject private var updater: UpdaterModel

    init() {
        if CommandLine.arguments.contains("--check") {
            UsageClient.runCheck()
        }
        if CommandLine.arguments.contains("--login-status") {
            print("launchAtLoginStatus=\(SMAppService.mainApp.status.rawValue)")
            exit(0)
        }
        if CommandLine.arguments.contains("--login-off") {
            do {
                try SMAppService.mainApp.unregister()
                print("launchAtLoginStatus=\(SMAppService.mainApp.status.rawValue)")
                exit(0)
            } catch {
                FileHandle.standardError.write(Data("error: \(error.localizedDescription)\n".utf8))
                exit(1)
            }
        }
        if CommandLine.arguments.contains("--login-on") {
            do {
                try SMAppService.mainApp.register()
                print("launchAtLoginStatus=\(SMAppService.mainApp.status.rawValue)")
                exit(0)
            } catch {
                FileHandle.standardError.write(Data("error: \(error.localizedDescription)\n".utf8))
                exit(1)
            }
        }
        _model = StateObject(wrappedValue: UsageModel())
        _updater = StateObject(wrappedValue: UpdaterModel())
    }

    var body: some Scene {
        MenuBarExtra {
            MenuContent(model: model, checkForUpdates: {
                updater.checkForUpdates()
            })
        } label: {
            MenuBarLabel(model: model)
        }
        .menuBarExtraStyle(.window)
    }
}

struct MenuBarLabel: View {
    @ObservedObject var model: UsageModel

    var body: some View {
        HStack(spacing: 3) {
            Image(nsImage: OpenCodeMark.image(height: 15))
                .renderingMode(.template)
                .accessibilityHidden(true)

            if let go = model.data?.go {
                Text("\(Int(model.menuBarMetric.percent(from: go).rounded()))%")
                    .monospacedDigit()

                if go.rolling.limited || go.weekly.limited || go.monthly.limited {
                    Image(systemName: "exclamationmark.triangle.fill")
                        .font(.system(size: 10, weight: .bold))
                }
            } else {
                Text(model.errorMessage == nil ? "…" : "!")
                    .monospacedDigit()
            }
        }
        .help(model.tooltip)
    }
}
